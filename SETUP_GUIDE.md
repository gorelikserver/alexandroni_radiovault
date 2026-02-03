# Setup Guide - Radio Device Inventory App

## Prerequisites Installation

### 1. Install Flutter SDK

#### Option A: Using Windows Installer (Recommended)
1. Download Flutter SDK from: https://docs.flutter.dev/get-started/install/windows
2. Run the installer and follow the prompts
3. The installer will automatically set up the PATH

#### Option B: Manual Installation
1. Download Flutter SDK ZIP: https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.24.0-stable.zip
2. Extract to `C:\src\flutter` (or your preferred location)
3. Add Flutter to PATH:
   - Open System Environment Variables
   - Edit PATH variable
   - Add: `C:\src\flutter\bin`
4. Restart your terminal

### 2. Verify Flutter Installation

```powershell
# Open new terminal and run:
flutter --version
flutter doctor
```

Expected output:
```
Flutter 3.x.x • channel stable
```

### 3. Install Android Studio (for Android development)

1. Download: https://developer.android.com/studio
2. Install Android Studio
3. Open Android Studio → SDK Manager
4. Install:
   - Android SDK Platform 33 (or latest)
   - Android SDK Build-Tools
   - Android Emulator
5. Run `flutter doctor` to verify

### 4. Accept Android Licenses

```powershell
flutter doctor --android-licenses
# Press 'y' to accept all licenses
```

### 5. Install Visual Studio (for Windows desktop development)

1. Download Visual Studio 2022: https://visualstudio.microsoft.com/downloads/
2. During installation, select:
   - "Desktop development with C++"
3. This enables Windows desktop app development

---

## Project Setup

### 1. Install Dependencies

```powershell
cd "C:\Users\Avraham Gorelik\IdeaProjects\alexandroni_radiovault"
flutter pub get
```

### 2. Setup Supabase Backend

#### Create Supabase Project
1. Go to https://supabase.com
2. Sign up for free account
3. Click "New Project"
4. Fill in:
   - Name: `radio-inventory`
   - Database Password: (save this!)
   - Region: Choose closest (Europe/US)
   - Pricing: Free tier
5. Wait 2-3 minutes for project to be created

#### Get API Keys
1. Go to Project Settings → API
2. Copy:
   - Project URL: `https://snfdeaviitvyvkppselr.supabase.co`
   - `anon` public key eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNuZmRlYXZpaXR2eXZrcHBzZWxyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzAwNDE3NjUsImV4cCI6MjA4NTYxNzc2NX0.19HN535XlQukqQ3gKTj9musdIXrBy7_XIaHlIYJSb4I
3. Save these for next step

#### Setup Database Schema
1. In Supabase Dashboard, go to SQL Editor
2. Click "New Query"
3. Open `supabase_setup.sql` file in your project
4. Copy the entire content
5. Paste into SQL Editor
6. Click "Run"
7. Verify tables created in "Table Editor"
8. You should see success message: "✅ Database setup complete!"

#### Setup Storage Buckets
1. In Supabase Dashboard, go to SQL Editor
2. Click "New Query"
3. Open `supabase_storage_setup.sql` file in your project
4. Copy the entire content
5. Paste into SQL Editor
6. Click "Run"
7. Verify buckets created in "Storage" section:
   - `device-photos` (public, 5MB limit, images only)
   - `signatures` (private, 1MB limit, png/svg only)
   - `documents` (private, 10MB limit, docs/images)
8. You should see success message: "✅ Storage buckets and policies setup complete!"

### 3. Configure Environment Variables

Create `.env` file in project root:

```powershell
# Copy template
Copy-Item .env.example .env

# Edit .env and add your Supabase credentials:
```

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
```

### 4. Download Hebrew Fonts

1. Go to: https://fonts.google.com/specimen/Heebo
2. Click "Download family"
3. Extract the ZIP file
4. Copy these 3 files to `assets/fonts/`:
   - `Heebo-Regular.ttf`
   - `Heebo-Bold.ttf`
   - `Heebo-Light.ttf`

---

## Running the App

### Option 1: Android Emulator

```powershell
# Create emulator (first time only)
flutter emulators --create

# List available emulators
flutter emulators

# Launch emulator
flutter emulators --launch <emulator_id>

# Run app
flutter run
```

### Option 2: Windows Desktop

```powershell
# Enable Windows desktop
flutter config --enable-windows-desktop

# Run on Windows
flutter run -d windows
```

### Option 3: Web Browser

```powershell
# Enable web
flutter config --enable-web

