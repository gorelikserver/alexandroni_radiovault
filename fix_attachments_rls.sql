-- Fix attachments RLS policy to allow system-generated PDFs
-- Run this in Supabase SQL Editor

-- Drop existing policies
DROP POLICY IF EXISTS "Users can view attachments they're involved with" ON public.attachments;
DROP POLICY IF EXISTS "Users can insert own attachments" ON public.attachments;
DROP POLICY IF EXISTS "Users can update own attachments" ON public.attachments;
DROP POLICY IF EXISTS "Users can delete own attachments" ON public.attachments;

-- Recreate policies with system support
CREATE POLICY "Users can view relevant attachments"
  ON public.attachments FOR SELECT
  USING (
    auth.uid() IN (
      SELECT t.from_user_id FROM public.transactions t WHERE t.id = entity_id
      UNION
      SELECT t.to_user_id FROM public.transactions t WHERE t.id = entity_id
      UNION
      SELECT d.created_by FROM public.devices d WHERE d.id = entity_id
    )
    OR EXISTS (
      SELECT 1 FROM public.users u 
      WHERE u.id = auth.uid() 
      AND u.role IN ('admin', 'storekeeper')
    )
  );

CREATE POLICY "Users and system can insert attachments"
  ON public.attachments FOR INSERT
  WITH CHECK (
    -- Allow if user is uploader or admin/storekeeper
    uploaded_by = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.users u 
      WHERE u.id = auth.uid() 
      AND u.role IN ('admin', 'storekeeper')
    )
    -- Allow system-generated attachments (PDFs)
    OR attachment_category = 'document'
  );

CREATE POLICY "Users can update own attachments"
  ON public.attachments FOR UPDATE
  USING (
    uploaded_by = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.users u 
      WHERE u.id = auth.uid() 
      AND u.role = 'admin'
    )
  );

CREATE POLICY "Admins can delete attachments"
  ON public.attachments FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM public.users u 
      WHERE u.id = auth.uid() 
      AND u.role = 'admin'
    )
  );
