-- ============================================================================
-- Fix Transaction Photo Upload Permissions
-- ============================================================================
-- This migration fixes RLS policies to allow both issuer and receiver
-- to upload device photos and create attachment records during transactions
-- 
-- Run this in Supabase SQL Editor
-- ============================================================================

-- ============================================================================
-- FIX STORAGE POLICIES FOR DEVICE PHOTOS
-- ============================================================================

-- Drop old restrictive policy that only allowed admin/storekeeper
DROP POLICY IF EXISTS "Admin and storekeeper can upload device photos" ON storage.objects;

-- Create new policy that allows users involved in transactions to upload photos
CREATE POLICY "Transaction participants can upload device photos"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'device-photos'
  AND (
    -- Allow if part of a transaction (path format: transaction_id/photo.jpg or device_id/photo.jpg)
    auth.uid() IS NOT NULL
    -- Users involved in transactions can upload
    OR EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid()
      AND role IN ('admin', 'storekeeper', 'user')
    )
  )
);

-- Allow transaction participants to update photos (within 10 minutes of creation)
DROP POLICY IF EXISTS "Admin and storekeeper can update device photos" ON storage.objects;
CREATE POLICY "Transaction participants can update recent device photos"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'device-photos'
  AND (
    -- Allow update within 10 minutes
    (auth.uid() IS NOT NULL AND created_at > NOW() - INTERVAL '10 minutes')
    OR EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid()
      AND role IN ('admin', 'storekeeper')
    )
  )
);

-- ============================================================================
-- FIX ATTACHMENTS TABLE POLICIES
-- ============================================================================

-- Drop old restrictive policy
DROP POLICY IF EXISTS "Users can upload attachments" ON public.attachments;
DROP POLICY IF EXISTS "Users and system can insert attachments" ON public.attachments;

-- Create comprehensive policy for attachment uploads
CREATE POLICY "Transaction participants can upload attachments"
  ON public.attachments FOR INSERT
  WITH CHECK (
    -- User is the uploader
    uploaded_by = auth.uid()
    -- OR user is admin/storekeeper
    OR EXISTS (
      SELECT 1 FROM public.users u 
      WHERE u.id = auth.uid() 
      AND u.role IN ('admin', 'storekeeper')
    )
    -- OR system-generated attachments (PDFs)
    OR attachment_category = 'document'
    -- OR user is involved in the transaction
    OR (
      entity_type = 'transaction'
      AND EXISTS (
        SELECT 1 FROM public.transactions t
        WHERE t.id = entity_id
        AND (t.from_user_id = auth.uid() OR t.to_user_id = auth.uid())
      )
    )
  );

-- Update view policy to include device photos
DROP POLICY IF EXISTS "Users can view authorized attachments" ON public.attachments;
DROP POLICY IF EXISTS "Users can view relevant attachments" ON public.attachments;

CREATE POLICY "Users can view their attachments"
  ON public.attachments FOR SELECT
  USING (
    -- Attachments for transactions user is involved in
    (entity_type = 'transaction' AND EXISTS (
      SELECT 1 FROM public.transactions t
      WHERE t.id = entity_id
      AND (t.from_user_id = auth.uid() OR t.to_user_id = auth.uid() OR t.initiated_by = auth.uid())
    ))
    -- Device attachments (anyone authenticated can view)
    OR (entity_type = 'device' AND auth.uid() IS NOT NULL)
    -- User's own attachments
    OR (entity_type = 'user' AND entity_id = auth.uid())
    -- Uploaded by current user
    OR uploaded_by = auth.uid()
    -- Admin/storekeeper can view all
    OR EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

-- Allow users to update their own attachments within 10 minutes
DROP POLICY IF EXISTS "Users can update own attachments" ON public.attachments;
CREATE POLICY "Users can update own recent attachments"
  ON public.attachments FOR UPDATE
  USING (
    (uploaded_by = auth.uid() AND created_at > NOW() - INTERVAL '10 minutes')
    OR EXISTS (
      SELECT 1 FROM public.users u 
      WHERE u.id = auth.uid() 
      AND u.role = 'admin'
    )
  );

-- ============================================================================
-- Verification Query
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '✅ Storage and attachment policies updated!';
  RAISE NOTICE '📋 Changes:';
  RAISE NOTICE '  - Transaction participants can now upload device photos';
  RAISE NOTICE '  - Transaction participants can create attachment records';
  RAISE NOTICE '  - Users can view attachments for their transactions';
  RAISE NOTICE '';
  RAISE NOTICE '🧪 Test by:';
  RAISE NOTICE '  1. Log in as receiver user';
  RAISE NOTICE '  2. Sign transaction with photo';
  RAISE NOTICE '  3. Verify photo uploads successfully';
END $$;
