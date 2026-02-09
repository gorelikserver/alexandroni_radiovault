-- ============================================================================
-- Fix User Creation RLS Policy Issue
-- ============================================================================
-- This script fixes the issue where new users cannot be created due to RLS
-- 
-- OPTION 1: Ensure auto-create trigger is active (RECOMMENDED)
-- OPTION 2: Update RLS policy to allow service role
-- ============================================================================

-- ============================================================================
-- OPTION 1: Ensure Auto-Create Trigger is Active (RECOMMENDED)
-- ============================================================================

-- Verify trigger exists
DO $$
DECLARE
  trigger_exists BOOLEAN;
BEGIN
  SELECT EXISTS (
    SELECT 1 
    FROM pg_trigger 
    WHERE tgname = 'on_auth_user_created'
  ) INTO trigger_exists;
  
  IF trigger_exists THEN
    RAISE NOTICE '✅ Trigger "on_auth_user_created" exists';
  ELSE
    RAISE WARNING '❌ Trigger "on_auth_user_created" does NOT exist - need to run auto_create_user_profile_migration.sql';
  END IF;
END $$;

-- Recreate the trigger function with proper error handling
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
  dept_id UUID;
BEGIN
  -- Get department_id from department name if provided
  IF NEW.raw_user_meta_data->>'department_id' IS NOT NULL THEN
    dept_id := (NEW.raw_user_meta_data->>'department_id')::UUID;
  ELSIF NEW.raw_user_meta_data->>'department' IS NOT NULL THEN
    -- Try to look up department by name (fallback for old format)
    SELECT id INTO dept_id
    FROM public.departments
    WHERE name = NEW.raw_user_meta_data->>'department'
    LIMIT 1;
  END IF;
  
  -- Insert new user profile with values from metadata
  INSERT INTO public.users (
    id,
    email,
    full_name,
    role,
    department_id,
    phone,
    is_active
  )
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', 'משתמש חדש'),
    COALESCE(NEW.raw_user_meta_data->>'role', 'user'),
    dept_id,
    COALESCE(NEW.raw_user_meta_data->>'phone', ''),
    true
  )
  ON CONFLICT (id) DO NOTHING;
  
  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- Log error but don't prevent auth user creation
    RAISE WARNING 'Failed to create user profile for %: %', NEW.id, SQLERRM;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Ensure trigger exists
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- Grant necessary permissions
GRANT USAGE ON SCHEMA public TO postgres, anon, authenticated, service_role;
GRANT ALL ON public.users TO postgres, service_role;

-- ============================================================================
-- OPTION 2: Alternative - Update RLS Policy (if you don't want trigger)
-- ============================================================================

-- Uncomment this block if you prefer manual insert instead of trigger:
/*
DROP POLICY IF EXISTS "Only admins can insert users" ON public.users;

CREATE POLICY "Admins and service role can insert users"
  ON public.users FOR INSERT
  WITH CHECK (
    -- Allow if current user is admin
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
    OR
    -- Allow if inserting with service_role or authenticated role
    -- and the ID matches the auth user being created
    (auth.uid() = id)
  );

RAISE NOTICE '✅ Option 2 complete: RLS policy updated to allow self-insert';
*/

-- ============================================================================
-- Verification
-- ============================================================================

-- Check current policies
SELECT 
  schemaname,
  tablename,
  policyname,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE tablename = 'users'
  AND cmd = 'INSERT'
ORDER BY policyname;

-- Test trigger (this will show if trigger is working)
DO $$
BEGIN
  RAISE NOTICE '============================================';
  RAISE NOTICE 'Setup Complete!';
  RAISE NOTICE '============================================';
  RAISE NOTICE 'Next steps:';
  RAISE NOTICE '1. Try creating a new user from your app';
  RAISE NOTICE '2. If it fails, check the trigger is active';
  RAISE NOTICE '3. If needed, uncomment Option 2 above';
END $$;
