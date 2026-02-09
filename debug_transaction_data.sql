-- ============================================================================
-- Debug Transaction Data for Signature Submission
-- ============================================================================
-- Purpose: Check if the transaction data is correctly set up for receiver to sign
-- Replace 'TRANSACTION_ID_HERE' with the actual failing transaction ID

-- ============================================================================
-- PART 1: Check the transaction record
-- ============================================================================

SELECT 
  '📋 TRANSACTION DATA' as info,
  id,
  transaction_number,
  from_user_id,
  to_user_id,
  initiated_by,
  status,
  issuer_signature_id,
  receiver_signature_id,
  created_at
FROM transactions
WHERE id = 'TRANSACTION_ID_HERE';  -- REPLACE WITH ACTUAL ID

-- ============================================================================
-- PART 2: Check current user context
-- ============================================================================

SELECT 
  '👤 CURRENT USER' as info,
  auth.uid() as current_user_id,
  u.email,
  u.full_name,
  u.role,
  u.department
FROM users u
WHERE u.id = auth.uid();

-- ============================================================================
-- PART 3: Check if current user is allowed to sign
-- ============================================================================

SELECT 
  '🔐 SIGNATURE PERMISSION CHECK' as info,
  t.id as transaction_id,
  t.from_user_id,
  t.to_user_id,
  auth.uid() as current_user_id,
  CASE 
    WHEN auth.uid() = t.from_user_id THEN '✅ User is ISSUER (from_user_id)'
    WHEN auth.uid() = t.to_user_id THEN '✅ User is RECEIVER (to_user_id)'
    ELSE '❌ User is NOT part of this transaction!'
  END as user_role_in_transaction,
  CASE 
    WHEN auth.uid() = t.from_user_id OR auth.uid() = t.to_user_id THEN 
      '✅ SHOULD be able to create signature'
    ELSE 
      '❌ CANNOT create signature - not part of transaction'
  END as can_create_signature
FROM transactions t
WHERE t.id = 'TRANSACTION_ID_HERE';  -- REPLACE WITH ACTUAL ID

-- ============================================================================
-- PART 4: Check from_user and to_user details
-- ============================================================================

SELECT 
  '👥 TRANSACTION PARTIES' as info,
  t.id as transaction_id,
  'FROM (Issuer)' as party,
  u1.id as user_id,
  u1.email,
  u1.full_name,
  u1.role as user_role
FROM transactions t
JOIN users u1 ON u1.id = t.from_user_id
WHERE t.id = 'TRANSACTION_ID_HERE'  -- REPLACE WITH ACTUAL ID

UNION ALL

SELECT 
  '👥 TRANSACTION PARTIES',
  t.id,
  'TO (Receiver)',
  u2.id,
  u2.email,
  u2.full_name,
  u2.role
FROM transactions t
JOIN users u2 ON u2.id = t.to_user_id
WHERE t.id = 'TRANSACTION_ID_HERE';  -- REPLACE WITH ACTUAL ID

-- ============================================================================
-- PART 5: Simulate the signature INSERT to test the policy
-- ============================================================================

-- First, check what would happen if we try to insert
SELECT 
  '🧪 SIGNATURE INSERT SIMULATION' as info,
  auth.uid() = auth.uid() as "auth.uid() = user_id would be TRUE",
  EXISTS (
    SELECT 1 FROM transactions t
    WHERE t.id = 'TRANSACTION_ID_HERE'  -- REPLACE WITH ACTUAL ID
    AND (t.from_user_id = auth.uid() OR t.to_user_id = auth.uid())
  ) as "User is in transaction?",
  EXISTS (
    SELECT 1 FROM users
    WHERE users.id = auth.uid() 
    AND users.role IN ('admin', 'storekeeper')
  ) as "User is admin/storekeeper?";

-- ============================================================================
-- Instructions
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '🐛 TRANSACTION DEBUG COMPLETE';
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '';
  RAISE NOTICE 'What to check in results:';
  RAISE NOTICE '  1. Is to_user_id set correctly?';
  RAISE NOTICE '  2. Does to_user_id match current logged-in user?';
  RAISE NOTICE '  3. Is the transaction status allowing signatures?';
  RAISE NOTICE '  4. Do both users exist and are active?';
  RAISE NOTICE '';
  RAISE NOTICE 'Common issues:';
  RAISE NOTICE '  ❌ to_user_id is NULL';
  RAISE NOTICE '  ❌ to_user_id is wrong user';
  RAISE NOTICE '  ❌ Current user is not the to_user_id';
  RAISE NOTICE '  ❌ Transaction ID mismatch';
  RAISE NOTICE '';
  RAISE NOTICE 'Share ALL results with developer';
  RAISE NOTICE '==========================================================';
END $$;
