-- ============================================================================
-- Broad Transaction Check - No Filters
-- ============================================================================
-- This will show ALL data to understand what's happening

-- ============================================================================
-- PART 1: Who am I logged in as?
-- ============================================================================

SELECT 
  '👤 CURRENT AUTH USER' as info,
  auth.uid() as my_user_id,
  auth.jwt() ->> 'email' as jwt_email;

-- ============================================================================
-- PART 2: Does this user exist in users table?
-- ============================================================================

SELECT 
  '🔍 MY USER RECORD' as info,
  u.id,
  u.email,
  u.full_name,
  u.role,
  u.department,
  u.is_active
FROM users u
WHERE u.id = auth.uid();

-- ============================================================================
-- PART 3: Show ALL transactions (last 20)
-- ============================================================================

SELECT 
  '📋 ALL RECENT TRANSACTIONS' as info,
  t.id as transaction_id,
  t.transaction_number,
  t.status,
  t.from_user_id,
  t.to_user_id,
  t.issuer_signature_id,
  t.receiver_signature_id,
  t.created_at,
  u_from.full_name as from_user_name,
  u_from.role as from_user_role,
  u_to.full_name as to_user_name,
  u_to.role as to_user_role
FROM transactions t
LEFT JOIN users u_from ON u_from.id = t.from_user_id
LEFT JOIN users u_to ON u_to.id = t.to_user_id
ORDER BY t.created_at DESC
LIMIT 20;

-- ============================================================================
-- PART 4: Show transactions with pending signatures (ANY user)
-- ============================================================================

SELECT 
  '⏳ TRANSACTIONS WITH PENDING SIGNATURES' as info,
  t.id as transaction_id,
  t.transaction_number,
  t.status,
  t.from_user_id,
  t.to_user_id,
  CASE 
    WHEN t.issuer_signature_id IS NULL THEN '❌ Missing issuer signature'
    ELSE '✅ Has issuer signature'
  END as issuer_status,
  CASE 
    WHEN t.receiver_signature_id IS NULL THEN '❌ Missing receiver signature'
    ELSE '✅ Has receiver signature'
  END as receiver_status,
  t.created_at,
  u_from.full_name as from_user,
  u_to.full_name as to_user
FROM transactions t
LEFT JOIN users u_from ON u_from.id = t.from_user_id
LEFT JOIN users u_to ON u_to.id = t.to_user_id
WHERE t.issuer_signature_id IS NULL OR t.receiver_signature_id IS NULL
ORDER BY t.created_at DESC
LIMIT 10;

-- ============================================================================
-- PART 5: Show all users
-- ============================================================================

SELECT 
  '👥 ALL USERS' as info,
  u.id,
  u.email,
  u.full_name,
  u.role,
  u.department,
  u.is_active,
  CASE 
    WHEN u.id = auth.uid() THEN '👈 THIS IS ME'
    ELSE ''
  END as is_current_user
FROM users u
ORDER BY u.created_at DESC;

-- ============================================================================
-- PART 6: Count transactions by status
-- ============================================================================

SELECT 
  '📊 TRANSACTION COUNTS BY STATUS' as info,
  status,
  COUNT(*) as count
FROM transactions
GROUP BY status
ORDER BY count DESC;

-- ============================================================================
-- Instructions
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '🔍 BROAD DIAGNOSTIC COMPLETE';
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '';
  RAISE NOTICE 'Check the results:';
  RAISE NOTICE '  1. Is auth.uid() returning a value?';
  RAISE NOTICE '  2. Does that user exist in users table?';
  RAISE NOTICE '  3. Are there ANY transactions in the database?';
  RAISE NOTICE '  4. Are there transactions with pending signatures?';
  RAISE NOTICE '';
  RAISE NOTICE 'Possible issues:';
  RAISE NOTICE '  ❌ Not logged in (auth.uid() is null)';
  RAISE NOTICE '  ❌ No transactions exist yet';
  RAISE NOTICE '  ❌ User not in users table';
  RAISE NOTICE '  ❌ Logged in as wrong user';
  RAISE NOTICE '';
  RAISE NOTICE '==========================================================';
END $$;
