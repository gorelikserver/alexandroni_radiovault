-- ============================================================================
-- RLS Policy Diagnostic Query
-- ============================================================================
-- Purpose: Show all current RLS policies on transactions, signatures, attachments
-- Run this in Supabase SQL Editor to see the ACTUAL current state

-- ============================================================================
-- PART 1: Show all policies with their logic
-- ============================================================================

SELECT 
  '🔍 TRANSACTIONS UPDATE POLICIES' as section,
  policyname as policy_name,
  cmd as command,
  CASE 
    WHEN qual IS NOT NULL THEN 'USING: ' || qual 
    ELSE 'No USING clause'
  END as using_clause,
  CASE 
    WHEN with_check IS NOT NULL THEN 'WITH CHECK: ' || with_check 
    ELSE 'No WITH CHECK clause'
  END as with_check_clause
FROM pg_policies
WHERE tablename = 'transactions' AND cmd = 'UPDATE'

UNION ALL

SELECT 
  '🔍 SIGNATURES INSERT POLICIES' as section,
  policyname,
  cmd,
  CASE 
    WHEN qual IS NOT NULL THEN 'USING: ' || qual 
    ELSE 'No USING clause'
  END,
  CASE 
    WHEN with_check IS NOT NULL THEN 'WITH CHECK: ' || with_check 
    ELSE 'No WITH CHECK clause'
  END
FROM pg_policies
WHERE tablename = 'signatures' AND cmd = 'INSERT'

UNION ALL

SELECT 
  '🔍 ATTACHMENTS INSERT POLICIES' as section,
  policyname,
  cmd,
  CASE 
    WHEN qual IS NOT NULL THEN 'USING: ' || qual 
    ELSE 'No USING clause'
  END,
  CASE 
    WHEN with_check IS NOT NULL THEN 'WITH CHECK: ' || with_check 
    ELSE 'No WITH CHECK clause'
  END
FROM pg_policies
WHERE tablename = 'attachments' AND cmd = 'INSERT'

ORDER BY section, policy_name;

-- ============================================================================
-- PART 2: Count policies per table/action (should be 1 each)
-- ============================================================================

SELECT 
  '📊 POLICY COUNTS' as info,
  tablename,
  cmd,
  COUNT(*) as policy_count,
  CASE 
    WHEN COUNT(*) = 1 THEN '✅ Good'
    WHEN COUNT(*) > 1 THEN '❌ DUPLICATE - Need cleanup'
    ELSE '⚠️  Missing policy'
  END as status
FROM pg_policies
WHERE tablename IN ('transactions', 'signatures', 'attachments')
  AND cmd IN ('UPDATE', 'INSERT')
GROUP BY tablename, cmd
ORDER BY tablename, cmd;

-- ============================================================================
-- PART 3: List all policy names for easy DROP commands
-- ============================================================================

SELECT 
  '📝 DROP COMMANDS' as info,
  tablename,
  cmd,
  'DROP POLICY IF EXISTS "' || policyname || '" ON public.' || tablename || ';' as drop_command
FROM pg_policies
WHERE tablename IN ('transactions', 'signatures', 'attachments')
  AND cmd IN ('UPDATE', 'INSERT')
ORDER BY tablename, cmd, policyname;

-- ============================================================================
-- PART 4: Show full policy definitions
-- ============================================================================

SELECT 
  '📋 FULL POLICY DETAILS' as info,
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE tablename IN ('transactions', 'signatures', 'attachments')
  AND cmd IN ('UPDATE', 'INSERT')
ORDER BY tablename, cmd, policyname;

-- ============================================================================
-- Instructions
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '📊 RLS POLICY DIAGNOSTIC COMPLETE';
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '';
  RAISE NOTICE 'Review the results above to understand:';
  RAISE NOTICE '  1. Which policies currently exist';
  RAISE NOTICE '  2. How many policies per table/action (should be 1)';
  RAISE NOTICE '  3. The actual logic in each policy';
  RAISE NOTICE '  4. DROP commands to remove duplicates';
  RAISE NOTICE '';
  RAISE NOTICE 'Expected state:';
  RAISE NOTICE '  ✅ transactions UPDATE: 1 policy';
  RAISE NOTICE '  ✅ signatures INSERT: 1 policy';
  RAISE NOTICE '  ✅ attachments INSERT: 1 policy';
  RAISE NOTICE '';
  RAISE NOTICE 'Next: Share results with developer for analysis';
  RAISE NOTICE '==========================================================';
END $$;
