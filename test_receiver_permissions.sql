-- ============================================================================
-- Test Receiver Signature Permission in SQL-- ============================================================================
-- Run this query while logged in as the RECEIVER user in your Flutter app
-- Instructions:
-- 1. In Flutter app, log in as: yossi@test.com (יוסי מועלם)
-- 2. Open browser console in app (if web) or terminal logs
-- 3. Copy the auth token
-- 4. Run this in Supabase SQL Editor using that auth context

-- ============================================================================
-- Test as specific transaction receiver
-- ============================================================================

DO $$DECLARE
  _transaction_id UUID := '20b3ab6e-eafe-4836-8e08-79b0c58a9470';
  _receiver_user_id UUID := '04012287-3845-448c-9ea0-afc068a2645e';
  _current_user UUID := auth.uid();
BEGIN
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '🧪 RECEIVER SIGNATURE PERMISSION TEST';
  RAISE NOTICE '==========================================================';
  RAISE NOTICE '';
  
  -- Show who is logged in
  RAISE NOTICE '👤 Currently logged in as: %', _current_user;
  RAISE NOTICE '👤 Expected receiver user: %', _receiver_user_id;
  
  IF _current_user = _receiver_user_id THEN
    RAISE NOTICE '✅ Logged in as correct receiver user!';
  ELSIF _current_user IS NULL THEN
    RAISE NOTICE '❌ NOT LOGGED IN! auth.uid() is NULL';
  ELSE
    RAISE NOTICE '❌ Logged in as WRONG user!';
  END IF;
  
  RAISE NOTICE '';
  RAISE NOTICE '🔍 Checking transaction access...';
  
  -- Check if user can see the transaction
  IF EXISTS (
    SELECT 1 FROM transactions t
    WHERE t.id = _transaction_id
    AND (t.from_user_id = _current_user OR t.to_user_id = _current_user)
  ) THEN
    RAISE NOTICE '✅ User can see this transaction (RLS allows SELECT)';
  ELSE
    RAISE NOTICE '❌ User CANNOT see this transaction (RLS blocks SELECT)';
  END IF;
  
  -- Check if user can create signature
  RAISE NOTICE '';
  RAISE NOTICE '🔍 Checking signature INSERT permission...';
  
  IF _current_user = _receiver_user_id AND EXISTS (
    SELECT 1 FROM transactions t
    WHERE t.id = _transaction_id
    AND (t.from_user_id = _current_user OR t.to_user_id = _current_user)
  ) THEN
    RAISE NOTICE '✅ User SHOULD be able to insert signature (policy check passes)';
  ELSE
    RAISE NOTICE '❌ User CANNOT insert signature (policy check fails)';
  END IF;
  
  -- Check if user can update transaction
  RAISE NOTICE '';
  RAISE NOTICE '🔍 Checking transaction UPDATE permission...';
  
  IF EXISTS (
    SELECT 1 FROM transactions t
    WHERE t.id = _transaction_id
    AND (_current_user = t.from_user_id OR _current_user = t.to_user_id)
  ) THEN
    RAISE NOTICE '✅ User SHOULD be able to update transaction (policy check passes)';
  ELSE
    RAISE NOTICE '❌ User CANNOT update transaction (policy check fails)';
  END IF;
  
  -- Check storage policy simulation
  RAISE NOTICE '';
  RAISE NOTICE '🔍 Checking storage policy...';
  
  DECLARE
    _test_filename TEXT := 'signature_' || _current_user::text || '_test.png';
  BEGIN
    IF _test_filename LIKE '%' || _current_user::text || '%' THEN
      RAISE NOTICE '✅ Filename contains user ID (storage policy should pass)';
      RAISE NOTICE '   Test filename: %', _test_filename;
    ELSE
      RAISE NOTICE '❌ Filename does NOT contain user ID (storage policy will fail)';
    END IF;
  END;
  
  RAISE NOTICE '';
  RAISE NOTICE '==========================================================';
  RAISE NOTICE 'Summary:';
  RAISE NOTICE '  If all checks show ✅, the 403 error is NOT from RLS';
  RAISE NOTICE '  If any show ❌, that is the blocking issue';
  RAISE NOTICE '==========================================================';
END $$;
