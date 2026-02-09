-- ============================================================================
-- Find Pending Transactions for Current User
-- ============================================================================
-- Purpose: Find transactions where current user needs to sign
-- Run this first to find the transaction ID that's failing

-- ============================================================================
-- PART 1: Show transactions where I'm the receiver and need to sign
-- ============================================================================

SELECT 
  '🔍 TRANSACTIONS NEEDING MY SIGNATURE (as receiver)' as info,
  t.id as transaction_id,
  t.transaction_number,
  t.status,
  t.from_user_id,
  t.to_user_id,
  auth.uid() as my_user_id,
  CASE 
    WHEN t.to_user_id = auth.uid() THEN '✅ I am the RECEIVER'
    ELSE '❌ I am NOT the receiver'
  END as my_role,
  t.issuer_signature_id IS NOT NULL as issuer_signed,
  t.receiver_signature_id IS NOT NULL as receiver_signed,
  t.created_at,
  u_from.full_name as from_user_name,
  u_to.full_name as to_user_name
FROM transactions t
LEFT JOIN users u_from ON u_from.id = t.from_user_id
LEFT JOIN users u_to ON u_to.id = t.to_user_id
WHERE t.to_user_id = auth.uid()
  AND t.receiver_signature_id IS NULL
  AND t.status IN ('pending_receiver', 'pending_signatures')
ORDER BY t.created_at DESC
LIMIT 10;

-- ============================================================================
-- PART 2: Show transactions where I'm the issuer and need to sign
-- ============================================================================

SELECT 
  '🔍 TRANSACTIONS NEEDING MY SIGNATURE (as issuer)' as info,
  t.id as transaction_id,
  t.transaction_number,
  t.status,
  t.from_user_id,
  t.to_user_id,
  auth.uid() as my_user_id,
  CASE 
    WHEN t.from_user_id = auth.uid() THEN '✅ I am the ISSUER'
    ELSE '❌ I am NOT the issuer'
  END as my_role,
  t.issuer_signature_id IS NOT NULL as issuer_signed,
  t.receiver_signature_id IS NOT NULL as receiver_signed,
  t.created_at,
  u_from.full_name as from_user_name,
  u_to.full_name as to_user_name
FROM transactions t
LEFT JOIN users u_from ON u_from.id = t.from_user_id
LEFT JOIN users u_to ON u_to.id = t.to_user_id
WHERE t.from_user_id = auth.uid()
  AND t.issuer_signature_id IS NULL
  AND t.status IN ('pending_receiver', 'pending_signatures')
ORDER BY t.created_at DESC
LIMIT 10;

-- ============================================================================
-- PART 3: Show my user info
-- ============================================================================

SELECT 
  '👤 MY USER INFO' as info,
  auth.uid() as my_user_id,
  u.email,
  u.full_name,
  u.role,
  u.department,
  u.is_active
FROM users u
WHERE u.id = auth.uid();

-- ============================================================================
-- PART 4: Show ALL recent transactions involving me
-- ============================================================================

SELECT 
  '📋 ALL MY RECENT TRANSACTIONS' as info,
  t.id as transaction_id,
  t.transaction_number,
  t.status,
  CASE 
    WHEN t.from_user_id = auth.uid() THEN 'I am ISSUER'
    WHEN t.to_user_id = auth.uid() THEN 'I am RECEIVER'
    ELSE 'Unknown'
  END as my_role,
  t.issuer_signature_id IS NOT NULL as issuer_signed,
  t.receiver_signature_id IS NOT NULL as receiver_signed,
  t.created_at,
  u_from.full_name as from_user,
  u_to.full_name as to_user
FROM transactions t
LEFT JOIN users u_from ON u_from.id = t.from_user_id
LEFT JOIN users u_to ON u_to.id = t.to_user_id
WHERE t.from_user_id = auth.uid() OR t.to_user_id = auth.uid()
ORDER BY t.created_at DESC
LIMIT 20;

-- ============================================================================
-- Instructions
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '🔎 TRANSACTION SEARCH COMPLETE';
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '';
  RAISE NOTICE 'Look for the transaction that is failing:';
  RAISE NOTICE '  1. Check "TRANSACTIONS NEEDING MY SIGNATURE (as receiver)"';
  RAISE NOTICE '  2. Copy the transaction_id from the failing transaction';
  RAISE NOTICE '  3. Share the full row with developer';
  RAISE NOTICE '';
  RAISE NOTICE 'What to look for:';
  RAISE NOTICE '  ✅ Transaction status should be "pending_receiver"';
  RAISE NOTICE '  ✅ issuer_signed should be TRUE';
  RAISE NOTICE '  ✅ receiver_signed should be FALSE';
  RAISE NOTICE '  ✅ Your user_id should match to_user_id';
  RAISE NOTICE '';
  RAISE NOTICE '==========================================================';
END $$;
