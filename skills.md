I'll create a comprehensive set of Claude Code skills and instruction files for your Flutter inventory management system. These files are designed to be placed in your skills directory for Claude Code to reference.

---

## **SKILL.md** (Main Skill File)

```markdown
# Flutter Radio Device Inventory Management System

## Overview
This skill guides Claude Code in building a cross-platform (mobile + desktop) Flutter inventory management application for radio devices with Hebrew RTL support, free hosting, role-based access control, and digital transaction workflows.

## Project Specifications

### Core Requirements
- **Platform**: Flutter 3.x (iOS, Android, Windows, macOS, Linux, Web)
- **Language**: Hebrew (RTL native)
- **Backend**: Supabase (free tier) - PostgreSQL, Auth, Storage, Real-time
- **State Management**: Riverpod
- **Architecture**: Clean Architecture with Repository Pattern

### Key Features
1. Multi-user system with role-based access (Admin, Storekeeper, User)
2. Device inventory with ID, model, description, quantity tracking
3. Transaction workflow with digital signatures and photo attachments
4. Department-based allocation system
5. Real-time notifications
6. Audit trail for all operations
7. QR/Barcode scanning for device identification
8. Offline-first with sync capability
9. Reports and analytics

### Technology Stack
```yaml
dependencies:
  flutter_riverpod: ^2.4.0
  supabase_flutter: ^2.0.0
  image_picker: ^1.0.4
  signature: ^5.4.0
  qr_flutter: ^4.1.0
  mobile_scanner: ^3.5.2
  pdf: ^3.10.7
  intl: ^0.18.1
  fl_chart: ^0.65.0
  shared_preferences: ^2.2.2
  connectivity_plus: ^5.0.2
  permission_handler: ^11.1.0
  file_picker: ^6.1.1
  uuid: ^4.2.2
  cached_network_image: ^3.3.0
```

## Implementation Guidelines

### When Writing Code
1. **Always use Hebrew strings** in UI with RTL layout
2. **Implement proper error handling** with Hebrew error messages
3. **Follow clean architecture** - separate data, domain, presentation layers
4. **Use Riverpod providers** for state management
5. **Implement Row Level Security** in Supabase for data protection
6. **Add offline support** using local caching
7. **Include comprehensive logging** for debugging
8. **Write null-safe code** with proper type checking

### Project Structure
```
lib/
├── core/
│   ├── constants/          # App constants, API keys
│   ├── theme/             # Hebrew RTL theme
│   ├── utils/             # Helper functions
│   ├── errors/            # Error handling
│   └── localization/      # Hebrew strings
├── data/
│   ├── models/            # Data models
│   ├── repositories/      # Repository implementations
│   ├── datasources/       # Remote (Supabase) & Local (SharedPreferences)
│   └── services/          # External services
├── domain/
│   ├── entities/          # Business entities
│   ├── repositories/      # Repository interfaces
│   └── usecases/          # Business logic
├── presentation/
│   ├── screens/           # UI screens
│   ├── widgets/           # Reusable widgets
│   ├── providers/         # Riverpod providers
│   └── routes/            # Navigation
└── main.dart
```

### Code Quality Standards
- Use meaningful Hebrew variable names for UI strings
- Add dartdoc comments for all public APIs
- Follow effective Dart style guide
- Implement proper dependency injection with Riverpod
- Write testable code with clear separation of concerns
- Handle all async operations with proper error catching
- Validate all user inputs before processing

### Security Best Practices
- Never hardcode API keys (use environment variables)
- Implement Row Level Security (RLS) in Supabase
- Validate user roles server-side
- Sanitize all file uploads
- Use secure storage for sensitive data
- Implement proper authentication flows
- Add rate limiting for API calls

### Performance Optimization
- Use pagination for large lists
- Implement image caching and compression
- Lazy load screens and heavy widgets
- Debounce search inputs
- Optimize database queries with proper indexing
- Use const constructors where possible
- Implement proper dispose methods

## Reference Files
Read these instruction files for specific implementations:
- `database_schema.md` - Complete database structure
- `supabase_setup.md` - Backend configuration
- `hebrew_rtl_guide.md` - RTL implementation
- `transaction_workflow.md` - Transaction process
- `authentication_flow.md` - Auth implementation
- `signature_photo_guide.md` - Digital signature & photo handling
- `notification_system.md` - Push notification setup
- `qr_barcode_integration.md` - Scanning functionality
- `offline_sync_strategy.md` - Offline mode implementation
- `reports_analytics.md` - Reporting features
- `deployment_guide.md` - Build and deployment

## Common Patterns

### Creating a Repository
```dart
// Repository Interface (domain layer)
abstract class DeviceRepository {
  Future<Either<Failure, List<Device>>> getDevices();
  Future<Either<Failure, Device>> createDevice(Device device);
  Future<Either<Failure, Unit>> updateDevice(Device device);
  Future<Either<Failure, Unit>> deleteDevice(String id);
}

// Repository Implementation (data layer)
class DeviceRepositoryImpl implements DeviceRepository {
  final DeviceRemoteDataSource remoteDataSource;
  final DeviceLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  @override
  Future<Either<Failure, List<Device>>> getDevices() async {
    if (await networkInfo.isConnected) {
      try {
        final devices = await remoteDataSource.getDevices();
        await localDataSource.cacheDevices(devices);
        return Right(devices);
      } catch (e) {
        return Left(ServerFailure());
      }
    } else {
      final cachedDevices = await localDataSource.getCachedDevices();
      return Right(cachedDevices);
    }
  }
}
```

### Creating a Riverpod Provider
```dart
final devicesProvider = StateNotifierProvider<DevicesNotifier, AsyncValue<List<Device>>>((ref) {
  return DevicesNotifier(ref.read(deviceRepositoryProvider));
});

class DevicesNotifier extends StateNotifier<AsyncValue<List<Device>>> {
  final DeviceRepository _repository;

  DevicesNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadDevices();
  }

  Future<void> loadDevices() async {
    state = const AsyncValue.loading();
    final result = await _repository.getDevices();
    result.fold(
      (failure) => state = AsyncValue.error(failure, StackTrace.current),
      (devices) => state = AsyncValue.data(devices),
    );
  }
}
```

### Hebrew RTL Widget Pattern
```dart
class HebrewScaffold extends StatelessWidget {
  final String title;
  final Widget body;

  const HebrewScaffold({
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
        ),
        body: body,
      ),
    );
  }
}
```

## Critical Reminders
- ALL UI text must be in Hebrew
- ALL layouts must support RTL
- ALL database operations must include error handling
- ALL file uploads must be validated and compressed
- ALL transactions must maintain ACID properties
- ALL role-based features must be validated server-side
- ALL screens must handle loading and error states
- ALL forms must validate inputs before submission

## When Starting a New Feature
1. Read relevant instruction file from references
2. Define the entity in domain layer
3. Create data models and repositories
4. Implement Supabase queries with RLS
5. Create Riverpod providers
6. Build UI with Hebrew RTL support
7. Add error handling and loading states
8. Test offline functionality
9. Add audit logging
10. Update documentation
```

