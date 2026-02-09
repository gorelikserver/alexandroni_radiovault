-- Comprehensive Fix for Receiver Signature Submission
-- Created: 2026-02-09
-- Purpose: Fix RLS policies to allow receivers to submit signatures

-- ============================================================================
-- FIX 1: Update Transaction UPDATE Policy
-- ============================================================================
-- Allow both issuer and receiver to update (sign) transactions

DROP POLICY IF EXISTS "Users can update relevant transactions" ON public.transactions;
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

-- ============================================================================
-- FIX 2: Update Signatures INSERT Policy
-- ============================================================================
-- Allow users to create signatures for transactions they're part of

DROP POLICY IF EXISTS "Users can create own signatures" ON public.signatures;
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

-- ============================================================================
-- FIX 3: Verify Attachments Policy allows both parties to insert
-- ============================================================================
-- This is needed for device photo upload during signature

DROP POLICY IF EXISTS "Users can create attachments" ON public.attachments;
CREATE POLICY "Users can create attachments"
  ON public.attachments FOR INSERT
  WITH CHECK (
    -- User is uploading their own file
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
-- Verification Queries
-- ============================================================================

-- Check transaction UPDATE policy
SELECT
  schemaname,
  tablename,
  policyname,
  cmd
FROM pg_policies
WHERE tablename = 'transactions'
  AND cmd = 'UPDATE'
ORDER BY policyname;

-- Check signatures INSERT policy
SELECT
  schemaname,
  tablename,
  policyname,
  cmd
FROM pg_policies
WHERE tablename = 'signatures'
  AND cmd = 'INSERT'
ORDER BY policyname;

-- Check attachments INSERT policy
SELECT
  schemaname,
  tablename,
  policyname,
  cmd
FROM pg_policies
WHERE tablename = 'attachments'
  AND cmd = 'INSERT'
ORDER BY policyname;

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Receiver signature submission fix applied!';
  RAISE NOTICE '';
  RAISE NOTICE 'Fixed policies:';
  RAISE NOTICE '  ✅ Transaction UPDATE - Both issuer and receiver can update';
  RAISE NOTICE '  ✅ Signatures INSERT - Transaction parties can create signatures';
  RAISE NOTICE '  ✅ Attachments INSERT - Transaction parties can upload photos';
  RAISE NOTICE '';
  RAISE NOTICE 'Receivers can now:';
  RAISE NOTICE '  ✅ Update transaction with their signature ID';
  RAISE NOTICE '  ✅ Insert signature records';
  RAISE NOTICE '  ✅ Upload device photos during signature';
  RAISE NOTICE '';
END $$;
