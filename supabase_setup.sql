-- ============================================================================
-- Radio Device Inventory Management System - Complete Database Setup
-- ============================================================================
-- Run this script in Supabase SQL Editor to set up the entire database
-- Go to: https://app.supabase.com → Your Project → SQL Editor → New Query
-- Paste this entire file and click "Run"
-- ============================================================================

-- Enable Required Extensions
-- ============================================================================
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

-- ============================================================================
-- HELPER FUNCTIONS (Create these first)
-- ============================================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function to generate transaction numbers
CREATE OR REPLACE FUNCTION generate_transaction_number()
RETURNS TEXT AS $$
DECLARE
  new_number TEXT;
  year_month TEXT;
  sequence_num INTEGER;
BEGIN
  year_month := TO_CHAR(NOW(), 'YYYYMM');

  SELECT COALESCE(MAX(CAST(SUBSTRING(transaction_number FROM 8) AS INTEGER)), 0) + 1
  INTO sequence_num
  FROM public.transactions
  WHERE transaction_number LIKE year_month || '%';

  new_number := year_month || LPAD(sequence_num::TEXT, 5, '0');
  RETURN new_number;
END;
$$ LANGUAGE plpgsql;

-- Function to update device quantity
CREATE OR REPLACE FUNCTION update_device_quantity(
  device_uuid UUID,
  quantity_change INTEGER
)
RETURNS VOID AS $$
BEGIN
  UPDATE public.devices
  SET available_quantity = available_quantity + quantity_change,
      updated_at = NOW()
  WHERE id = device_uuid;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Device not found';
  END IF;

  -- Check if quantity is valid
  IF (SELECT available_quantity FROM public.devices WHERE id = device_uuid) < 0 THEN
    RAISE EXCEPTION 'Insufficient quantity';
  END IF;
END;
$$ LANGUAGE plpgsql;

-- Function to check low stock devices
CREATE OR REPLACE FUNCTION check_low_stock()
RETURNS TABLE(device_id UUID, device_name VARCHAR, current_qty INTEGER, min_qty INTEGER) AS $$
BEGIN
  RETURN QUERY
  SELECT
    d.id,
    d.model_type::VARCHAR,
    d.available_quantity,
    d.min_stock_level
  FROM public.devices d
  WHERE d.available_quantity <= d.min_stock_level
    AND d.status = 'active';
END;
$$ LANGUAGE plpgsql;