---

## **database_schema.md**

```markdown
# Database Schema for Radio Device Inventory

## Supabase Setup

### Enable Required Extensions
```sql
-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Enable pg_stat_statements for query optimization
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
```

## Tables

### 1. Users Table
```sql
CREATE TABLE public.users (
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

-- Create index for faster queries
CREATE INDEX idx_users_role ON public.users(role);
CREATE INDEX idx_users_department ON public.users(department);
CREATE INDEX idx_users_is_active ON public.users(is_active);

-- Add trigger for updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON public.users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Row Level Security
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view all users"
  ON public.users FOR SELECT
  USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only admins can insert users"
  ON public.users FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

CREATE POLICY "Only admins can update users"
  ON public.users FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

CREATE POLICY "Only admins can delete users"
  ON public.users FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );
```

### 2. Devices Table
```sql
CREATE TABLE public.devices (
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
  qr_code TEXT, -- Base64 encoded QR code
  created_by UUID REFERENCES public.users(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  CONSTRAINT check_available_quantity CHECK (available_quantity <= total_quantity)
);

CREATE INDEX idx_devices_device_id ON public.devices(device_id);
CREATE INDEX idx_devices_model_type ON public.devices(model_type);
CREATE INDEX idx_devices_status ON public.devices(status);
CREATE INDEX idx_devices_created_by ON public.devices(created_by);

CREATE TRIGGER update_devices_updated_at
    BEFORE UPDATE ON public.devices
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE public.devices ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone authenticated can view devices"
  ON public.devices FOR SELECT
  USING (auth.uid() IS NOT NULL);

CREATE POLICY "Admin and storekeeper can insert devices"
  ON public.devices FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

CREATE POLICY "Admin and storekeeper can update devices"
  ON public.devices FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

CREATE POLICY "Only admin can delete devices"
  ON public.devices FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );
```

### 3. Device Allocations Table
```sql
CREATE TABLE public.device_allocations (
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

CREATE INDEX idx_allocations_device_id ON public.device_allocations(device_id);
CREATE INDEX idx_allocations_user_id ON public.device_allocations(user_id);
CREATE INDEX idx_allocations_status ON public.device_allocations(status);
CREATE INDEX idx_allocations_department ON public.device_allocations(department);

ALTER TABLE public.device_allocations ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own allocations and admins/storekeepers can view all"
  ON public.device_allocations FOR SELECT
  USING (
    auth.uid() = user_id OR
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

CREATE POLICY "Only admin and storekeeper can manage allocations"
  ON public.device_allocations FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );
```

### 4. Transactions Table
```sql
CREATE TABLE public.transactions (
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

CREATE INDEX idx_transactions_transaction_number ON public.transactions(transaction_number);
CREATE INDEX idx_transactions_device_id ON public.transactions(device_id);
CREATE INDEX idx_transactions_from_user_id ON public.transactions(from_user_id);
CREATE INDEX idx_transactions_to_user_id ON public.transactions(to_user_id);
CREATE INDEX idx_transactions_status ON public.transactions(status);
CREATE INDEX idx_transactions_type ON public.transactions(transaction_type);
CREATE INDEX idx_transactions_created_at ON public.transactions(created_at DESC);

CREATE TRIGGER update_transactions_updated_at
    BEFORE UPDATE ON public.transactions
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view transactions they're involved in"
  ON public.transactions FOR SELECT
  USING (
    auth.uid() IN (from_user_id, to_user_id, initiated_by) OR
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

CREATE POLICY "Only admin and storekeeper can create transactions"
  ON public.transactions FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );

CREATE POLICY "Users can update their own pending transactions, storekeepers can update all"
  ON public.transactions FOR UPDATE
  USING (
    (auth.uid() = to_user_id AND status = 'pending') OR
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  );
```

### 5. Signatures Table
```sql
CREATE TABLE public.signatures (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  transaction_id UUID NOT NULL REFERENCES public.transactions(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.users(id),
  signature_url TEXT NOT NULL,
  signature_type VARCHAR(50) DEFAULT 'recipient' CHECK (signature_type IN ('recipient', 'storekeeper', 'admin')),
  ip_address INET,
  user_agent TEXT,
  signed_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_signatures_transaction_id ON public.signatures(transaction_id);
CREATE INDEX idx_signatures_user_id ON public.signatures(user_id);

ALTER TABLE public.signatures ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view signatures for their transactions"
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

CREATE POLICY "Users can create their own signatures"
  ON public.signatures FOR INSERT
  WITH CHECK (auth.uid() = user_id);
```

### 6. Attachments Table
```sql
CREATE TABLE public.attachments (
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

CREATE INDEX idx_attachments_entity ON public.attachments(entity_type, entity_id);
CREATE INDEX idx_attachments_uploaded_by ON public.attachments(uploaded_by);
CREATE INDEX idx_attachments_category ON public.attachments(attachment_category);

ALTER TABLE public.attachments ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view attachments they're authorized to see"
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

CREATE POLICY "Authenticated users can upload attachments"
  ON public.attachments FOR INSERT
  WITH CHECK (auth.uid() = uploaded_by);
```

### 7. Notifications Table
```sql
CREATE TABLE public.notifications (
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

CREATE INDEX idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX idx_notifications_is_read ON public.notifications(is_read);
CREATE INDEX idx_notifications_created_at ON public.notifications(created_at DESC);
CREATE INDEX idx_notifications_type ON public.notifications(type);

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own notifications"
  ON public.notifications FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can update their own notifications"
  ON public.notifications FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "System can create notifications"
  ON public.notifications FOR INSERT
  WITH CHECK (true); -- Will be created by backend functions
```

### 8. Audit Log Table
```sql
CREATE TABLE public.audit_log (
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

CREATE INDEX idx_audit_log_user_id ON public.audit_log(user_id);
CREATE INDEX idx_audit_log_entity ON public.audit_log(entity_type, entity_id);
CREATE INDEX idx_audit_log_created_at ON public.audit_log(created_at DESC);
CREATE INDEX idx_audit_log_action ON public.audit_log(action);

ALTER TABLE public.audit_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Only admins can view audit logs"
  ON public.audit_log FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

CREATE POLICY "System can create audit logs"
  ON public.audit_log FOR INSERT
  WITH CHECK (true);
```

### 9. Departments Table
```sql
CREATE TABLE public.departments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) UNIQUE NOT NULL,
  description TEXT,
  manager_id UUID REFERENCES public.users(id),
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_departments_name ON public.departments(name);
CREATE INDEX idx_departments_manager_id ON public.departments(manager_id);

CREATE TRIGGER update_departments_updated_at
    BEFORE UPDATE ON public.departments
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE public.departments ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone authenticated can view departments"
  ON public.departments FOR SELECT
  USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only admins can manage departments"
  ON public.departments FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );
```

## Database Functions

### Generate Transaction Number
```sql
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
```

### Update Device Quantity
```sql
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
```

### Check Low Stock
```sql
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
```

### Create Audit Log Entry
```sql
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
```

### Apply Audit Triggers
```sql
CREATE TRIGGER audit_devices
  AFTER INSERT OR UPDATE OR DELETE ON public.devices
  FOR EACH ROW EXECUTE FUNCTION create_audit_entry();

CREATE TRIGGER audit_transactions
  AFTER INSERT OR UPDATE OR DELETE ON public.transactions
  FOR EACH ROW EXECUTE FUNCTION create_audit_entry();

CREATE TRIGGER audit_users
  AFTER INSERT OR UPDATE OR DELETE ON public.users
  FOR EACH ROW EXECUTE FUNCTION create_audit_entry();
```

## Storage Buckets

Create storage buckets in Supabase:

```sql
-- Device photos bucket
INSERT INTO storage.buckets (id, name, public)
VALUES ('device-photos', 'device-photos', true);

-- Signatures bucket
INSERT INTO storage.buckets (id, name, public)
VALUES ('signatures', 'signatures', false);

-- Documents bucket
INSERT INTO storage.buckets (id, name, public)
VALUES ('documents', 'documents', false);
```

### Storage Policies

```sql
-- Device photos - anyone authenticated can view, admins/storekeepers can upload
CREATE POLICY "Authenticated users can view device photos"
ON storage.objects FOR SELECT
USING (bucket_id = 'device-photos' AND auth.uid() IS NOT NULL);

CREATE POLICY "Admins and storekeepers can upload device photos"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'device-photos' AND
  EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
  )
);

-- Signatures - users can view their own
CREATE POLICY "Users can view their transaction signatures"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'signatures' AND
  (
    auth.uid()::TEXT = (storage.foldername(name))[1] OR
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role IN ('admin', 'storekeeper')
    )
  )
);

CREATE POLICY "Users can upload signatures"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'signatures' AND
  auth.uid()::TEXT = (storage.foldername(name))[1]
);
```

## Initial Data

```sql
-- Insert default admin user (update with actual values)
INSERT INTO auth.users (id, email) VALUES 
  ('00000000-0000-0000-0000-000000000001', 'admin@example.com');

