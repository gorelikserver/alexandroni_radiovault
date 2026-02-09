-- Fix Signature RLS Policy for Receiver Submission
-- Created: 2026-02-09
-- Purpose: Allow both issuer and receiver to create signature records for transactions they're part of

-- ============================================================================
-- Drop old restrictive policy
-- ============================================================================
DROP POLICY IF EXISTS "Users can create own signatures" ON public.signatures;

-- ============================================================================
-- Create new policy: Allow users to create signatures for transactions they're part of
-- ============================================================================
CREATE POLICY "Users can create signatures for their transactions"
  ON public.signatures FOR INSERT
  WITH CHECK (
    -- User must be creating a signature with their own user_id
    auth.uid() = user_id
    AND
    (
      -- They must be either the issuer (from_user_id) or receiver (to_user_id) of the transaction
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
-- Verification
-- ============================================================================
SELECT
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE tablename = 'signatures'
  AND cmd = 'INSERT'
ORDER BY policyname;

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Signature RLS policy fixed!';
  RAISE NOTICE '';
  RAISE NOTICE 'Users can now create signatures if:';
  RAISE NOTICE '  ✅ They are the user_id in the signature record';
  RAISE NOTICE '  ✅ They are either issuer or receiver in the transaction';
  RAISE NOTICE '  ✅ OR they are admin/storekeeper';
  RAISE NOTICE '';
END $$;
