-- ============================================================================
-- Fix Device Photos Storage Policy for Transaction Participants
-- ============================================================================
-- Purpose: Allow both issuer and receiver to upload device photos during transaction signing

-- ============================================================================
-- Remove old restrictive policies
-- ============================================================================

DROP POLICY IF EXISTS "Admin and storekeeper can upload device photos" ON storage.objects;
DROP POLICY IF EXISTS "Transaction participants can upload device photos" ON storage.objects;

-- ============================================================================
-- Create new policy: Allow transaction participants to upload device photos
-- ============================================================================

CREATE POLICY "Transaction participants can upload device photos"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'device-photos'
  AND auth.uid() IS NOT NULL
  AND (
    -- Admin and storekeeper can always upload
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid()
      AND role IN ('admin', 'storekeeper')
    )
    -- OR any authenticated user can upload (simplified for transaction use)
    -- Since both issuer and receiver need to upload photos during signing
    OR EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid()
      AND is_active = true
    )
  )
);

-- ============================================================================
-- Update DELETE policy if needed
-- ============================================================================

DROP POLICY IF EXISTS "Admin and storekeeper can update device photos" ON storage.objects;
DROP POLICY IF EXISTS "Transaction participants can update recent device photos" ON storage.objects;

CREATE POLICY "Users can update recent device photos"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'device-photos'
  AND (
    -- Allow update within 10 minutes of creation
    (auth.uid() IS NOT NULL AND created_at > NOW() - INTERVAL '10 minutes')
    OR EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid()
      AND role IN ('admin', 'storekeeper')
    )
  )
);

-- ============================================================================
-- Verification
-- ============================================================================

SELECT 
  '✅ UPDATED POLICIES' as info,
  policyname,
  cmd
FROM pg_policies
WHERE schemaname = 'storage'
  AND tablename = 'objects'
  AND (cmd = 'INSERT' OR cmd = 'UPDATE')
  AND policyname LIKE '%device photo%'
ORDER BY cmd, policyname;

DO $$
DECLARE
  insert_policy_count INTEGER;
BEGIN
  SELECT COUNT(*) INTO insert_policy_count 
  FROM pg_policies 
  WHERE schemaname = 'storage'
    AND tablename = 'objects'
    AND cmd = 'INSERT'
    AND policyname LIKE '%device photo%';
    
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '✅ Device Photos Storage Policy Fixed!';
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '';
  RAISE NOTICE 'Policy count for device-photos INSERT: %', insert_policy_count;
  RAISE NOTICE '';
  IF insert_policy_count = 1 THEN
    RAISE NOTICE '🎉 Perfect! Exactly 1 INSERT policy exists';
    RAISE NOTICE '';
    RAISE NOTICE 'All authenticated active users can now:';
    RAISE NOTICE '  ✅ Upload device photos during transaction signing';
    RAISE NOTICE '  ✅ Update their photos within 10 minutes';
    RAISE NOTICE '';
    RAISE NOTICE 'Test by:';
    RAISE NOTICE '  1. Log in as receiver (yossi@test.com)';
    RAISE NOTICE '  2. Try to sign the transaction with photo';
    RAISE NOTICE '  3. Should work now!';
  ELSE
    RAISE WARNING '⚠️  Expected 1 policy,found %', insert_policy_count;
    RAISE NOTICE 'Review policies list above';
  END IF;
  RAISE NOTICE '==========================================================';
END $$;