INSERT INTO public.users (id, email, full_name, role, is_active)
VALUES (
  '00000000-0000-0000-0000-000000000001',
  'admin@example.com',
  'מנהל ראשי',
  'admin',
  true
);

-- Insert default departments
INSERT INTO public.departments (name, description) VALUES
  ('IT', 'מחלקת IT'),
  ('Security', 'מחלקת אבטחה'),
  ('Operations', 'מחלקת תפעול'),
  ('Maintenance', 'מחלקת תחזוקה');
```

## Indexes for Performance

```sql
-- Composite indexes for common queries
CREATE INDEX idx_transactions_status_created ON public.transactions(status, created_at DESC);
CREATE INDEX idx_allocations_user_status ON public.device_allocations(user_id, status);
CREATE INDEX idx_devices_type_status ON public.devices(model_type, status);
CREATE INDEX idx_notifications_user_unread ON public.notifications(user_id, is_read, created_at DESC);
```

## Database Maintenance

```sql
-- Enable auto-vacuum
ALTER TABLE public.transactions SET (autovacuum_enabled = true);
ALTER TABLE public.audit_log SET (autovacuum_enabled = true);

-- Partition audit_log by month (for large datasets)
-- This should be done if expecting high volume
```
```

---

## **supabase_setup.md**

```markdown
# Supabase Setup Guide

## Step 1: Create Supabase Project

1. Go to https://supabase.com
2. Create account (free)
3. Create new project:
   - Project name: `radio-inventory`
   - Database Password: (save securely)
   - Region: Choose closest to users
   - Pricing: Free tier

## Step 2: Get API Keys

In Project Settings > API:
- Copy **Project URL**
- Copy **anon/public** key
- Copy **service_role** key (keep secure, never expose in client)

## Step 3: Configure Environment

Create `.env` file in project root:
```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
```

Add to `.gitignore`:
```
.env
*.env
```

## Step 4: Initialize Supabase in Flutter

Create `lib/core/constants/supabase_constants.dart`:
```dart
class SupabaseConstants {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );
}
```

Initialize in `main.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: SupabaseConstants.supabaseUrl,
    anonKey: SupabaseConstants.supabaseAnonKey,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
    realtimeClientOptions: const RealtimeClientOptions(
      logLevel: RealtimeLogLevel.info,
    ),
    storageOptions: const StorageClientOptions(
      retryAttempts: 3,
    ),
  );

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ניהול מלאי רדיו',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Heebo', // Hebrew font
      ),
      // Set Hebrew locale
      locale: const Locale('he', 'IL'),
      supportedLocales: const [Locale('he', 'IL')],
      // Force RTL
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      home: const AuthGate(),
    );
  }
}
```

## Step 5: Run Database Migration

In Supabase Dashboard > SQL Editor, run the complete schema from `database_schema.md`.

## Step 6: Configure Storage

1. Go to Storage in Supabase Dashboard
2. Create buckets:
    - `device-photos` (public)
    - `signatures` (private)
    - `documents` (private)

3. Set up storage policies (in SQL Editor):
```sql
-- Run storage policies from database_schema.md
```

## Step 7: Test Connection

Create test file `lib/core/services/supabase_service.dart`:
```dart
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseClient client = Supabase.instance.client;
  
  static Future<bool> testConnection() async {
    try {
      final response = await client
          .from('users')
          .select()
          .limit(1);
      return true;
    } catch (e) {
      print('Supabase connection error: $e');
      return false;
    }
  }
  
  static Stream<AuthState> get authStateChanges {
    return client.auth.onAuthStateChange;
  }
  
  static User? get currentUser => client.auth.currentUser;
}
```

## Step 8: Enable Real-time (Optional)

For live updates, enable real-time on tables:

In Supabase Dashboard > Database > Replication:
1. Select tables: `devices`, `transactions`, `notifications`
2. Enable real-time
3. Configure which events to broadcast (INSERT, UPDATE, DELETE)

Use in Flutter:
```dart
final channel = supabase
    .from('transactions')
    .stream(primaryKey: ['id'])
    .eq('to_user_id', userId)
    .listen((List<Map<String, dynamic>> data) {
      // Handle real-time updates
    });
