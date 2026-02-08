-- ============================================================================
-- Migration: Add Signature Foreign Keys and Device Status Updates
-- Date: 2026-02-08
-- Description: Adds signature foreign keys to transactions table and updates
--              device status enum to support new statuses
-- ============================================================================

-- 1. Add signature foreign key columns to transactions table
-- ============================================================================
ALTER TABLE public.transactions
ADD COLUMN IF NOT EXISTS issuer_signature_id UUID REFERENCES public.signatures(id),
ADD COLUMN IF NOT EXISTS receiver_signature_id UUID REFERENCES public.signatures(id),
ADD COLUMN IF NOT EXISTS pdf_url TEXT;

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_transactions_issuer_signature ON public.transactions(issuer_signature_id);
CREATE INDEX IF NOT EXISTS idx_transactions_receiver_signature ON public.transactions(receiver_signature_id);

-- 2. Update devices table to support new status values
-- ============================================================================
-- Drop existing constraint
ALTER TABLE public.devices
DROP CONSTRAINT IF EXISTS devices_status_check;

-- Add new constraint with all 7 statuses
ALTER TABLE public.devices
ADD CONSTRAINT devices_status_check
CHECK (status IN ('available', 'checkedOut', 'inTransit', 'maintenance', 'broken', 'returnedToWarehouse', 'retired'));

-- Add new columns for status tracking
ALTER TABLE public.devices
ADD COLUMN IF NOT EXISTS status_notes TEXT,
ADD COLUMN IF NOT EXISTS status_changed_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS status_changed_by UUID REFERENCES public.users(id);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_devices_status_changed_by ON public.devices(status_changed_by);

-- 3. Update device allocations to track transaction_id
-- ============================================================================
ALTER TABLE public.device_allocations
ADD COLUMN IF NOT EXISTS transaction_id UUID REFERENCES public.transactions(id);

CREATE INDEX IF NOT EXISTS idx_allocations_transaction_id ON public.device_allocations(transaction_id);

-- 4. Create function to auto-generate PDF after both signatures
-- ============================================================================
CREATE OR REPLACE FUNCTION check_signatures_and_trigger_pdf()
RETURNS TRIGGER AS $$
BEGIN
  -- Check if both signatures are now present
  IF NEW.issuer_signature_id IS NOT NULL AND NEW.receiver_signature_id IS NOT NULL THEN
    -- Update status to indicate both signatures complete
    -- The application will handle actual PDF generation
    NEW.status = 'signatures_complete';
    NEW.updated_at = NOW();

    -- Create notification for both parties
    INSERT INTO public.notifications (user_id, title, message, type, entity_type, entity_id)
    VALUES
      (NEW.from_user_id, 'העברה הושלמה', 'שתי החתימות התקבלו. מסמך PDF בהכנה.', 'transaction_completed', 'transaction', NEW.id),
      (NEW.to_user_id, 'העברה הושלמה', 'שתי החתימות התקבלו. מסמך PDF בהכנה.', 'transaction_completed', 'transaction', NEW.id);
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Drop trigger if exists and create new one
DROP TRIGGER IF EXISTS trigger_pdf_after_signatures ON public.transactions;
CREATE TRIGGER trigger_pdf_after_signatures
  BEFORE UPDATE ON public.transactions
  FOR EACH ROW
  WHEN (NEW.issuer_signature_id IS NOT NULL AND NEW.receiver_signature_id IS NOT NULL)
  EXECUTE FUNCTION check_signatures_and_trigger_pdf();

-- 5. Update transaction status enum to match new flow
-- ============================================================================
ALTER TABLE public.transactions
DROP CONSTRAINT IF EXISTS transactions_status_check;

ALTER TABLE public.transactions
ADD CONSTRAINT transactions_status_check
CHECK (status IN (
  'draft',              -- Initial creation
  'pending_signatures',  -- Waiting for signatures
  'pending_receiver',    -- Issuer signed, waiting for receiver
  'signatures_complete', -- Both signed, generating PDF
  'completed',           -- PDF generated, transaction complete
  'rejected',
  'cancelled'
));

-- 6. Add helper function to get transaction with all related data
-- ============================================================================
CREATE OR REPLACE FUNCTION get_transaction_full_data(transaction_uuid UUID)
RETURNS TABLE (
  transaction_id UUID,
  transaction_number VARCHAR,
  transaction_type VARCHAR,
  transaction_status VARCHAR,
  device_id UUID,
  device_model VARCHAR,
  device_serial VARCHAR,
  quantity INTEGER,
  department VARCHAR,
  issuer_id UUID,
  issuer_name VARCHAR,
  issuer_signature_url TEXT,
  receiver_id UUID,
  receiver_name VARCHAR,
  receiver_signature_url TEXT,
  photo_urls TEXT[],
  pdf_url TEXT,
  created_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    t.id,
    t.transaction_number,
    t.transaction_type,
    t.status,
    d.id,
    d.model_type,
    d.serial_number,
    t.quantity,
    t.department,
    uf.id,
    uf.full_name,
    sig_i.signature_url,
    ut.id,
    ut.full_name,
    sig_r.signature_url,
    ARRAY_AGG(DISTINCT a.file_url) FILTER (WHERE a.attachment_category = 'device_photo'),
    t.pdf_url,
    t.created_at,
    t.completed_at
  FROM public.transactions t
  JOIN public.devices d ON t.device_id = d.id
  LEFT JOIN public.users uf ON t.from_user_id = uf.id
  JOIN public.users ut ON t.to_user_id = ut.id
  LEFT JOIN public.signatures sig_i ON t.issuer_signature_id = sig_i.id
  LEFT JOIN public.signatures sig_r ON t.receiver_signature_id = sig_r.id
  LEFT JOIN public.attachments a ON a.entity_id = t.id AND a.entity_type = 'transaction'
  WHERE t.id = transaction_uuid
  GROUP BY
    t.id, t.transaction_number, t.transaction_type, t.status,
    d.id, d.model_type, d.serial_number, t.quantity, t.department,
    uf.id, uf.full_name, sig_i.signature_url,
    ut.id, ut.full_name, sig_r.signature_url,
    t.pdf_url, t.created_at, t.completed_at;
END;
$$ LANGUAGE plpgsql;

-- 7. Update RLS policies for new columns
-- ============================================================================
-- No changes needed - existing policies cover new columns

-- 8. Verification
-- ============================================================================
DO $$
BEGIN
  RAISE NOTICE '✅ Migration complete!';
  RAISE NOTICE 'Added columns:';
  RAISE NOTICE '  - transactions.issuer_signature_id';
  RAISE NOTICE '  - transactions.receiver_signature_id';
  RAISE NOTICE '  - transactions.pdf_url';
  RAISE NOTICE '  - devices.status_notes';
  RAISE NOTICE '  - devices.status_changed_at';
  RAISE NOTICE '  - devices.status_changed_by';
  RAISE NOTICE '  - device_allocations.transaction_id';
  RAISE NOTICE 'Updated device status enum to 7 values';
  RAISE NOTICE 'Updated transaction status enum';
  RAISE NOTICE 'Created trigger for PDF generation after signatures';
END $$;
