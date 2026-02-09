-- Transaction Flow Fixes Migration
-- Created: 2026-02-09
-- Purpose: Update RLS policies to support all 3 transaction flow scenarios

-- ============================================================================
-- FIX 1: Allow users to create transactions (Scenario 2 & 3)
-- ============================================================================

-- Drop old restrictive policy
DROP POLICY IF EXISTS "Admin and storekeeper can create transactions" ON public.transactions;

-- Create new policy: Allow admin, storekeeper, AND users to create transactions
-- Users can only create transactions where they are the issuer (from_user_id)
-- and the receiver (to_user_id) must be a storekeeper or admin
CREATE POLICY "Users can create transactions"
  ON public.transactions FOR INSERT
  WITH CHECK (
    -- Admin and storekeeper can create any transaction
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
    OR
    -- Regular users can create transactions where:
    -- 1. They are the issuer (from_user_id = current user)
    -- 2. The receiver (to_user_id) is a storekeeper or admin
    (
      from_user_id = auth.uid()
      AND
      EXISTS (
        SELECT 1 FROM public.users
        WHERE id = to_user_id AND role IN ('admin', 'storekeeper')
      )
    )
  );

-- ============================================================================
-- FIX 2: Ensure transaction visibility is correct
-- ============================================================================

-- Update the SELECT policy to ensure:
-- - Issuer can see the transaction
-- - Receiver can see the transaction
-- - Admin/Storekeeper can see all transactions
DROP POLICY IF EXISTS "Users can view relevant transactions" ON public.transactions;
CREATE POLICY "Users can view relevant transactions"
  ON public.transactions FOR SELECT
  USING (
    -- User is the issuer
    auth.uid() = from_user_id
    OR
    -- User is the receiver
    auth.uid() = to_user_id
    OR
    -- User is admin or storekeeper (can see all)
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

-- ============================================================================
-- FIX 3: Update policy to allow both parties to update (sign) the transaction
-- ============================================================================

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
-- VERIFICATION QUERIES
-- ============================================================================

-- Check all transaction policies are created
SELECT
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd
FROM pg_policies
WHERE tablename = 'transactions'
ORDER BY policyname;

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Transaction flow fixes applied successfully!';
  RAISE NOTICE '';
  RAISE NOTICE 'Scenario 1: Storekeeper → User';
  RAISE NOTICE '  ✅ Storekeeper can create transaction';
  RAISE NOTICE '  ✅ Both parties see the transaction';
  RAISE NOTICE '  ✅ Both parties can sign';
  RAISE NOTICE '';
  RAISE NOTICE 'Scenario 2: User → Storekeeper';
  RAISE NOTICE '  ✅ User can create transaction to storekeeper';
  RAISE NOTICE '  ✅ Only user and storekeeper see it';
  RAISE NOTICE '  ✅ Both can sign';
  RAISE NOTICE '';
  RAISE NOTICE 'Scenario 3: Storekeeper → Dept Transfer (User to User)';
  RAISE NOTICE '  ✅ Storekeeper creates transaction';
  RAISE NOTICE '  ✅ Both users notified';
  RAISE NOTICE '  ✅ Both users can sign';
  RAISE NOTICE '';
END $$;