```

## Step 9: Configure Authentication

In Supabase Dashboard > Authentication > Providers:
1. Enable Email provider
2. Disable email confirmation (or configure SMTP)
3. Set password requirements
4. Configure redirect URLs for different platforms

## Step 10: Set Up Email Templates (Optional)

If using email confirmation:
1. Go to Authentication > Email Templates
2. Customize templates in Hebrew
3. Set up SMTP settings or use Supabase's built-in email

## Security Checklist

- [x] Row Level Security enabled on all tables
- [x] Storage policies configured
- [x] API keys secured in environment variables
- [x] Service role key never exposed to client
- [x] Auth flows properly implemented
- [x] Rate limiting configured (if needed)
- [x] SSL/TLS enabled (automatic with Supabase)

## Build Configuration

### Android
Add to `android/app/build.gradle`:
```gradle
defaultConfig {
    resValue "string", "supabase_url", "\"${System.env.SUPABASE_URL}\""
    resValue "string", "supabase_anon_key", "\"${System.env.SUPABASE_ANON_KEY}\""
}
```

### iOS
Add to `ios/Runner/Info.plist`:
```xml
<key>SUPABASE_URL</key>
<string>$(SUPABASE_URL)</string>
<key>SUPABASE_ANON_KEY</key>
<string>$(SUPABASE_ANON_KEY)</string>
```

### Web
Add to `web/index.html`:
```html
<script>
  window.ENV = {
    SUPABASE_URL: '${SUPABASE_URL}',
    SUPABASE_ANON_KEY: '${SUPABASE_ANON_KEY}'
  };
</script>
```

## Troubleshooting

### Connection Issues
- Check if URL and keys are correct
- Verify network connectivity
- Check Supabase project status
- Review RLS policies (might be blocking queries)

### Authentication Issues
- Verify auth flow type (PKCE recommended for mobile)
- Check redirect URLs configuration
- Review auth policies

### Storage Issues
- Verify bucket exists
- Check storage policies
- Ensure file size within limits (free tier: max 50MB per file)
- Check file type restrictions

## Free Tier Limits

- Database size: 500 MB
- Bandwidth: 2 GB
- Storage: 1 GB
- Concurrent connections: 60
- Row level security: Unlimited

Monitor usage in Supabase Dashboard > Settings > Usage.

## Upgrade Path

When reaching limits:
- Pro plan: $25/month
- Provides more storage, bandwidth, and concurrent connections
- Custom domain support
- Priority support
```

---

## **hebrew_rtl_guide.md**

```markdown
# Hebrew RTL Implementation Guide

## Core Principles

1. **ALL text must be in Hebrew**
2. **ALL layouts must support RTL**
3. **Bidirectional text must be handled properly**
4. **Icons and images should be mirrored appropriately**

## App-Wide RTL Configuration

### main.dart Setup
```dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Hebrew locale
      locale: const Locale('he', 'IL'),
      supportedLocales: const [
        Locale('he', 'IL'),
      ],
      
      // Localization delegates
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      
      // Force RTL direction
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      
      // Hebrew-optimized theme
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Heebo', // Or 'Rubik', 'Assistant'
        textTheme: const TextTheme(
          // Define all text styles here
          displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
          bodyLarge: TextStyle(fontSize: 16),
          bodyMedium: TextStyle(fontSize: 14),
        ),
      ),
      
      home: const SplashScreen(),
    );
  }
}
```

## Hebrew Fonts

### pubspec.yaml
```yaml
flutter:
  fonts:
    - family: Heebo
      fonts:
        - asset: assets/fonts/Heebo-Regular.ttf
        - asset: assets/fonts/Heebo-Bold.ttf
          weight: 700
        - asset: assets/fonts/Heebo-Light.ttf
          weight: 300
```

Download fonts from Google Fonts:
- Heebo: https://fonts.google.com/specimen/Heebo
- Rubik: https://fonts.google.com/specimen/Rubik
- Assistant: https://fonts.google.com/specimen/Assistant

## Hebrew Strings Management

### lib/core/localization/app_strings.dart
```dart
class AppStrings {
  // App Info
  static const String appName = 'ניהול מלאי מכשירי רדיו';
  static const String appVersion = 'גרסה 1.0.0';
  
  // Common Actions
  static const String save = 'שמור';
  static const String cancel = 'ביטול';
  static const String delete = 'מחק';
  static const String edit = 'ערוך';
  static const String search = 'חיפוש';
  static const String filter = 'סינון';
  static const String confirm = 'אישור';
  static const String close = 'סגור';
  static const String add = 'הוסף';
  static const String remove = 'הסר';
  static const String update = 'עדכן';
  static const String submit = 'שלח';
  static const String back = 'חזור';
  static const String next = 'הבא';
  static const String previous = 'קודם';
  static const String done = 'סיום';
  static const String yes = 'כן';
  static const String no = 'לא';
  
  // Authentication
  static const String login = 'התחברות';
  static const String logout = 'התנתקות';
  static const String email = 'דואר אלקטרוני';
  static const String password = 'סיסמה';
  static const String forgotPassword = 'שכחתי סיסמה';
  static const String resetPassword = 'איפוס סיסמה';
  static const String loginButton = 'התחבר';
  static const String loginError = 'שגיאה בהתחברות';
  static const String invalidCredentials = 'דואר אלקטרוני או סיסמה שגויים';
  
  // Users
  static const String users = 'משתמשים';
  static const String addUser = 'הוסף משתמש';
  static const String editUser = 'ערוך משתמש';
  static const String deleteUser = 'מחק משתמש';
  static const String fullName = 'שם מלא';
  static const String phone = 'טלפון';
  static const String role = 'תפקיד';
  static const String department = 'מחלקה';
  static const String status = 'סטטוס';
  static const String active = 'פעיל';
  static const String inactive = 'לא פעיל';
  
  // Roles
  static const String admin = 'מנהל';
  static const String storekeeper = 'מחסנאי';
  static const String user = 'משתמש';
  
  // Devices
  static const String devices = 'מכשירים';
  static const String addDevice = 'הוסף מכשיר';
  static const String editDevice = 'ערוך מכשיר';
  static const String deleteDevice = 'מחק מכשיר';
  static const String deviceId = 'מזהה מכשיר';
  static const String modelType = 'סוג דגם';
  static const String description = 'תיאור';
  static const String manufacturer = 'יצרן';
  static const String serialNumber = 'מספר סידורי';
  static const String quantity = 'כמות';
  static const String totalQuantity = 'כמות כוללת';
  static const String availableQuantity = 'כמות זמינה';
  static const String allocatedQuantity = 'כמות מוקצית';
  static const String minStockLevel = 'רמת מלאי מינימלי';
  static const String purchaseDate = 'תאריך רכישה';
  static const String purchasePrice = 'מחיר רכישה';
  
