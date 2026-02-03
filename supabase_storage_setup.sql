-- ============================================================================
-- Radio Device Inventory Management System - Storage Buckets Setup
-- ============================================================================
-- Run this script AFTER supabase_setup.sql
-- This creates all storage buckets and their access policies
-- ============================================================================

-- ============================================================================
-- CREATE STORAGE BUCKETS
-- ============================================================================
-- Note: Run these commands in Supabase Dashboard → Storage → New Bucket
-- Or use the SQL below to create them programmatically

-- Create device-photos bucket (public)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'device-photos',
  'device-photos',
  true,
  5242880, -- 5MB limit
  ARRAY['image/jpeg', 'image/png', 'image/jpg', 'image/webp']
)
ON CONFLICT (id) DO NOTHING;

-- Create signatures bucket (private)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'signatures',
  'signatures',
  false,
  1048576, -- 1MB limit
  ARRAY['image/png', 'image/svg+xml']
)
ON CONFLICT (id) DO NOTHING;

-- Create documents bucket (private)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'documents',
  'documents',
  false,
  10485760, -- 10MB limit
  ARRAY['application/pdf', 'image/jpeg', 'image/png', 'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document']
)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- STORAGE POLICIES - device-photos bucket (public)
-- ============================================================================

-- Anyone authenticated can view device photos
DROP POLICY IF EXISTS "Authenticated users can view device photos" ON storage.objects;
CREATE POLICY "Authenticated users can view device photos"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'device-photos'
  AND auth.uid() IS NOT NULL
);

-- Admin and storekeeper can upload device photos
DROP POLICY IF EXISTS "Admin and storekeeper can upload device photos" ON storage.objects;
CREATE POLICY "Admin and storekeeper can upload device photos"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'device-photos'
  AND EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid()
    AND role IN ('admin', 'storekeeper')
  )
);

-- Admin and storekeeper can update device photos
DROP POLICY IF EXISTS "Admin and storekeeper can update device photos" ON storage.objects;
CREATE POLICY "Admin and storekeeper can update device photos"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'device-photos'
  AND EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid()
    AND role IN ('admin', 'storekeeper')
  )
);

-- Only admin can delete device photos
DROP POLICY IF EXISTS "Only admin can delete device photos" ON storage.objects;
CREATE POLICY "Only admin can delete device photos"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'device-photos'
  AND EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid()
    AND role = 'admin'
  )
);

-- ============================================================================
-- STORAGE POLICIES - signatures bucket (private)
-- ============================================================================

-- Users can view signatures for their transactions
DROP POLICY IF EXISTS "Users can view relevant signatures" ON storage.objects;
CREATE POLICY "Users can view relevant signatures"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'signatures'
  AND (
    -- Extract transaction_id from path (format: {transaction_id}/{user_id}_signature.png)
    EXISTS (
      SELECT 1 FROM public.transactions t
      WHERE t.id::text = split_part(name, '/', 1)
      AND (
        t.from_user_id = auth.uid()
        OR t.to_user_id = auth.uid()
        OR t.initiated_by = auth.uid()
      )
    )
    OR EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid()
      AND role IN ('admin', 'storekeeper')
    )
  )
);

-- Users can upload their own signatures
DROP POLICY IF EXISTS "Users can upload own signatures" ON storage.objects;
CREATE POLICY "Users can upload own signatures"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'signatures'
  AND auth.uid() IS NOT NULL
  -- Path should contain user's own id
  AND name LIKE '%' || auth.uid()::text || '%'
);

-- Users can update their own signatures (within 5 minutes)
DROP POLICY IF EXISTS "Users can update own recent signatures" ON storage.objects;
CREATE POLICY "Users can update own recent signatures"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'signatures'
  AND (
    (name LIKE '%' || auth.uid()::text || '%'
     AND created_at > NOW() - INTERVAL '5 minutes')
    OR EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid()
      AND role IN ('admin', 'storekeeper')
    )
  )
);

-- Only admin can delete signatures
DROP POLICY IF EXISTS "Only admin can delete signatures" ON storage.objects;
CREATE POLICY "Only admin can delete signatures"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'signatures'
  AND EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid()
    AND role = 'admin'
  )
);

-- ============================================================================
-- STORAGE POLICIES - documents bucket (private)
-- ============================================================================

-- Users can view documents for their transactions
DROP POLICY IF EXISTS "Users can view relevant documents" ON storage.objects;
CREATE POLICY "Users can view relevant documents"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'documents'
  AND (
    -- Extract transaction_id from path
    EXISTS (
      SELECT 1 FROM public.transactions t
      WHERE t.id::text = split_part(name, '/', 1)
      AND (
        t.from_user_id = auth.uid()
        OR t.to_user_id = auth.uid()
        OR t.initiated_by = auth.uid()
      )
    )
    OR EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid()
      AND role IN ('admin', 'storekeeper')
    )
  )
);

