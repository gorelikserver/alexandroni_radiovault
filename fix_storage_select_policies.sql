-- ============================================================================
-- Fix Storage Policies for signatures and documents buckets
-- ============================================================================
-- Problem 1 (SELECT): The existing SELECT policies use split_part(name, '/', 1)
-- assuming folder structure like {transaction_id}/filename.png. But files are
-- stored as flat filenames. This causes 404 errors when downloading files.
--
-- Problem 2 (INSERT on documents): The INSERT policy only allows admin and
-- storekeeper roles. But PDF generation is triggered automatically when the
-- receiver signs, and the receiver may be a regular user. This causes
-- "new row violates row-level security policy" on PDF upload.
-- ============================================================================

-- ============================================================================
-- Fix signatures bucket SELECT policy
-- ============================================================================

DROP POLICY IF EXISTS "Users can view relevant signatures" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can read signatures" ON storage.objects;

CREATE POLICY "Authenticated users can read signatures"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'signatures'
  AND auth.uid() IS NOT NULL
);

-- ============================================================================
-- Fix documents bucket SELECT policy
-- ============================================================================

DROP POLICY IF EXISTS "Users can view relevant documents" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can read documents" ON storage.objects;

CREATE POLICY "Authenticated users can read documents"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'documents'
  AND auth.uid() IS NOT NULL
);

-- ============================================================================
-- Fix documents bucket INSERT policy
-- ============================================================================
-- Previously only admin/storekeeper could upload. But PDF generation runs
-- under the auth context of whoever signs last (could be any role).

DROP POLICY IF EXISTS "Admin and storekeeper can upload documents" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can upload documents" ON storage.objects;

CREATE POLICY "Authenticated users can upload documents"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'documents'
  AND auth.uid() IS NOT NULL
);

-- ============================================================================
-- Verification
-- ============================================================================

SELECT 
  policyname,
  cmd,
  CASE 
    WHEN qual IS NOT NULL THEN substring(qual::text, 1, 200)
    ELSE 'No USING clause'
  END as policy_using,
  CASE 
    WHEN with_check IS NOT NULL THEN substring(with_check::text, 1, 200)
    ELSE 'No WITH CHECK clause'
  END as policy_check
FROM pg_policies
WHERE schemaname = 'storage'
  AND tablename = 'objects'
  AND policyname LIKE '%documents%' OR policyname LIKE '%signatures%'
ORDER BY policyname;

DO $$
BEGIN
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '✅ Storage policies fixed!';
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '';
  RAISE NOTICE 'Changes made:';
  RAISE NOTICE '  - signatures bucket SELECT: Any authenticated user can read';
  RAISE NOTICE '  - documents bucket SELECT: Any authenticated user can read';
  RAISE NOTICE '  - documents bucket INSERT: Any authenticated user can upload';
  RAISE NOTICE '';
  RAISE NOTICE 'This fixes:';
  RAISE NOTICE '  - 404 "Object not found" when downloading signatures/docs';
  RAISE NOTICE '  - "row violates RLS policy" when receiver triggers PDF gen';
  RAISE NOTICE '==========================================================';
END $$;