  // Transactions
  static const String transactions = 'תנועות';
  static const String newTransaction = 'תנועה חדשה';
  static const String transactionNumber = 'מספר תנועה';
  static const String transactionType = 'סוג תנועה';
  static const String transfer = 'העברה';
  static const String allocation = 'הקצאה';
  static const String return_ = 'החזרה';
  static const String adjustment = 'התאמה';
  static const String from = 'מאת';
  static const String to = 'אל';
  static const String pending = 'ממתין';
  static const String userSigned = 'נחתם על ידי משתמש';
  static const String photoAttached = 'תמונה צורפה';
  static const String completed = 'הושלם';
  static const String rejected = 'נדחה';
  static const String cancelled = 'בוטל';
  
  // Forms
  static const String signHere = 'חתום כאן';
  static const String clearSignature = 'נקה חתימה';
  static const String attachPhoto = 'צרף תמונה';
  static const String takePhoto = 'צלם תמונה';
  static const String chooseFromGallery = 'בחר מהגלריה';
  static const String signatureRequired = 'חתימה נדרשת';
  static const String photoRequired = 'תמונה נדרשת';
  static const String formIncomplete = 'יש למלא את כל השדות';
  
  // Notifications
  static const String notifications = 'התראות';
  static const String markAsRead = 'סמן כנקרא';
  static const String markAllAsRead = 'סמן הכל כנקרא';
  static const String noNotifications = 'אין התראות חדשות';
  static const String newTransactionPending = 'תנועה חדשה ממתינה';
  static const String transactionCompleted = 'תנועה הושלמה';
  static const String lowStockAlert = 'התראת מלאי נמוך';
  static const String deviceAssigned = 'מכשיר הוקצה';
  
  // Errors
  static const String error = 'שגיאה';
  static const String errorOccurred = 'אירעה שגיאה';
  static const String connectionError = 'שגיאת חיבור';
  static const String noInternetConnection = 'אין חיבור לאינטרנט';
  static const String serverError = 'שגיאת שרת';
  static const String validationError = 'שגיאת ולידציה';
  static const String unauthorized = 'אין הרשאה';
  static const String notFound = 'לא נמצא';
  static const String insufficientQuantity = 'כמות לא מספיקה';
  
  // Success Messages
  static const String success = 'הצלחה';
  static const String savedSuccessfully = 'נשמר בהצלחה';
  static const String deletedSuccessfully = 'נמחק בהצלחה';
  static const String updatedSuccessfully = 'עודכן בהצלחה';
  static const String transactionCreated = 'תנועה נוצרה בהצלחה';
  static const String signatureSaved = 'חתימה נשמרה';
  static const String photoUploaded = 'תמונה הועלתה';
  
  // Validation
  static const String fieldRequired = 'שדה חובה';
  static const String invalidEmail = 'דואר אלקטרוני לא תקין';
  static const String invalidPhone = 'מספר טלפון לא תקין';
  static const String passwordTooShort = 'סיסמה קצרה מדי (מינימום 6 תווים)';
  static const String passwordsDoNotMatch = 'הסיסמאות אינן תואמות';
  static const String invalidNumber = 'מספר לא תקין';
  static const String mustBePositive = 'חייב להיות מספר חיובי';
  
  // Departments
  static const String departments = 'מחלקות';
  static const String it = 'IT';
  static const String security = 'אבטחה';
  static const String operations = 'תפעול';
  static const String maintenance = 'תחזוקה';
  
  // Reports
  static const String reports = 'דוחות';
  static const String generateReport = 'צור דוח';
  static const String exportToPdf = 'ייצא ל-PDF';
  static const String exportToCsv = 'ייצא ל-CSV';
  static const String dateRange = 'טווח תאריכים';
  static const String startDate = 'תאריך התחלה';
  static const String endDate = 'תאריך סיום';
  
  // Dashboard
  static const String dashboard = 'לוח בקרה';
  static const String overview = 'סקירה';
  static const String totalDevices = 'סה"כ מכשירים';
  static const String availableDevices = 'מכשירים זמינים';
  static const String allocatedDevices = 'מכשירים מוקצים';
  static const String pendingTransactions = 'תנועות ממתינות';
  static const String recentActivity = 'פעילות אחרונה';
  
  // Settings
  static const String settings = 'הגדרות';
  static const String profile = 'פרופיל';
  static const String changePassword = 'שינוי סיסמה';
  static const String language = 'שפה';
  static const String theme = 'ערכת נושא';
  static const String notifications_ = 'התראות';
  static const String about = 'אודות';
  
  // Scanner
  static const String scanQrCode = 'סרוק קוד QR';
  static const String scanBarcode = 'סרוק ברקוד';
  static const String scanning = 'סורק...';
  static const String scanSuccessful = 'סריקה הצליחה';
  static const String scanFailed = 'סריקה נכשלה';
  
  // Date/Time
  static const String today = 'היום';
  static const String yesterday = 'אתמול';
  static const String thisWeek = 'השבוע';
  static const String thisMonth = 'החודש';
  static const String custom = 'מותאם';
  
  // Dialog Messages
  static const String confirmDelete = 'האם אתה בטוח שברצונך למחוק?';
  static const String confirmLogout = 'האם אתה בטוח שברצונך להתנתק?';
  static const String cannotBeUndone = 'פעולה זו לא ניתנת לביטול';
  
  // Loading
  static const String loading = 'טוען...';
  static const String pleaseWait = 'אנא המתן...';
  static const String processing = 'מעבד...';
  
  // Empty States
  static const String noData = 'אין נתונים';
  static const String noDevices = 'אין מכשירים';
  static const String noTransactions = 'אין תנועות';
  static const String noUsers = 'אין משתמשים';
  static const String noResults = 'לא נמצאו תוצאות';
  
  // Helper method for plurals
  static String devicesCount(int count) {
    if (count == 1) return 'מכשיר אחד';
    if (count == 2) return 'שני מכשירים';
    return '$count מכשירים';
  }
  
  static String usersCount(int count) {
    if (count == 1) return 'משתמש אחד';
    if (count == 2) return 'שני משתמשים';
    return '$count משתמשים';
  }
}
```

## RTL Widget Patterns

### Scaffold with RTL AppBar
```dart
class HebrewScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Widget? drawer;

  const HebrewScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.floatingActionButton,
    this.drawer,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: actions,
        centerTitle: true, // Center title looks better in Hebrew
      ),
      body: body,
      floatingActionButton: floatingActionButton,
      drawer: drawer,
    );
  }
}
```

### RTL ListTile
```dart
class HebrewListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  const HebrewListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        title,
        textDirection: TextDirection.rtl,
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              textDirection: TextDirection.rtl,
            )
          : null,
      leading: trailing, // Swap for RTL
      trailing: leading, // Swap for RTL
      onTap: onTap,
    );
  }
}
```

### RTL TextField
```dart
class HebrewTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int? maxLines;

  const HebrewTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: maxLines,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintTextDirection: TextDirection.rtl,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }
}
```

### RTL Buttons
```dart
class HebrewElevatedButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;

  const HebrewElevatedButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.rtl,
        children: [
          if (icon != null) ...[
            Icon(icon),
            const SizedBox(width: 8),
          ],
          Text(text),
        ],
      ),
    );
  }
}
```

## RTL Layout Patterns

### Row with RTL
```dart
// Items will flow from right to left
Row(
  textDirection: TextDirection.rtl,
  children: [
    Text('ראשון'),
    SizedBox(width: 8),
    Text('שני'),
    SizedBox(width: 8),
    Text('שלישי'),
  ],
)
```

### Padding/Margin RTL-Aware
```dart
// Instead of:
EdgeInsets.only(left: 16, right: 8)

