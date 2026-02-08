-- Migration: Department-Based Access Control
-- Date: 2026-02-08
-- Description: Updates RLS policies to implement department-based inventory visibility

-- ============================================================================
-- UPDATE RLS POLICIES FOR DEVICE ALLOCATIONS
-- ============================================================================

-- Drop existing policy for device allocations
DROP POLICY IF EXISTS "Users can view relevant allocations" ON public.device_allocations;

-- Create new department-based policy for device allocations
-- Users can see:
--   1. Their own department's allocations (department-level access)
--   2. Admin/storekeeper can see ALL allocations (system-wide access)
CREATE POLICY "Department-based allocation viewing"
ON public.device_allocations
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM public.users u
    WHERE u.id = auth.uid()
    AND (
      -- Admin and storekeeper see everything
      u.role IN ('admin', 'storekeeper')
      OR
      -- Regular users see only their department's allocations
      u.department = device_allocations.department
    )
  )
);

-- ============================================================================
-- UPDATE RLS POLICIES FOR TRANSACTIONS
-- ============================================================================

-- Drop existing policy for transactions
DROP POLICY IF EXISTS "Users can view relevant transactions" ON public.transactions;

-- Create new department-based policy for transactions
-- Users can see:
--   1. Transactions they are directly involved in (from_user_id or to_user_id)
--   2. Admin/storekeeper can see ALL transactions (system-wide access)
CREATE POLICY "Department-based transaction viewing"
ON public.transactions
FOR SELECT
USING (
  -- User is directly involved in the transaction
  auth.uid() IN (from_user_id, to_user_id, initiated_by)
  OR
  -- Admin/storekeeper see all transactions
  EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid()
    AND role IN ('admin', 'storekeeper')
  )
);

-- ============================================================================
-- UPDATE RLS POLICIES FOR DEVICES
-- ============================================================================

-- Devices table viewing remains open to all authenticated users
-- Filtering will be done at application level based on allocations

-- ============================================================================
-- HELPER FUNCTION: Get User's Department Devices
-- ============================================================================

-- Function to get all devices allocated to a specific department
CREATE OR REPLACE FUNCTION get_department_devices(dept_name VARCHAR)
RETURNS TABLE (
  device_id UUID,
  model_type VARCHAR,
  total_quantity INTEGER,
  allocated_quantity INTEGER,
  department_allocations JSONB
) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT 
    d.id as device_id,
    d.model_type,
    d.total_quantity,
    d.total_quantity - d.available_quantity as allocated_quantity,
    (
      SELECT jsonb_agg(
        jsonb_build_object(
          'user_id', da.user_id,
          'quantity', da.quantity,
          'allocated_at', da.allocated_at,
          'status', da.status
        )
      )
      FROM device_allocations da
      WHERE da.device_id = d.id
      AND da.department = dept_name
      AND da.returned_at IS NULL
    ) as department_allocations
  FROM devices d
  WHERE EXISTS (
    SELECT 1 FROM device_allocations da2
    WHERE da2.device_id = d.id
    AND da2.department = dept_name
    AND da2.returned_at IS NULL
  );
END;
$$;

-- ============================================================================
-- HELPER FUNCTION: Get User's Allocated Devices
-- ============================================================================

-- Function to get all devices currently allocated to a specific user
CREATE OR REPLACE FUNCTION get_user_allocated_devices(user_uuid UUID)
RETURNS TABLE (
  allocation_id UUID,
  device_id UUID,
  model_type VARCHAR,
  quantity INTEGER,
  allocated_at TIMESTAMPTZ,
  department VARCHAR,
  allocated_by UUID,
  notes TEXT
) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT 
    da.id as allocation_id,
    d.id as device_id,
    d.model_type,
    da.quantity,
    da.allocated_at,
    da.department,
    da.allocated_by,
    da.notes
  FROM device_allocations da
  JOIN devices d ON da.device_id = d.id
  WHERE da.user_id = user_uuid
  AND da.returned_at IS NULL
  AND da.status = 'active';
END;
$$;

-- ============================================================================
-- INDEXES FOR PERFORMANCE
-- ============================================================================

-- Add index on device_allocations.department if not exists
CREATE INDEX IF NOT EXISTS idx_device_allocations_department 
ON device_allocations(department) 
WHERE returned_at IS NULL;

-- Add index on device_allocations.user_id and status
CREATE INDEX IF NOT EXISTS idx_device_allocations_user_status 
ON device_allocations(user_id, status) 
WHERE returned_at IS NULL;

-- Add composite index for department and status queries
CREATE INDEX IF NOT EXISTS idx_device_allocations_dept_status 
ON device_allocations(department, status, returned_at);

-- ============================================================================
-- GRANT PERMISSIONS
-- ============================================================================

-- Grant execute permissions on helper functions to authenticated users
GRANT EXECUTE ON FUNCTION get_department_devices(VARCHAR) TO authenticated;
GRANT EXECUTE ON FUNCTION get_user_allocated_devices(UUID) TO authenticated;

-- ============================================================================
-- COMMENTS
-- ============================================================================

COMMENT ON POLICY "Department-based allocation viewing" ON device_allocations IS 
'Allows users to see allocations in their department, admin/storekeeper see all';

COMMENT ON POLICY "Department-based transaction viewing" ON transactions IS 
'Allows users to see transactions they are involved in, admin/storekeeper see all';

COMMENT ON FUNCTION get_department_devices(VARCHAR) IS 
'Returns all devices allocated to a specific department with allocation details';

COMMENT ON FUNCTION get_user_allocated_devices(UUID) IS 
'Returns all active device allocations for a specific user';
