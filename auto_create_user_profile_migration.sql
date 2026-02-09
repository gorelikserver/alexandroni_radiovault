-- ============================================================================
-- Auto-Create User Profile Migration
-- ============================================================================
-- This migration creates a trigger to automatically create a user profile
-- in public.users whenever a new user is created in auth.users
-- 
-- Run this in Supabase SQL Editor to enable automatic user profile creation
-- ============================================================================

-- Function to handle new user creation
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

  -- Insert new user profile with default values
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
  );
  
  RETURN NEW;
EXCEPTION
  WHEN unique_violation THEN
    -- User profile already exists, ignore
    RETURN NEW;
  WHEN OTHERS THEN
    -- Log error but don't prevent auth user creation
    RAISE WARNING 'Failed to create user profile for %: %', NEW.id, SQLERRM;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop existing trigger if it exists
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

-- Create trigger on auth.users table
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- Grant necessary permissions
GRANT USAGE ON SCHEMA public TO postgres, anon, authenticated, service_role;
GRANT ALL ON public.users TO postgres, service_role;

-- ============================================================================
-- Backfill existing auth users without profiles
-- ============================================================================
-- This will create profiles for any existing auth users that don't have them

INSERT INTO public.users (id, email, full_name, role, department_id, phone, is_active)
SELECT 
  au.id,
  au.email,
  COALESCE(au.raw_user_meta_data->>'full_name', 'משתמש קיים'),
  COALESCE(au.raw_user_meta_data->>'role', 'user'),
  CASE 
    WHEN au.raw_user_meta_data->>'department_id' IS NOT NULL 
    THEN (au.raw_user_meta_data->>'department_id')::UUID
    ELSE (
      SELECT id FROM public.departments 
      WHERE name = au.raw_user_meta_data->>'department' 
      LIMIT 1
    )
  END,
  COALESCE(au.raw_user_meta_data->>'phone', ''),
  true
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- Verification
-- ============================================================================

DO $$
DECLARE
  auth_count INTEGER;
  profile_count INTEGER;
  missing_count INTEGER;
BEGIN
  SELECT COUNT(*) INTO auth_count FROM auth.users;
  SELECT COUNT(*) INTO profile_count FROM public.users;
  SELECT COUNT(*) INTO missing_count 
  FROM auth.users au
  LEFT JOIN public.users pu ON au.id = pu.id
  WHERE pu.id IS NULL;
  
  RAISE NOTICE '✅ Trigger created successfully!';
  RAISE NOTICE '📊 Stats:';
  RAISE NOTICE '  - Auth users: %', auth_count;
  RAISE NOTICE '  - User profiles: %', profile_count;
  RAISE NOTICE '  - Missing profiles: %', missing_count;
  
  IF missing_count = 0 THEN
    RAISE NOTICE '✅ All auth users have profiles!';
  ELSE
    RAISE WARNING '⚠️  % auth users still missing profiles', missing_count;
  END IF;
END $$;