// Use:
EdgeInsetsDirectional.only(start: 16, end: 8)

// 'start' = right in RTL
// 'end' = left in RTL
```

### Alignment RTL-Aware
```dart
// Instead of:
Alignment.centerLeft

// Use:
AlignmentDirectional.centerStart

// centerStart = right in RTL
// centerEnd = left in RTL
```

## Icons and Images

### Mirror Icons for RTL
```dart
Transform(
  alignment: Alignment.center,
  transform: Matrix4.rotationY(math.pi), // Mirror horizontally
  child: Icon(Icons.arrow_back),
)

// Or use directional icons:
Icon(Icons.arrow_forward) // Automatically mirrors in RTL
Icon(Icons.arrow_back) // Automatically mirrors in RTL
```

### Icons that should NOT be mirrored
- Numbers
- Logos
- Person icons
- Settings icons
- Most symbols

### Icons that SHOULD be mirrored
- Arrows
- Chevrons
- Navigation icons
- Directional indicators

## Date and Number Formatting

```dart
import 'package:intl/intl.dart';

class HebrewFormatters {
  // Date formatting
  static String formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy', 'he_IL').format(date);
  }
  
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('dd/MM/yyyy HH:mm', 'he_IL').format(dateTime);
  }
  
  static String formatTime(DateTime time) {
    return DateFormat('HH:mm', 'he_IL').format(time);
  }
  
  // Number formatting (Hebrew uses same digits as English)
  static String formatNumber(num number) {
    return NumberFormat('#,###', 'he_IL').format(number);
  }
  
  static String formatCurrency(num amount) {
    return '₪${formatNumber(amount)}'; // ₪ is the shekel symbol
  }
  
  // Relative time in Hebrew
  static String relativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return 'כרגע';
        }
        return 'לפני ${difference.inMinutes} דקות';
      }
      return 'לפני ${difference.inHours} שעות';
    } else if (difference.inDays == 1) {
      return 'אתמול';
    } else if (difference.inDays < 7) {
      return 'לפני ${difference.inDays} ימים';
    } else {
      return formatDate(dateTime);
    }
  }
}
```

## Form Validation in Hebrew

```dart
class HebrewValidators {
  static String? required(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.fieldRequired;
    }
    return null;
  }
  
  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.fieldRequired;
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return AppStrings.invalidEmail;
    }
    return null;
  }
  
  static String? phone(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.fieldRequired;
    }
    // Israeli phone format: 05X-XXXXXXX or 0X-XXXXXXX
    final phoneRegex = RegExp(r'^0[2-9]\d{7,8}$');
    if (!phoneRegex.hasMatch(value.replaceAll(RegExp(r'[-\s]'), ''))) {
      return AppStrings.invalidPhone;
    }
    return null;
  }
  
  static String? Function(String?) minLength(int length) {
    return (String? value) {
      if (value == null || value.isEmpty) {
        return AppStrings.fieldRequired;
      }
      if (value.length < length) {
        return 'מינימום $length תווים';
      }
      return null;
    };
  }
  
  static String? positiveNumber(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.fieldRequired;
    }
    final number = int.tryParse(value);
    if (number == null) {
      return AppStrings.invalidNumber;
    }
    if (number <= 0) {
      return AppStrings.mustBePositive;
    }
    return null;
  }
}
```

## Responsive RTL Layouts

```dart
class ResponsiveHebrewLayout extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget desktop;

  const ResponsiveHebrewLayout({
    super.key,
    required this.mobile,
    this.tablet,
    required this.desktop,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 600) {
            return mobile;
          } else if (constraints.maxWidth < 1200) {
            return tablet ?? desktop;
          } else {
            return desktop;
          }
        },
      ),
    );
  }
}
```

## Testing RTL Layouts

```dart
void main() {
  testWidgets('Device list displays correctly in RTL', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('he', 'IL'),
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          );
        },
        home: const DeviceListScreen(),
      ),
    );

    // Verify RTL layout
    expect(find.text('מכשירים'), findsOneWidget);
    
    // Add more RTL-specific tests
  });
}
```

## Common RTL Pitfalls to Avoid

1. **Don't hardcode left/right**
   ```dart
   // ❌ Wrong
   padding: EdgeInsets.only(left: 16)
   
   // ✅ Correct
   padding: EdgeInsetsDirectional.only(start: 16)
   ```

2. **Don't assume text direction**
   ```dart
   // ❌ Wrong
   alignment: Alignment.centerLeft
   
   // ✅ Correct
   alignment: AlignmentDirectional.centerStart
   ```

3. **Handle mixed content**
   ```dart
   // For mixed Hebrew and English (like device IDs)
   Text(
     'מכשיר: $deviceId',
     textDirection: TextDirection.rtl,
   )
   ```

4. **Test on actual devices**
    - RTL rendering can differ between platforms
    - Always test on iOS and Android
    - Check text overflow in Hebrew (can be longer than English)

5. **Icon consistency**
    - Maintain a list of which icons to mirror
    - Be consistent across the app
```

---

Let me create the remaining critical files:

## **transaction_workflow.md**

```markdown
# Transaction Workflow Implementation

## Workflow States

```
[Initiated] → [Pending User Signature] → [User Signed] →
[Pending Photo] → [Photo Attached] → [Completed]
↓
[Rejected]
```

## State Machine

```dart
enum TransactionStatus {
  pending,        // Initial state - waiting for user to sign
  userSigned,     // User has signed, waiting for storekeeper photo
  photoAttached,  // Photo attached, ready to complete
  completed,      // Transaction completed successfully
  rejected,       // Transaction rejected by user or storekeeper
  cancelled;      // Transaction cancelled by admin
  
  String get hebrewName {
    switch (this) {
      case TransactionStatus.pending:
        return 'ממתין לחתימה';
      case TransactionStatus.userSigned:
        return 'נחתם, ממתין לתמונה';
      case TransactionStatus.photoAttached:
        return 'תמונה צורפה';
      case TransactionStatus.completed:
        return 'הושלם';
      case TransactionStatus.rejected:
        return 'נדחה';
      case TransactionStatus.cancelled:
        return 'בוטל';
    }
  }
}
```

## Service Implementation

```dart
import 'package:uuid/uuid.dart';

class TransactionService {
  final SupabaseClient _supabase;
  final NotificationService _notificationService;
  final AuditService _auditService;
  
