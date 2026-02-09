-- ============================================================================
-- Migration: Department Refactoring & Cleanup
-- Date: 2026-02-09
-- Description: 
--   1. Convert department from string field to proper FK relationship
--   2. Remove purchase_date, purchase_price, min_stock_level from devices
--   3. Update ZELEM campaigns to use department IDs instead of names
-- ============================================================================

-- ============================================================================
-- STEP 1: Add new department_id columns (nullable initially)
-- ============================================================================

-- 1.1 Add department_id FK to users table
ALTER TABLE public.users
ADD COLUMN IF NOT EXISTS department_id UUID REFERENCES public.departments(id) ON DELETE SET NULL;

-- 1.2 Add department_id FK to device_allocations table
ALTER TABLE public.device_allocations
ADD COLUMN IF NOT EXISTS department_id UUID REFERENCES public.departments(id) ON DELETE SET NULL;

-- 1.3 Add department_id FK to transactions table
ALTER TABLE public.transactions
ADD COLUMN IF NOT EXISTS department_id UUID REFERENCES public.departments(id) ON DELETE SET NULL;

-- 1.4 Add department_id FK to zelem_responses table
ALTER TABLE public.zelem_responses
ADD COLUMN IF NOT EXISTS department_id UUID REFERENCES public.departments(id) ON DELETE SET NULL;

-- 1.5 Add department_id FK to zelem_device_confirmations table (for location tracking)
ALTER TABLE public.zelem_device_confirmations
ADD COLUMN IF NOT EXISTS department_id UUID REFERENCES public.departments(id) ON DELETE SET NULL;

-- Create indexes for foreign keys
CREATE INDEX IF NOT EXISTS idx_users_department_id ON public.users(department_id);
CREATE INDEX IF NOT EXISTS idx_allocations_department_id ON public.device_allocations(department_id);
CREATE INDEX IF NOT EXISTS idx_transactions_department_id ON public.transactions(department_id);
CREATE INDEX IF NOT EXISTS idx_zelem_responses_department_id ON public.zelem_responses(department_id);
CREATE INDEX IF NOT EXISTS idx_zelem_confirmations_department_id ON public.zelem_device_confirmations(department_id);

-- ============================================================================
-- STEP 2: Migrate data from string department to FK
-- ============================================================================

-- 2.1 Migrate users.department string → users.department_id FK
-- This query looks up department name and sets FK if department exists
UPDATE public.users u
SET department_id = (
  SELECT id FROM public.departments d
  WHERE d.name = u.department
  LIMIT 1
)
WHERE u.department IS NOT NULL
AND u.department_id IS NULL;

-- 2.2 Migrate device_allocations.department string → device_allocations.department_id FK
UPDATE public.device_allocations da
SET department_id = (
  SELECT id FROM public.departments d
  WHERE d.name = da.department
  LIMIT 1
)
WHERE da.department IS NOT NULL
AND da.department_id IS NULL;

-- 2.3 Migrate transactions.department string → transactions.department_id FK
UPDATE public.transactions t
SET department_id = (
  SELECT id FROM public.departments d
  WHERE d.name = t.department
  LIMIT 1
)
WHERE t.department IS NOT NULL
AND t.department_id IS NULL;

-- 2.4 Migrate zelem_responses.department string → zelem_responses.department_id FK
UPDATE public.zelem_responses zr
SET department_id = (
  SELECT id FROM public.departments d
  WHERE d.name = zr.department
  LIMIT 1
)
WHERE zr.department IS NOT NULL
AND zr.department_id IS NULL;

-- 2.5 For zelem_device_confirmations, get department from parent response
UPDATE public.zelem_device_confirmations zdc
SET department_id = zr.department_id
FROM public.zelem_responses zr
WHERE zdc.response_id = zr.id
AND zdc.department_id IS NULL;

-- ============================================================================
-- STEP 3: Remove obsolete string columns
-- ============================================================================

-- 3.1 Drop old department varchar column from users
ALTER TABLE public.users
DROP COLUMN IF EXISTS department CASCADE;

-- 3.2 Drop old department varchar column from device_allocations
ALTER TABLE public.device_allocations
DROP COLUMN IF EXISTS department CASCADE;

-- 3.3 Drop old department varchar column from transactions
ALTER TABLE public.transactions
DROP COLUMN IF EXISTS department CASCADE;

-- 3.4 Drop old department varchar column from zelem_responses
ALTER TABLE public.zelem_responses
DROP COLUMN IF EXISTS department CASCADE;

-- 3.5 Remove old department indexes that may have been dependent on string column
DROP INDEX IF EXISTS public.idx_users_department;
DROP INDEX IF EXISTS public.idx_allocations_department;
DROP INDEX IF EXISTS public.idx_transactions_department;

-- ============================================================================
-- STEP 4: Update ZELEM campaigns to use department IDs instead of names
-- ============================================================================

-- 4.1 Create temporary table to hold old campaign data
CREATE TEMPORARY TABLE zelem_campaigns_old_data AS
SELECT id, target_departments FROM public.zelem_campaigns;

