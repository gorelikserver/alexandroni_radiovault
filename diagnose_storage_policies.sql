-- ============================================================================
-- Diagnose Device Photos Storage Policies
-- ============================================================================

-- Check all INSERT policies on storage.objects for device-photos bucket
SELECT 
  '📸 DEVICE PHOTOS STORAGE POLICIES' as info,
  policyname,
  cmd,
  CASE 
    WHEN with_check IS NOT NULL THEN substring(with_check::text, 1, 200)
    ELSE 'No WITH CHECK'
  END as policy_logic_preview
FROM pg_policies
WHERE schemaname = 'storage'
  AND tablename = 'objects'
  AND cmd = 'INSERT'
  AND with_check::text LIKE '%device-photos%'
ORDER BY policyname;

-- Show full policy details
SELECT 
  '📋 FULL POLICY DETAILS' as info,
  policyname,
  with_check
FROM pg_policies
WHERE schemaname = 'storage'
  AND tablename = 'objects'
  AND cmd = 'INSERT'
  AND with_check::text LIKE '%device-photos%';

DO $$
BEGIN
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '📸 Check the device-photos INSERT policies above';
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '';
  RAISE NOTICE 'The policy should allow:';
  RAISE NOTICE '  ✅ Admin and storekeeper (always)';
  RAISE NOTICE '  ✅ Users involved in transactions';
  RAISE NOTICE '  ✅ Any authenticated user for transaction photos';
  RAISE NOTICE '';
  RAISE NOTICE 'Share the complete output with developer';
  RAISE NOTICE '==========================================================';
END $$;