  TransactionService(
    this._supabase,
    this._notificationService,
    this._auditService,
  );
  
  /// Step 1: Initiate transaction (Storekeeper)
  Future<Transaction> initiateTransfer({
    required String deviceId,
    required String toUserId,
    required int quantity,
    required String department,
    String? fromUserId,
    Map<String, dynamic>? additionalFormData,
  }) async {
    try {
      // Validate device availability
      final device = await _getDevice(deviceId);
      if (device.availableQuantity < quantity) {
        throw Exception(AppStrings.insufficientQuantity);
      }
      
      // Generate transaction number
      final transactionNumber = await _generateTransactionNumber();
      
      // Create transaction
      final response = await _supabase.from('transactions').insert({
        'transaction_number': transactionNumber,
        'transaction_type': 'transfer',
        'device_id': deviceId,
        'from_user_id': fromUserId,
        'to_user_id': toUserId,
        'quantity': quantity,
        'department': department,
        'status': 'pending',
        'initiated_by': _supabase.auth.currentUser!.id,
        'form_data': {
          'department': department,
          ...?additionalFormData,
        },
      }).select().single();
      
      final transaction = Transaction.fromJson(response);
      
      // Send notification to recipient
      await _notificationService.createNotification(
        userId: toUserId,
        title: AppStrings.newTransactionPending,
        message: 'העברת ${device.modelType} בכמות $quantity',
        type: 'transaction_pending',
        entityType: 'transaction',
        entityId: transaction.id,
      );
      
      // Log audit
      await _auditService.log(
        action: 'transaction_initiated',
        entityType: 'transaction',
        entityId: transaction.id,
        newValues: response,
      );
      
      return transaction;
    } catch (e) {
      throw Exception('שגיאה ביצירת תנועה: $e');
    }
  }
  
  /// Step 2: User signs the transaction
  Future<void> signTransaction({
    required String transactionId,
    required Uint8List signatureBytes,
  }) async {
    try {
      final transaction = await _getTransaction(transactionId);
      
      // Validate status
      if (transaction.status != TransactionStatus.pending) {
        throw Exception('לא ניתן לחתום על תנועה זו');
      }
      
      // Validate user
      final currentUserId = _supabase.auth.currentUser!.id;
      if (transaction.toUserId != currentUserId) {
        throw Exception(AppStrings.unauthorized);
      }
      
      // Upload signature
      final signaturePath = 'signatures/$currentUserId/$transactionId.png';
      await _supabase.storage.from('signatures').uploadBinary(
        signaturePath,
        signatureBytes,
        fileOptions: const FileOptions(
          cacheControl: '3600',
          upsert: false,
        ),
      );
      
      final signatureUrl = _supabase.storage
          .from('signatures')
          .getPublicUrl(signaturePath);
      
      // Save signature record
      await _supabase.from('signatures').insert({
        'transaction_id': transactionId,
        'user_id': currentUserId,
        'signature_url': signatureUrl,
        'signature_type': 'recipient',
      });
      
      // Update transaction status
      await _supabase.from('transactions').update({
        'status': 'user_signed',
        'user_signed_at': DateTime.now().toIso8601String(),
      }).eq('id', transactionId);
      
      // Notify storekeeper
      await _notificationService.createNotification(
        userId: transaction.initiatedBy!,
        title: 'חתימה נשמרה',
        message: 'המשתמש חתם על תנועה ${transaction.transactionNumber}',
        type: 'transaction_signed',
        entityType: 'transaction',
        entityId: transactionId,
      );
      
      // Log audit
      await _auditService.log(
        action: 'transaction_signed',
        entityType: 'transaction',
        entityId: transactionId,
      );
    } catch (e) {
      throw Exception('שגיאה בשמירת חתימה: $e');
    }
  }
  
  /// Step 3: Storekeeper attaches device photo
  Future<void> attachDevicePhoto({
    required String transactionId,
    required File photoFile,
  }) async {
    try {
      final transaction = await _getTransaction(transactionId);
      
      // Validate status
      if (transaction.status != TransactionStatus.userSigned) {
        throw Exception('לא ניתן לצרף תמונה בשלב זה');
      }
      
      // Validate user (must be storekeeper or admin)
      final currentUser = await _getCurrentUserProfile();
      if (currentUser.role != UserRole.admin &&
          currentUser.role != UserRole.storekeeper) {
        throw Exception(AppStrings.unauthorized);
      }
      
      // Compress and upload photo
      final compressedPhoto = await _compressImage(photoFile);
      final photoPath = 'device-photos/$transactionId-${DateTime.now().millisecondsSinceEpoch}.jpg';
      
      await _supabase.storage.from('device-photos').upload(
        photoPath,
        compressedPhoto,
        fileOptions: const FileOptions(
          cacheControl: '3600',
          upsert: false,
        ),
      );
      
      final photoUrl = _supabase.storage
          .from('device-photos')
          .getPublicUrl(photoPath);
      
      // Generate thumbnail
      final thumbnailPath = await _generateThumbnail(compressedPhoto, transactionId);
      final thumbnailUrl = _supabase.storage
          .from('device-photos')
          .getPublicUrl(thumbnailPath);
      
      // Save attachment record
      await _supabase.from('attachments').insert({
        'entity_type': 'transaction',
        'entity_id': transactionId,
        'file_name': photoFile.path.split('/').last,
        'file_url': photoUrl,
        'file_type': 'image/jpeg',
        'file_size': compressedPhoto.lengthInBytes,
        'thumbnail_url': thumbnailUrl,
        'attachment_category': 'device_photo',
        'uploaded_by': currentUser.id,
      });
      
      // Update transaction status
      await _supabase.from('transactions').update({
        'status': 'photo_attached',
        'photo_attached_at': DateTime.now().toIso8601String(),
      }).eq('id', transactionId);
      
      // Log audit
      await _auditService.log(
        action: 'photo_attached',
        entityType: 'transaction',
        entityId: transactionId,
      );
    } catch (e) {
      throw Exception('שגיאה בהעלאת תמונה: $e');
    }
  }
  
