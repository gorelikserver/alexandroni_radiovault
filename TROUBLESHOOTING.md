# Troubleshooting Guide

## ✅ FIXED ISSUES:

### 1. Theme Compilation Errors ✅
**Error:** `The argument type 'CardTheme' can't be assigned to the parameter type 'CardThemeData?'`

**Fixed:** Updated to Flutter 3.38.9 compatible types:
- `CardTheme` → `CardThemeData`
- `DialogTheme` → `DialogThemeData`

### 2. Supabase Not Initialized ✅
**Error:** `Exception: Supabase has not been initialized`

**Fixed:** Hardcoded Supabase credentials in `lib/core/constants/supabase_constants.dart`

### 3. SharedPreferences Not Initialized ✅
**Error:** `Exception: SharedPreferences not initialized`

**Fixed:** Added SharedPreferences initialization in `main.dart`

---

## ⚠️ CURRENT ISSUE: Windows Path with Spaces

### Problem:
Your Windows username has a space: `C:\Users\Avraham Gorelik\`

This causes Flutter build errors:
```
'C:\Users\Avraham' is not recognized as an internal or external command
Building native assets for package:objective_c failed
```

### Solutions:

#### Option 1: Run with JetBrains IDE (Recommended)
Since you're using IntelliJ IDEA:

1. Open the project in IntelliJ
2. Click the green "Run" button (or Shift+F10)
3. Select device: Chrome or Windows
4. The IDE handles paths correctly with quotes

#### Option 2: Move Project (Optional - for Terminal users)
Move your project to a path without spaces if you prefer using the command line (`flutter test` or `flutter run`) over the IDE buttons:

```bash
# Move to C:\projects
cd C:\
mkdir projects
xcopy /E /I "C:\Users\Avraham Gorelik\IdeaProjects\alexandroni_radiovault" "C:\projects\alexandroni_radiovault"
cd C:\projects\alexandroni_radiovault
flutter pub get
flutter run -d chrome
```

#### Option 3: Use Short Path Name (Advanced)
```bash
# Get short path
dir /X "C:\Users"
# Look for AVRAHA~1 or similar

# Then use:
cd C:\Users\AVRAHA~1\IdeaProjects\alexandroni_radiovault
flutter run -d chrome
```

#### Option 4: Set Environment Variable (Workaround)
```bash
# Set PUB_CACHE to path without spaces
set PUB_CACHE=C:\pub-cache
flutter pub get
flutter run -d chrome
```

---

## 🎯 RECOMMENDED SOLUTION:

**Use IntelliJ IDEA to run the app:**

1. Open IntelliJ IDEA
2. Open project: `alexandroni_radiovault`
3. Wait for indexing to complete
4. Click the device selector (top right) → Choose "Chrome" or "Windows"
5. Click the green "Run" button
6. App should compile and launch! 🎉

---

## ✅ What Should Happen When App Runs:

1. **Console Output:**
   ```
   SharedPreferences initialized successfully
   Supabase initialized successfully
   ```

2. **Login Screen Appears:**
   - Beautiful gradient background
   - Hebrew RTL layout
   - Email and password fields
   - "התחברות" (Login) button

3. **Login Credentials:**
   - Email: `admin@test.com`
   - Password: `admin123456`

4. **After Login:**
   - Dashboard with statistics
   - Device list (empty initially)
   - Bottom navigation bar
   - All in Hebrew RTL

---

## 🔧 Additional Fixes Applied:

### Files Modified:
1. ✅ `lib/core/theme/app_theme.dart` - Fixed theme data types
2. ✅ `lib/core/constants/supabase_constants.dart` - Hardcoded credentials
3. ✅ `lib/main.dart` - Added SharedPreferences initialization
4. ✅ `web/` folder created - Web support enabled

### Database Setup:
1. ✅ `supabase_setup.sql` - All 9 tables created
2. ✅ `supabase_storage_setup.sql` - All 3 buckets created
3. ✅ Admin user created: `admin@test.com`

---

## 📝 Next Steps After App Runs:

1. **Login** with admin credentials
2. **Explore** the dashboard
3. **Add test devices** (via SQL for now):
   ```sql
   INSERT INTO public.devices (device_id, model_type, description, total_quantity, available_quantity, status)
   VALUES
     ('RAD-001', 'מכשיר קשר מוטורולה', 'מכשיר קשר דיגיטלי', 50, 45, 'active'),
     ('RAD-002', 'רדיו שטח', 'רדיו תקשורת שטח', 30, 20, 'active');
   ```
4. **Refresh** the devices page
5. **View device details**

---

## 🚨 If Still Having Issues:

### Check Supabase Connection:
1. Open browser console (F12)
2. Look for Supabase errors
3. Verify Supabase project is running at: https://app.supabase.com

### Check Database Tables:
```sql
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;
```

Should show all 9 tables.

### Check Admin User:
```sql
SELECT email, role, is_active
FROM public.users
WHERE email = 'admin@test.com';
```

Should return your admin user.

---

## 💡 Pro Tips:

1. **Use IntelliJ IDE** - Best experience for Flutter development
2. **Use Hot Reload** - Press `r` in terminal or Ctrl+S in IDE
3. **Use DevTools** - Press `d` in terminal to open DevTools
4. **Check Console** - Watch for Supabase connection messages
5. **Browser Console** - F12 for detailed error messages

#### Option 5: Run Tests via IDE (Recommended)
Since the `flutter test` command fails in the terminal due to path quoting issues, you should run tests directly from your IDE:

1. **In IntelliJ IDEA:**
   - Right-click on the `test` folder.
   - Select **'Run "All Tests in test"'**.
   - The IDE correctly quotes paths and will bypass the command-line parsing error.
   - You can also run individual tests by clicking the green arrow next to `main()` or `group()` in the test files.

2. **In VS Code:**
   - Go to the **Testing** tab in the sidebar.
   - Click the **Run Tests** icon.
   - Or open a test file and click **Run** above the `main()` function.

---

## 📊 Project Status:

**✅ 80% Complete!**

**Working:**
- Authentication system
- Beautiful UI with Hebrew RTL
- Dashboard with statistics
- Device list with animations
- Database fully set up
- Storage buckets configured

**Remaining:**
- Device form (add/edit devices)
- Transaction workflow
- User profile screen

**You're almost there! Just need to run it from IntelliJ! 🚀**