-- Function to create audit log entries
CREATE OR REPLACE FUNCTION create_audit_entry()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.audit_log (
    user_id,
    action,
    entity_type,
    entity_id,
    old_values,
    new_values
  )
  VALUES (
    auth.uid(),
    TG_OP,
    TG_TABLE_NAME,
    COALESCE(NEW.id, OLD.id),
    CASE WHEN TG_OP = 'DELETE' THEN row_to_json(OLD) ELSE NULL END,
    CASE WHEN TG_OP IN ('INSERT', 'UPDATE') THEN row_to_json(NEW) ELSE NULL END
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function to complete device transfer
CREATE OR REPLACE FUNCTION complete_device_transfer(
  transaction_id UUID,
  device_id UUID,
  quantity INTEGER,
  to_user_id UUID,
  department VARCHAR
)
RETURNS VOID AS $$
BEGIN
  -- Update device quantities
  UPDATE public.devices
  SET available_quantity = available_quantity - quantity,
      updated_at = NOW()
  WHERE id = device_id;

  -- Verify sufficient quantity
  IF (SELECT available_quantity FROM public.devices WHERE id = device_id) < 0 THEN
    RAISE EXCEPTION 'Insufficient device quantity';
  END IF;

  -- Create allocation
  INSERT INTO public.device_allocations (
    device_id,
    user_id,
    quantity,
    department,
    allocated_by,
    status
  ) VALUES (
    device_id,
    to_user_id,
    quantity,
    department,
    auth.uid(),
    'active'
  );

  -- Check for low stock
  IF (
    SELECT available_quantity <= min_stock_level
    FROM public.devices
    WHERE id = device_id
  ) THEN
    -- Create low stock notification for admins
    INSERT INTO public.notifications (user_id, title, message, type, entity_type, entity_id)
    SELECT
      id,
      'מלאי נמוך',
      'מלאי נמוך עבור ' || (SELECT model_type FROM public.devices WHERE id = device_id),
      'low_stock',
      'device',
      device_id
    FROM public.users
    WHERE role = 'admin';
  END IF;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- DROP EXISTING TABLES (if you want to recreate from scratch)
-- ============================================================================
-- UNCOMMENT THE FOLLOWING LINES IF YOU WANT TO DROP ALL EXISTING TABLES
-- WARNING: This will delete all data!

-- DROP TABLE IF EXISTS public.audit_log CASCADE;
-- DROP TABLE IF EXISTS public.notifications CASCADE;
-- DROP TABLE IF EXISTS public.attachments CASCADE;
-- DROP TABLE IF EXISTS public.signatures CASCADE;
-- DROP TABLE IF EXISTS public.transactions CASCADE;
-- DROP TABLE IF EXISTS public.device_allocations CASCADE;
-- DROP TABLE IF EXISTS public.devices CASCADE;
-- DROP TABLE IF EXISTS public.departments CASCADE;
-- DROP TABLE IF EXISTS public.users CASCADE;

-- ============================================================================
-- TABLE CREATION
-- ============================================================================

-- 1. Users Table (Create first - no dependencies)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email VARCHAR(255) UNIQUE NOT NULL,
  full_name VARCHAR(255) NOT NULL,
  role VARCHAR(50) NOT NULL CHECK (role IN ('admin', 'storekeeper', 'user')),
  department VARCHAR(255),
  phone VARCHAR(20),
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_users_role ON public.users(role);
CREATE INDEX IF NOT EXISTS idx_users_department ON public.users(department);
CREATE INDEX IF NOT EXISTS idx_users_is_active ON public.users(is_active);

-- 2. Departments Table
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.departments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) UNIQUE NOT NULL,
  description TEXT,
  manager_id UUID REFERENCES public.users(id),
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_departments_name ON public.departments(name);
CREATE INDEX IF NOT EXISTS idx_departments_manager_id ON public.departments(manager_id);