# Run on Chrome
flutter run -d chrome
```

### Option 4: Physical Android Device

1. Enable Developer Options on your Android phone:
   - Settings → About Phone → Tap "Build Number" 7 times
2. Enable USB Debugging:
   - Settings → Developer Options → USB Debugging
3. Connect phone via USB
4. Run:
```powershell
flutter devices  # Should show your device
flutter run
```

---

## Testing the App

### Create Test Users in Supabase

1. Go to Supabase Dashboard → Authentication → Users
2. Click "Add User"
3. Create test users:

**Admin User:**
```
Email: admin@test.com
Password: admin123
```
Then in SQL Editor:
```sql
INSERT INTO public.users (id, email, full_name, role, is_active)
VALUES (
  (SELECT id FROM auth.users WHERE email = 'admin@test.com'),
  'admin@test.com',
  'מנהל ראשי',
  'admin',
  true
);
```

**Storekeeper User:**
```
Email: storekeeper@test.com
Password: store123
```
```sql
INSERT INTO public.users (id, email, full_name, role, is_active)
VALUES (
  (SELECT id FROM auth.users WHERE email = 'storekeeper@test.com'),
  'storekeeper@test.com',
  'מחסנאי',
  'storekeeper',
  true
);
```

### Add Sample Devices

```sql
INSERT INTO public.devices (device_id, model_type, description, manufacturer, total_quantity, available_quantity, min_stock_level, status)
VALUES
  ('RAD-001', 'מכשיר קשר מוטורולה', 'מכשיר קשר דיגיטלי', 'Motorola', 50, 45, 10, 'active'),
  ('RAD-002', 'רדיו שטח', 'רדיו תקשורת שטח', 'Kenwood', 30, 20, 5, 'active'),
  ('RAD-003', 'מערכת בסיס', 'מערכת תקשורת בסיס', 'Hytera', 10, 8, 2, 'active');
```

### Login and Test

1. Launch app
2. Login with `admin@test.com` / `admin123`
3. You should see:
   - Dashboard with statistics
   - 3 devices in device list
   - Beautiful animations
   - Hebrew RTL interface

---

## Troubleshooting

### Issue: "flutter: command not found"
**Solution**:
- Restart terminal after installing Flutter
- Verify PATH is set correctly
- Run: `$env:Path` to check if Flutter bin is in PATH

### Issue: "Android licenses not accepted"
**Solution**:
```powershell
flutter doctor --android-licenses
```

### Issue: "Unable to find suitable Visual Studio"
**Solution**:
- Install Visual Studio 2022 with C++ tools
- Run `flutter doctor` again

### Issue: "Supabase connection failed"
**Solution**:
- Check `.env` file has correct credentials
- Verify Supabase project is running
- Test connection in Supabase Dashboard

### Issue: "Hebrew text not showing correctly"
**Solution**:
- Verify Heebo fonts are in `assets/fonts/`
- Run `flutter clean && flutter pub get`

### Issue: "SharedPreferences error"
**Solution**:
- This is normal on first run
- App will work after first data load
- Cache will be created automatically

---

## IDE Setup (Optional but Recommended)

### IntelliJ IDEA / Android Studio

1. Install Flutter & Dart plugins:
   - File → Settings → Plugins
   - Search "Flutter" and install
   - Search "Dart" and install
   - Restart IDE

2. Configure Flutter SDK:
   - File → Settings → Languages & Frameworks → Flutter
   - Set Flutter SDK path: `C:\src\flutter`

3. Enable Hot Reload:
   - Run button will show "Run" and "Hot Reload" options
   - Use `Ctrl+S` for hot reload while running

### VS Code (Alternative)

1. Install extensions:
   - Flutter
   - Dart
2. Press `F5` to run with debugging

---

## Development Workflow

```powershell
# 1. Pull latest code
git pull

# 2. Get dependencies
flutter pub get

# 3. Clean build (if needed)
flutter clean

# 4. Run app with hot reload
flutter run

# 5. While running:
#    - Press 'r' for hot reload
#    - Press 'R' for hot restart
#    - Press 'q' to quit
```

---

## Next Steps

Once everything is running:

1. ✅ Verify login works
2. ✅ Check dashboard shows stats
3. ✅ Test device list with search/filter
4. ✅ View device details
5. ✅ Test logout
6. 📝 Review device form screen (TODO)
7. 📝 Plan transaction workflow (TODO)

---

## Getting Help

- Flutter Docs: https://docs.flutter.dev
- Supabase Docs: https://supabase.com/docs
- Flutter Community: https://flutter.dev/community

---

## Quick Commands Reference

```powershell
# Check Flutter status
flutter doctor -v

# List devices
flutter devices

# Run on specific device
flutter run -d <device_id>

# Build release APK
flutter build apk --release

# Build Windows app
flutter build windows --release

# Clean project
flutter clean

# Update dependencies
flutter pub upgrade

# Analyze code
flutter analyze

# Run tests
flutter test
```

---

## System Requirements

- **OS**: Windows 10/11 (64-bit)
- **Disk Space**: 3 GB (Flutter SDK + tools)
- **RAM**: 8 GB recommended
- **Internet**: Required for initial setup and Supabase

---

## Success Checklist

Before considering setup complete:

- [ ] `flutter doctor` shows no errors
- [ ] App runs on at least one platform
- [ ] Supabase connection works
- [ ] Can login with test user
- [ ] Dashboard shows device statistics
- [ ] Device list loads with beautiful UI
- [ ] Hebrew text displays correctly
- [ ] Animations are smooth
- [ ] Pull-to-refresh works
- [ ] Search and filter work

**Once all checked, you're ready to develop! 🚀**