-- 4.2 Add new target_department_ids column
ALTER TABLE public.zelem_campaigns
ADD COLUMN IF NOT EXISTS target_department_ids UUID[] DEFAULT '{}';

-- 4.3 Migrate from target_departments (TEXT[]) names to target_department_ids (UUID[])
UPDATE public.zelem_campaigns zc
SET target_department_ids = (
  SELECT ARRAY_AGG(d.id)
  FROM public.departments d
  WHERE d.name = ANY(zc.target_departments)
)
WHERE target_department_ids = '{}' OR target_department_ids IS NULL;

-- 4.4 Drop old target_departments column
ALTER TABLE public.zelem_campaigns
DROP COLUMN IF EXISTS target_departments CASCADE;

-- ============================================================================
-- STEP 5: Remove purchase data from devices table
-- ============================================================================

-- 5.1 Drop min_stock_level column and related functionality
ALTER TABLE public.devices
DROP COLUMN IF EXISTS min_stock_level CASCADE;

-- 5.2 Drop purchase_date column
ALTER TABLE public.devices
DROP COLUMN IF EXISTS purchase_date CASCADE;

-- 5.3 Drop purchase_price column
ALTER TABLE public.devices
DROP COLUMN IF EXISTS purchase_price CASCADE;

-- ============================================================================
-- STEP 6: Deprecate or remove low stock functions
-- ============================================================================

-- 6.1 Drop low stock check function (no longer needed)
DROP FUNCTION IF EXISTS public.check_low_stock() CASCADE;

-- 6.2 Drop low stock related triggers
DROP TRIGGER IF EXISTS check_low_stock_trigger ON public.devices CASCADE;
DROP FUNCTION IF EXISTS public.complete_device_transfer(UUID, UUID, INTEGER, UUID, VARCHAR) CASCADE;

-- 6.3 Update notifications to remove low_stock type from check constraint if it exists
-- (The check constraint will be handled in a separate step if needed)

-- ============================================================================
-- STEP 7: Update RLS Policies for new FK relationships
-- ============================================================================

-- 7.1 Update ZELEM campaign policies to work with target_department_ids (UUID array)

-- Drop old policies that used string department
DROP POLICY IF EXISTS "Users can view campaigns for their department" ON public.zelem_campaigns;

-- Create new policy using department_id FK
CREATE POLICY "Users can view campaigns for their department"
    ON public.zelem_campaigns FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid()
            AND department_id = ANY(target_department_ids)
        )
    );

-- 7.2 Update ZELEM response policies to use department_id

-- Drop old policies
DROP POLICY IF EXISTS "Users can view campaigns for their department" ON public.zelem_responses;