  /// Step 4: Complete transaction
  Future<void> completeTransaction(String transactionId) async {
    try {
      final transaction = await _getTransaction(transactionId);
      
      // Validate status
      if (transaction.status != TransactionStatus.photoAttached) {
        throw Exception('התנועה אינה מוכנה להשלמה');
      }
      
      // Validate user
      final currentUser = await _getCurrentUserProfile();
      if (currentUser.role != UserRole.admin &&
          currentUser.role != UserRole.storekeeper) {
        throw Exception(AppStrings.unauthorized);
      }
      
      // Start transaction (database)
      await _supabase.rpc('complete_device_transfer', params: {
        'transaction_id': transactionId,
        'device_id': transaction.deviceId,
        'quantity': transaction.quantity,
        'to_user_id': transaction.toUserId,
        'department': transaction.department,
      });
      
      // Update transaction status
      await _supabase.from('transactions').update({
        'status': 'completed',
        'completed_at': DateTime.now().toIso8601String(),
      }).eq('id', transactionId);
      
      // Notify recipient
      await _notificationService.createNotification(
        userId: transaction.toUserId,
        title: AppStrings.transactionCompleted,
        message: 'תנועה ${transaction.transactionNumber} הושלמה בהצלחה',
        type: 'transaction_completed',
        entityType: 'transaction',
        entityId: transactionId,
      );
      
      // Log audit
      await _auditService.log(
        action: 'transaction_completed',
        entityType: 'transaction',
        entityId: transactionId,
      );
    } catch (e) {
      throw Exception('שגיאה בהשלמת תנועה: $e');
    }
  }
  
  /// Reject transaction
  Future<void> rejectTransaction({
    required String transactionId,
    required String reason,
  }) async {
    try {
      final transaction = await _getTransaction(transactionId);
      
      // Can only reject pending or user_signed transactions
      if (transaction.status != TransactionStatus.pending &&
          transaction.status != TransactionStatus.userSigned) {
        throw Exception('לא ניתן לדחות תנועה זו');
      }
      
      // Update transaction
      await _supabase.from('transactions').update({
        'status': 'rejected',
        'rejection_reason': reason,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', transactionId);
      
      // Notify relevant parties
      final notifyUsers = <String>{
        transaction.toUserId,
        if (transaction.initiatedBy != null) transaction.initiatedBy!,
      };
      
      for (final userId in notifyUsers) {
        await _notificationService.createNotification(
          userId: userId,
          title: 'תנועה נדחתה',
          message: 'תנועה ${transaction.transactionNumber} נדחתה: $reason',
          type: 'transaction_rejected',
          entityType: 'transaction',
          entityId: transactionId,
        );
      }
      
      // Log audit
      await _auditService.log(
        action: 'transaction_rejected',
        entityType: 'transaction',
        entityId: transactionId,
        newValues: {'rejection_reason': reason},
      );
    } catch (e) {
      throw Exception('שגיאה בדחיית תנועה: $e');
    }
  }
  
  // Helper methods
  Future<Device> _getDevice(String deviceId) async {
    final response = await _supabase
        .from('devices')
        .select()
        .eq('id', deviceId)
        .single();
    return Device.fromJson(response);
  }
  
  Future<Transaction> _getTransaction(String transactionId) async {
    final response = await _supabase
        .from('transactions')
        .select()
        .eq('id', transactionId)
        .single();
    return Transaction.fromJson(response);
  }
  
  Future<AppUser> _getCurrentUserProfile() async {
    final userId = _supabase.auth.currentUser!.id;
    final response = await _supabase
        .from('users')
        .select()
        .eq('id', userId)
        .single();
    return AppUser.fromJson(response);
  }
  
  Future<String> _generateTransactionNumber() async {
    final response = await _supabase.rpc('generate_transaction_number');
    return response as String;
  }
  
  Future<Uint8List> _compressImage(File file) async {
    // Implementation using image compression
    final bytes = await file.readAsBytes();
    final image = img.decodeImage(bytes);
    if (image == null) throw Exception('Invalid image');
    
    // Resize if too large
    img.Image resized = image;
    if (image.width > 1920 || image.height > 1920) {
      resized = img.copyResize(
        image,
        width: image.width > image.height ? 1920 : null,
        height: image.height > image.width ? 1920 : null,
      );
    }
    
    // Compress
    return Uint8List.fromList(
      img.encodeJpg(resized, quality: 85),
    );
  }
  
  Future<String> _generateThumbnail(Uint8List imageBytes, String transactionId) async {
    final image = img.decodeImage(imageBytes);
    if (image == null) throw Exception('Invalid image');
    
    final thumbnail = img.copyResize(image, width: 200);
    final thumbnailBytes = img.encodeJpg(thumbnail, quality: 80);
    
    final thumbnailPath = 'device-photos/thumbnails/$transactionId-thumb.jpg';
    await _supabase.storage.from('device-photos').uploadBinary(
      thumbnailPath,
      Uint8List.fromList(thumbnailBytes),
    );
    
    return thumbnailPath;
  }
}
```

## Database Function for Completing Transfer

```sql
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
```

## Riverpod Provider

```dart
final transactionServiceProvider = Provider<TransactionService>((ref) {
  return TransactionService(
    SupabaseService.client,
    ref.read(notificationServiceProvider),
    ref.read(auditServiceProvider),
  );
});

final pendingTransactionsProvider = StreamProvider.autoDispose<List<Transaction>>((ref) {
  final userId = SupabaseService.currentUser!.id;
  
  return SupabaseService.client
      .from('transactions')
      .stream(primaryKey: ['id'])
      .eq('to_user_id', userId)
      .eq('status', 'pending')
      .map((data) => data.map((json) => Transaction.fromJson(json)).toList());
});
```

## UI Screens

### Transaction Form Screen
```dart
class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({super.key});

  @override
  ConsumerState<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedDeviceId;
  String? _selectedUserId;
  String? _selectedDepartment;
  int _quantity = 1;
  
  @override
  Widget build(BuildContext context) {
    return HebrewScaffold(
      title: AppStrings.newTransaction,
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Device selector with QR scan
            DeviceSelectorField(
              onDeviceSelected: (deviceId) {
                setState(() => _selectedDeviceId = deviceId);
              },
            ),
            const SizedBox(height: 16),
            
            // User selector
            UserSelectorField(
              onUserSelected: (userId) {
                setState(() => _selectedUserId = userId);
              },
            ),
            const SizedBox(height: 16),
            
            // Department dropdown
            DepartmentDropdownField(
              onDepartmentSelected: (department) {
                setState(() => _selectedDepartment = department);
              },
            ),
            const SizedBox(height: 16),
            
            // Quantity input
            HebrewTextField(
              label: AppStrings.quantity,
              keyboardType: TextInputType.number,
              validator: HebrewValidators.positiveNumber,
              onChanged: (value) {
                setState(() => _quantity = int.tryParse(value) ?? 1);
              },
            ),
            const SizedBox(height: 24),
            
            // Submit button
            HebrewElevatedButton(
              text: AppStrings.submit,
              icon: Icons.send,
              onPressed: _submitTransaction,
            ),
          ],
        ),
      ),
    );
  }
  
  Future<void> _submitTransaction() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDeviceId == null || _selectedUserId == null || _selectedDepartment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.formIncomplete)),
      );
      return;
    }
    
    try {
      await ref.read(transactionServiceProvider).initiateTransfer(
        deviceId: _selectedDeviceId!,
        toUserId: _selectedUserId!,
        quantity: _quantity,
        department: _selectedDepartment!,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.transactionCreated)),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('שגיאה: $e')),
        );
      }
    }
  }
}
```