-- 3. Devices Table
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.devices (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  device_id VARCHAR(100) UNIQUE NOT NULL,
  model_type VARCHAR(255) NOT NULL,
  description TEXT,
  manufacturer VARCHAR(255),
  serial_number VARCHAR(100),
  purchase_date DATE,
  purchase_price DECIMAL(10,2),
  total_quantity INTEGER NOT NULL DEFAULT 0 CHECK (total_quantity >= 0),
  available_quantity INTEGER NOT NULL DEFAULT 0 CHECK (available_quantity >= 0),
  min_stock_level INTEGER DEFAULT 0,
  status VARCHAR(50) DEFAULT 'active' CHECK (status IN ('active', 'inactive', 'maintenance', 'retired')),
  qr_code TEXT,
  created_by UUID REFERENCES public.users(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  CONSTRAINT check_available_quantity CHECK (available_quantity <= total_quantity)
);

CREATE INDEX IF NOT EXISTS idx_devices_device_id ON public.devices(device_id);
CREATE INDEX IF NOT EXISTS idx_devices_model_type ON public.devices(model_type);
CREATE INDEX IF NOT EXISTS idx_devices_status ON public.devices(status);
CREATE INDEX IF NOT EXISTS idx_devices_created_by ON public.devices(created_by);

-- 4. Device Allocations Table
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.device_allocations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  device_id UUID NOT NULL REFERENCES public.devices(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  department VARCHAR(255),
  allocated_at TIMESTAMPTZ DEFAULT NOW(),
  returned_at TIMESTAMPTZ,
  status VARCHAR(50) DEFAULT 'active' CHECK (status IN ('active', 'returned', 'damaged', 'lost')),
  notes TEXT,
  allocated_by UUID REFERENCES public.users(id),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_allocations_device_id ON public.device_allocations(device_id);
CREATE INDEX IF NOT EXISTS idx_allocations_user_id ON public.device_allocations(user_id);
CREATE INDEX IF NOT EXISTS idx_allocations_status ON public.device_allocations(status);
CREATE INDEX IF NOT EXISTS idx_allocations_department ON public.device_allocations(department);

-- 5. Transactions Table
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  transaction_number VARCHAR(50) UNIQUE NOT NULL,
  transaction_type VARCHAR(50) NOT NULL CHECK (transaction_type IN ('transfer', 'allocation', 'return', 'adjustment')),
  device_id UUID NOT NULL REFERENCES public.devices(id) ON DELETE CASCADE,
  from_user_id UUID REFERENCES public.users(id),
  to_user_id UUID NOT NULL REFERENCES public.users(id),
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  department VARCHAR(255),
  status VARCHAR(50) DEFAULT 'pending' CHECK (status IN ('pending', 'user_signed', 'photo_attached', 'completed', 'rejected', 'cancelled')),
  form_data JSONB,
  rejection_reason TEXT,
  initiated_by UUID REFERENCES public.users(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  user_signed_at TIMESTAMPTZ,
  photo_attached_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_transactions_transaction_number ON public.transactions(transaction_number);
CREATE INDEX IF NOT EXISTS idx_transactions_device_id ON public.transactions(device_id);
CREATE INDEX IF NOT EXISTS idx_transactions_from_user_id ON public.transactions(from_user_id);
CREATE INDEX IF NOT EXISTS idx_transactions_to_user_id ON public.transactions(to_user_id);
CREATE INDEX IF NOT EXISTS idx_transactions_status ON public.transactions(status);
CREATE INDEX IF NOT EXISTS idx_transactions_type ON public.transactions(transaction_type);
CREATE INDEX IF NOT EXISTS idx_transactions_created_at ON public.transactions(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_status_created ON public.transactions(status, created_at DESC);

-- 6. Signatures Table
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.signatures (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  transaction_id UUID NOT NULL REFERENCES public.transactions(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.users(id),
  signature_url TEXT NOT NULL,
  signature_type VARCHAR(50) DEFAULT 'recipient' CHECK (signature_type IN ('recipient', 'storekeeper', 'admin')),
  ip_address INET,
  user_agent TEXT,
  signed_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_signatures_transaction_id ON public.signatures(transaction_id);
CREATE INDEX IF NOT EXISTS idx_signatures_user_id ON public.signatures(user_id);

-- 7. Attachments Table
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.attachments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  entity_type VARCHAR(50) NOT NULL CHECK (entity_type IN ('transaction', 'device', 'user')),
  entity_id UUID NOT NULL,
  file_name VARCHAR(255) NOT NULL,
  file_url TEXT NOT NULL,
  file_type VARCHAR(100),
  file_size BIGINT,
  thumbnail_url TEXT,
  attachment_category VARCHAR(50) CHECK (attachment_category IN ('device_photo', 'signature', 'document', 'receipt', 'other')),
  uploaded_by UUID REFERENCES public.users(id),
  uploaded_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_attachments_entity ON public.attachments(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_attachments_uploaded_by ON public.attachments(uploaded_by);
CREATE INDEX IF NOT EXISTS idx_attachments_category ON public.attachments(attachment_category);

-- 8. Notifications Table
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  title VARCHAR(255) NOT NULL,
  message TEXT NOT NULL,
  type VARCHAR(50) CHECK (type IN ('transaction_pending', 'transaction_completed', 'low_stock', 'device_assigned', 'system')),
  entity_type VARCHAR(50),
  entity_id UUID,
  is_read BOOLEAN DEFAULT false,
  read_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON public.notifications(is_read);
CREATE INDEX IF NOT EXISTS idx_notifications_created_at ON public.notifications(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_type ON public.notifications(type);
CREATE INDEX IF NOT EXISTS idx_notifications_user_unread ON public.notifications(user_id, is_read, created_at DESC);

-- 9. Audit Log Table
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.audit_log (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.users(id),
  action VARCHAR(100) NOT NULL,
  entity_type VARCHAR(50) NOT NULL,
  entity_id UUID,
  old_values JSONB,
  new_values JSONB,
  ip_address INET,
  user_agent TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_audit_log_user_id ON public.audit_log(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_log_entity ON public.audit_log(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_log_created_at ON public.audit_log(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_log_action ON public.audit_log(action);

-- ============================================================================
-- TRIGGERS
-- ============================================================================

-- Updated_at triggers
DROP TRIGGER IF EXISTS update_users_updated_at ON public.users;
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON public.users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_devices_updated_at ON public.devices;
CREATE TRIGGER update_devices_updated_at
    BEFORE UPDATE ON public.devices
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_transactions_updated_at ON public.transactions;
CREATE TRIGGER update_transactions_updated_at
    BEFORE UPDATE ON public.transactions
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_departments_updated_at ON public.departments;
CREATE TRIGGER update_departments_updated_at
    BEFORE UPDATE ON public.departments
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Audit triggers
DROP TRIGGER IF EXISTS audit_devices ON public.devices;
CREATE TRIGGER audit_devices
  AFTER INSERT OR UPDATE OR DELETE ON public.devices
  FOR EACH ROW EXECUTE FUNCTION create_audit_entry();

DROP TRIGGER IF EXISTS audit_transactions ON public.transactions;
CREATE TRIGGER audit_transactions
  AFTER INSERT OR UPDATE OR DELETE ON public.transactions
  FOR EACH ROW EXECUTE FUNCTION create_audit_entry();

DROP TRIGGER IF EXISTS audit_users ON public.users;
CREATE TRIGGER audit_users
  AFTER INSERT OR UPDATE OR DELETE ON public.users
  FOR EACH ROW EXECUTE FUNCTION create_audit_entry();

-- ============================================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.device_allocations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.signatures ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attachments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.departments ENABLE ROW LEVEL SECURITY;

-- Users Policies
DROP POLICY IF EXISTS "Users can view all users" ON public.users;
CREATE POLICY "Users can view all users"
  ON public.users FOR SELECT
  USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Only admins can insert users" ON public.users;
CREATE POLICY "Only admins can insert users"
  ON public.users FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

DROP POLICY IF EXISTS "Only admins can update users" ON public.users;
CREATE POLICY "Only admins can update users"
  ON public.users FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

DROP POLICY IF EXISTS "Only admins can delete users" ON public.users;
CREATE POLICY "Only admins can delete users"
  ON public.users FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- Devices Policies
DROP POLICY IF EXISTS "Anyone authenticated can view devices" ON public.devices;
CREATE POLICY "Anyone authenticated can view devices"
  ON public.devices FOR SELECT
  USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Admin and storekeeper can insert devices" ON public.devices;
CREATE POLICY "Admin and storekeeper can insert devices"
  ON public.devices FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

DROP POLICY IF EXISTS "Admin and storekeeper can update devices" ON public.devices;
CREATE POLICY "Admin and storekeeper can update devices"
  ON public.devices FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

DROP POLICY IF EXISTS "Only admin can delete devices" ON public.devices;
CREATE POLICY "Only admin can delete devices"
  ON public.devices FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- Device Allocations Policies
DROP POLICY IF EXISTS "Users can view relevant allocations" ON public.device_allocations;
CREATE POLICY "Users can view relevant allocations"
  ON public.device_allocations FOR SELECT
  USING (
    auth.uid() = user_id OR
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

DROP POLICY IF EXISTS "Admin and storekeeper can manage allocations" ON public.device_allocations;
CREATE POLICY "Admin and storekeeper can manage allocations"
  ON public.device_allocations FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

-- Transactions Policies
DROP POLICY IF EXISTS "Users can view relevant transactions" ON public.transactions;
CREATE POLICY "Users can view relevant transactions"
  ON public.transactions FOR SELECT
  USING (
    auth.uid() IN (from_user_id, to_user_id, initiated_by) OR
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

DROP POLICY IF EXISTS "Admin and storekeeper can create transactions" ON public.transactions;
CREATE POLICY "Admin and storekeeper can create transactions"
  ON public.transactions FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

DROP POLICY IF EXISTS "Users can update relevant transactions" ON public.transactions;
CREATE POLICY "Users can update relevant transactions"
  ON public.transactions FOR UPDATE
  USING (
    (auth.uid() = to_user_id AND status = 'pending') OR
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

-- Signatures Policies
DROP POLICY IF EXISTS "Users can view relevant signatures" ON public.signatures;
CREATE POLICY "Users can view relevant signatures"
  ON public.signatures FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.transactions t
      WHERE t.id = transaction_id
      AND (t.from_user_id = auth.uid() OR t.to_user_id = auth.uid() OR t.initiated_by = auth.uid())
    ) OR
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

DROP POLICY IF EXISTS "Users can create own signatures" ON public.signatures;
CREATE POLICY "Users can create own signatures"
  ON public.signatures FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Attachments Policies
DROP POLICY IF EXISTS "Users can view authorized attachments" ON public.attachments;
CREATE POLICY "Users can view authorized attachments"
  ON public.attachments FOR SELECT
  USING (
    CASE entity_type
      WHEN 'transaction' THEN
        EXISTS (
          SELECT 1 FROM public.transactions t
          WHERE t.id = entity_id
          AND (t.from_user_id = auth.uid() OR t.to_user_id = auth.uid() OR t.initiated_by = auth.uid())
        )
      WHEN 'device' THEN auth.uid() IS NOT NULL
      WHEN 'user' THEN auth.uid() = entity_id
      ELSE false
    END OR
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

DROP POLICY IF EXISTS "Users can upload attachments" ON public.attachments;
CREATE POLICY "Users can upload attachments"
  ON public.attachments FOR INSERT
  WITH CHECK (auth.uid() = uploaded_by);

-- Notifications Policies
DROP POLICY IF EXISTS "Users can view own notifications" ON public.notifications;
CREATE POLICY "Users can view own notifications"
  ON public.notifications FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;
CREATE POLICY "Users can update own notifications"
  ON public.notifications FOR UPDATE
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "System can create notifications" ON public.notifications;
CREATE POLICY "System can create notifications"
  ON public.notifications FOR INSERT
  WITH CHECK (true);

-- Audit Log Policies
DROP POLICY IF EXISTS "Only admins can view audit logs" ON public.audit_log;
CREATE POLICY "Only admins can view audit logs"
  ON public.audit_log FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

DROP POLICY IF EXISTS "System can create audit logs" ON public.audit_log;
CREATE POLICY "System can create audit logs"
  ON public.audit_log FOR INSERT
  WITH CHECK (true);

-- Departments Policies
DROP POLICY IF EXISTS "Anyone authenticated can view departments" ON public.departments;
CREATE POLICY "Anyone authenticated can view departments"
  ON public.departments FOR SELECT
  USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Only admins can manage departments" ON public.departments;
CREATE POLICY "Only admins can manage departments"
  ON public.departments FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- ============================================================================
-- INITIAL DATA
-- ============================================================================

-- Insert default departments
INSERT INTO public.departments (name, description, is_active)
VALUES
  ('IT', 'מחלקת IT', true),
  ('Security', 'מחלקת אבטחה', true),
  ('Operations', 'מחלקת תפעול', true),
  ('Maintenance', 'מחלקת תחזוקה', true)
ON CONFLICT (name) DO NOTHING;

-- ============================================================================
-- SETUP COMPLETE!
-- ============================================================================

-- Verification Query - Run this to check everything is created
SELECT
  'Tables Created' as status,
  COUNT(*) as count
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
  AND table_name IN (
    'users', 'devices', 'device_allocations', 'transactions',
    'signatures', 'attachments', 'notifications', 'audit_log', 'departments'
  );

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Database setup complete!';
  RAISE NOTICE 'Next steps:';
  RAISE NOTICE '1. Create storage buckets: device-photos, signatures, documents';
  RAISE NOTICE '2. Run storage_setup.sql for storage policies';
  RAISE NOTICE '3. Create your first admin user in Authentication';
  RAISE NOTICE '4. Insert user record in public.users table';
END $$;
