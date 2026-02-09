-- Cleanup Duplicate RLS Policies
-- Created: 2026-02-09
-- Purpose: Remove duplicate policies and keep only the correct ones

-- ============================================================================
-- CLEANUP: Remove ALL duplicate policies first
-- ============================================================================

-- Remove all existing attachments INSERT policies
DROP POLICY IF EXISTS "Users and system can insert attachments" ON public.attachments;
DROP POLICY IF EXISTS "Users can create attachments" ON public.attachments;
DROP POLICY IF EXISTS "Users can upload attachments" ON public.attachments;

-- Remove all existing signatures INSERT policies
DROP POLICY IF EXISTS "Users can create own signatures" ON public.signatures;
DROP POLICY IF EXISTS "Users can create signatures for their transactions" ON public.signatures;

-- Remove all existing transaction UPDATE policies
DROP POLICY IF EXISTS "Users can update relevant transactions" ON public.transactions;

-- ============================================================================
-- CREATE CLEAN POLICIES
-- ============================================================================

-- 1. TRANSACTIONS UPDATE POLICY
-- Allow both issuer and receiver to update (sign) transactions
CREATE POLICY "Users can update relevant transactions"
  ON public.transactions FOR UPDATE
  USING (
    -- Issuer can update (sign) their part
    auth.uid() = from_user_id
    OR
    -- Receiver can update (sign) their part
    auth.uid() = to_user_id
    OR
    -- Admin/Storekeeper can update any transaction
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

-- 2. SIGNATURES INSERT POLICY
-- Allow users to create signatures for transactions they're part of
CREATE POLICY "Users can create signatures for their transactions"
  ON public.signatures FOR INSERT
  WITH CHECK (
    -- User must be creating a signature with their own user_id
    auth.uid() = user_id
    AND
    (
      -- They must be either the issuer or receiver of the transaction
      EXISTS (
        SELECT 1 FROM public.transactions t
        WHERE t.id = transaction_id
        AND (t.from_user_id = auth.uid() OR t.to_user_id = auth.uid())
      )
      OR
      -- OR they're an admin/storekeeper (can sign anything)
      EXISTS (
        SELECT 1 FROM public.users
        WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
      )
    )
  );

-- 3. ATTACHMENTS INSERT POLICY
-- Allow users to upload attachments for entities they have access to
CREATE POLICY "Users can upload attachments"
  ON public.attachments FOR INSERT
  WITH CHECK (
    -- User is uploading with their own user_id
    auth.uid() = uploaded_by
    AND
    (
      CASE entity_type
        -- For transaction attachments, user must be part of the transaction
        WHEN 'transaction' THEN
          EXISTS (
            SELECT 1 FROM public.transactions t
            WHERE t.id = entity_id
            AND (t.from_user_id = auth.uid() OR t.to_user_id = auth.uid())
          )
        -- For device attachments, any authenticated user can upload
        WHEN 'device' THEN TRUE
        -- For other types, any authenticated user can upload
        ELSE TRUE
      END
      OR
      -- Admins and storekeepers can upload anything
      EXISTS (
        SELECT 1 FROM public.users
        WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
      )
    )
  );

-- ============================================================================
-- Verification: Ensure only ONE policy per table/action
-- ============================================================================

-- Check transactions UPDATE policies (should be exactly 1)
SELECT
  tablename,
  policyname,
  cmd,
  '✅ Should be exactly 1' as note
FROM pg_policies
WHERE tablename = 'transactions'
  AND cmd = 'UPDATE'
ORDER BY policyname;

-- Check signatures INSERT policies (should be exactly 1)
SELECT
  tablename,
  policyname,
  cmd,
  '✅ Should be exactly 1' as note
FROM pg_policies
WHERE tablename = 'signatures'
  AND cmd = 'INSERT'
ORDER BY policyname;

-- Check attachments INSERT policies (should be exactly 1)
SELECT
  tablename,
  policyname,
  cmd,
  '✅ Should be exactly 1' as note
FROM pg_policies
WHERE tablename = 'attachments'
  AND cmd = 'INSERT'
ORDER BY policyname;

-- Success message
DO $$
DECLARE
  tx_update_count INTEGER;
  sig_insert_count INTEGER;
  att_insert_count INTEGER;
BEGIN
  -- Count policies
  SELECT COUNT(*) INTO tx_update_count FROM pg_policies WHERE tablename = 'transactions' AND cmd = 'UPDATE';
  SELECT COUNT(*) INTO sig_insert_count FROM pg_policies WHERE tablename = 'signatures' AND cmd = 'INSERT';
  SELECT COUNT(*) INTO att_insert_count FROM pg_policies WHERE tablename = 'attachments' AND cmd = 'INSERT';
  
  RAISE NOTICE '✅ Policy cleanup completed!';
  RAISE NOTICE '';
  RAISE NOTICE 'Policy counts:';
  RAISE NOTICE '  Transactions UPDATE: % (should be 1)', tx_update_count;
  RAISE NOTICE '  Signatures INSERT: % (should be 1)', sig_insert_count;
  RAISE NOTICE '  Attachments INSERT: % (should be 1)', att_insert_count;
  RAISE NOTICE '';
  
  IF tx_update_count = 1 AND sig_insert_count = 1 AND att_insert_count = 1 THEN
    RAISE NOTICE '🎉 All policies correctly configured!';
    RAISE NOTICE '';
    RAISE NOTICE 'Receivers can now:';
    RAISE NOTICE '  ✅ Update transactions with their signature';
    RAISE NOTICE '  ✅ Insert signature records';
    RAISE NOTICE '  ✅ Upload device photos';
  ELSE
    RAISE WARNING '⚠️  Unexpected policy count - please review results above';
  END IF;
END $$;