-- Admin and storekeeper can upload documents
DROP POLICY IF EXISTS "Admin and storekeeper can upload documents" ON storage.objects;
CREATE POLICY "Admin and storekeeper can upload documents"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'documents'
  AND EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid()
    AND role IN ('admin', 'storekeeper')
  )
);

-- Admin and storekeeper can update documents
DROP POLICY IF EXISTS "Admin and storekeeper can update documents" ON storage.objects;
CREATE POLICY "Admin and storekeeper can update documents"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'documents'
  AND EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid()
    AND role IN ('admin', 'storekeeper')
  )
);

-- Only admin can delete documents
DROP POLICY IF EXISTS "Only admin can delete documents" ON storage.objects;
CREATE POLICY "Only admin can delete documents"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'documents'
  AND EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid()
    AND role = 'admin'
  )
);

-- ============================================================================
-- HELPER FUNCTIONS FOR FILE MANAGEMENT
-- ============================================================================

-- Function to get file URL
CREATE OR REPLACE FUNCTION get_file_url(
  bucket_name TEXT,
  file_path TEXT
)
RETURNS TEXT AS $$
DECLARE
  project_url TEXT;
BEGIN
  -- Get the Supabase project URL (you'll need to update this)
  project_url := current_setting('app.settings.supabase_url', true);

  IF project_url IS NULL THEN
    project_url := 'https://your-project.supabase.co';
  END IF;

  RETURN project_url || '/storage/v1/object/public/' || bucket_name || '/' || file_path;
END;
$$ LANGUAGE plpgsql;

-- Function to delete old files (cleanup)
CREATE OR REPLACE FUNCTION cleanup_old_files(
  bucket_name TEXT,
  days_old INTEGER DEFAULT 365
)
RETURNS INTEGER AS $$
DECLARE
  deleted_count INTEGER;
BEGIN
  DELETE FROM storage.objects
  WHERE bucket_id = bucket_name
    AND created_at < NOW() - (days_old || ' days')::INTERVAL;

  GET DIAGNOSTICS deleted_count = ROW_COUNT;
  RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Function to get storage stats
CREATE OR REPLACE FUNCTION get_storage_stats()
RETURNS TABLE(
  bucket_name TEXT,
  file_count BIGINT,
  total_size_mb NUMERIC
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    bucket_id::TEXT,
    COUNT(*)::BIGINT,
    ROUND((SUM(COALESCE((metadata->>'size')::BIGINT, 0)) / 1048576.0)::NUMERIC, 2)
  FROM storage.objects
  GROUP BY bucket_id;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- VERIFICATION QUERIES
-- ============================================================================

-- Check buckets created
SELECT
  id,
  name,
  public,
  file_size_limit / 1048576 as max_size_mb,
  allowed_mime_types,
  created_at
FROM storage.buckets
WHERE id IN ('device-photos', 'signatures', 'documents')
ORDER BY name;

-- Check storage policies
SELECT
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd
FROM pg_policies
WHERE schemaname = 'storage'
  AND tablename = 'objects'
ORDER BY policyname;

-- Get current storage stats
SELECT * FROM get_storage_stats();

-- ============================================================================
-- SETUP COMPLETE!
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '✅ Storage buckets and policies setup complete!';
  RAISE NOTICE '';
  RAISE NOTICE '📁 Created buckets:';
  RAISE NOTICE '  - device-photos (public, 5MB, images only)';
  RAISE NOTICE '  - signatures (private, 1MB, png/svg only)';
  RAISE NOTICE '  - documents (private, 10MB, docs/images)';
  RAISE NOTICE '';
  RAISE NOTICE '🔐 Security policies:';
  RAISE NOTICE '  ✓ Role-based access control (Admin, Storekeeper, User)';
  RAISE NOTICE '  ✓ Transaction-based document access';
  RAISE NOTICE '  ✓ User-specific signature upload';
  RAISE NOTICE '  ✓ File size and type restrictions';
  RAISE NOTICE '';
  RAISE NOTICE '⚙️ Helper functions created:';
  RAISE NOTICE '  - get_file_url(bucket, path)';
  RAISE NOTICE '  - cleanup_old_files(bucket, days)';
  RAISE NOTICE '  - get_storage_stats()';
  RAISE NOTICE '';
  RAISE NOTICE 'Next steps:';
  RAISE NOTICE '1. Create your first admin user in Supabase Authentication';
  RAISE NOTICE '2. Add user record to public.users table';
  RAISE NOTICE '3. Test file upload from your Flutter app';
END $$;