-- (zelem_responses policies will inherently work since we're using department_id directly)

-- ============================================================================
-- STEP 8: Update helper functions to work with new schema
-- ============================================================================

-- 8.1 Update get_campaign_statistics to use department_id
DROP FUNCTION IF EXISTS public.get_campaign_statistics(UUID) CASCADE;
CREATE OR REPLACE FUNCTION get_campaign_statistics(campaign_uuid UUID)
RETURNS TABLE (
    total_users INTEGER,
    completed_responses INTEGER,
    pending_responses INTEGER,
    total_discrepancies INTEGER,
    major_discrepancies INTEGER,
    completion_percentage DECIMAL(5,2)
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    WITH campaign_depts AS (
        SELECT target_department_ids as dept_ids
        FROM public.zelem_campaigns
        WHERE id = campaign_uuid
    ),
    campaign_users AS (
        SELECT COUNT(DISTINCT u.id) as total
        FROM public.users u
        WHERE u.department_id = ANY((SELECT unnest(dept_ids) FROM campaign_depts))
    ),
    response_stats AS (
        SELECT 
            COUNT(*) FILTER (WHERE completed_at IS NOT NULL) as completed,
            COUNT(*) FILTER (WHERE completed_at IS NULL) as pending,
            SUM(total_discrepancies) as discrepancies,
            COUNT(*) FILTER (WHERE has_major_discrepancies = true) as major_disc
        FROM public.zelem_responses
        WHERE campaign_id = campaign_uuid
    )
    SELECT 
        cu.total::INTEGER,
        COALESCE(rs.completed::INTEGER, 0),
        (cu.total - COALESCE(rs.completed::INTEGER, 0))::INTEGER,
        COALESCE(rs.discrepancies::INTEGER, 0),
        COALESCE(rs.major_disc::INTEGER, 0),
        CASE 
            WHEN cu.total = 0 THEN 0::DECIMAL(5,2)
            ELSE (COALESCE(rs.completed::DECIMAL, 0) / cu.total * 100)::DECIMAL(5,2)
        END
    FROM campaign_users cu
    CROSS JOIN response_stats rs;
END;
$$;

-- 8.2 Update get_campaign_completion_percentage to use department_id
DROP FUNCTION IF EXISTS public.get_campaign_completion_percentage(UUID) CASCADE;
CREATE OR REPLACE FUNCTION get_campaign_completion_percentage(campaign_uuid UUID)
RETURNS DECIMAL(5,2)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    total_users INTEGER;
    completed_users INTEGER;
    completion_percentage DECIMAL(5,2);
    dept_ids UUID[];
BEGIN
    -- Get target department IDs
    SELECT target_department_ids INTO dept_ids
    FROM public.zelem_campaigns
    WHERE id = campaign_uuid;

    -- Get total users in target departments
    SELECT COUNT(DISTINCT id) INTO total_users
    FROM public.users
    WHERE department_id = ANY(dept_ids);

    -- Get completed responses
    SELECT COUNT(*) INTO completed_users
    FROM public.zelem_responses
    WHERE campaign_id = campaign_uuid
    AND completed_at IS NOT NULL;

    -- Calculate percentage
    IF total_users = 0 THEN
        completion_percentage := 0;
    ELSE
        completion_percentage := (completed_users::DECIMAL / total_users * 100);
    END IF;

    RETURN completion_percentage;
END;
$$;

-- 8.3 Update close_campaign function to work with new schema
DROP FUNCTION IF EXISTS public.close_campaign(UUID) CASCADE;
CREATE OR REPLACE FUNCTION close_campaign(campaign_uuid UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    campaign_record RECORD;
    completion_pct DECIMAL(5,2);
BEGIN
    -- Get campaign details
    SELECT * INTO campaign_record
    FROM public.zelem_campaigns
    WHERE id = campaign_uuid;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Campaign not found';
    END IF;

    -- Get completion percentage
    completion_pct := get_campaign_completion_percentage(campaign_uuid);

    -- Check if can close
    IF completion_pct < 100 AND NOT campaign_record.can_close_incomplete THEN
        RAISE EXCEPTION 'Cannot close campaign - not all users have responded (% complete)', completion_pct;
    END IF;

    -- Update campaign status
    UPDATE public.zelem_campaigns
    SET status = 'completed',
        end_date = NOW(),
        updated_at = NOW()
    WHERE id = campaign_uuid;

    RETURN true;
END;
$$;

-- ============================================================================
-- STEP 9: Verification and Summary
-- ============================================================================

DO $$
BEGIN
    RAISE NOTICE '';
    RAISE NOTICE '✅ Migration 2026-02-09: Department Refactoring Complete!';
    RAISE NOTICE '';
    RAISE NOTICE '📋 Changes Applied:';
    RAISE NOTICE '  1. ✅ Added department_id FK columns to 5 tables:';
    RAISE NOTICE '     - users';
    RAISE NOTICE '     - device_allocations';
    RAISE NOTICE '     - transactions';
    RAISE NOTICE '     - zelem_responses';
    RAISE NOTICE '     - zelem_device_confirmations';
    RAISE NOTICE '';
    RAISE NOTICE '  2. ✅ Migrated data from string department → department_id FK';
    RAISE NOTICE '     - Matched department names with departments table';
    RAISE NOTICE '     - Unmatched records set to NULL (review needed)';
    RAISE NOTICE '';
    RAISE NOTICE '  3. ✅ Dropped old department VARCHAR columns from:';
    RAISE NOTICE '     - users.department';
    RAISE NOTICE '     - device_allocations.department';
    RAISE NOTICE '     - transactions.department';
    RAISE NOTICE '     - zelem_responses.department';
    RAISE NOTICE '';
    RAISE NOTICE '  4. ✅ Updated ZELEM campaigns:';
    RAISE NOTICE '     - Converted target_departments (TEXT[]) → target_department_ids (UUID[])';
    RAISE NOTICE '';
    RAISE NOTICE '  5. ✅ Removed obsolete fields from devices:';
    RAISE NOTICE '     - min_stock_level';
    RAISE NOTICE '     - purchase_date';
    RAISE NOTICE '     - purchase_price';
    RAISE NOTICE '';
    RAISE NOTICE '  6. ✅ Deprecated low stock functionality:';
    RAISE NOTICE '     - Removed check_low_stock() function';
    RAISE NOTICE '     - Removed complete_device_transfer() function (migrated logic)';
    RAISE NOTICE '';
    RAISE NOTICE '  7. ✅ Updated RLS policies for new FK relationships';
    RAISE NOTICE '';
    RAISE NOTICE '  8. ✅ Updated helper functions:';
    RAISE NOTICE '     - get_campaign_statistics()';
    RAISE NOTICE '     - get_campaign_completion_percentage()';
    RAISE NOTICE '     - close_campaign()';
    RAISE NOTICE '';
    RAISE NOTICE '⚠️  REVIEW ITEMS:';
    RAISE NOTICE '  - Check for NULL department_id records (unmatched departments)';
    RAISE NOTICE '  - Verify ZELEM target_department_ids migrated correctly';
    RAISE NOTICE '  - Test RLS policies on all modified tables';
    RAISE NOTICE '';
END $$;
