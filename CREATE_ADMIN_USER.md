# Creating Admin Test User in Supabase

## Step 3: Create Admin User in Authentication

1. Go to your Supabase Dashboard: https://app.supabase.com
2. Select your project: **radio-inventory**
3. Click **Authentication** in the left sidebar
4. Click **Users** tab
5. Click **Add User** button (top right)
6. Fill in the form:
   ```
   Email: admin@test.com
   Password: admin123456
   ☑ Auto Confirm User (check this box!)
   ```
7. Click **Create User**
8. **IMPORTANT**: Copy the generated User ID (it looks like: `12345678-1234-1234-1234-123456789abc`)

---

## Step 4: Create User Profile Record

After creating the auth user, you need to create their profile record:

1. Go to **SQL Editor** in the left sidebar
2. Click **New Query**
3. Paste this SQL (replace `YOUR_USER_ID` with the ID you copied):

```sql
-- Insert admin user profile
INSERT INTO public.users (
  id,
  email,
  full_name,
  role,
  department,
  phone,
  is_active
)
VALUES (
  'YOUR_USER_ID',  -- ⚠️ REPLACE THIS with the actual user ID from step 3
  'admin@test.com',
  'מנהל ראשי',
  'admin',
  'IT',
  '050-1234567',
  true
);
```

4. Click **Run** (or press Ctrl+Enter)
5. You should see: **Success. No rows returned**

---

## Verify It Worked

Run this query to verify the user was created:

```sql
SELECT
  u.id,
  u.email,
  u.full_name,
  u.role,
  u.department,
  u.is_active,
  u.created_at
FROM public.users u
WHERE u.email = 'admin@test.com';
```

You should see your admin user with all the details.

---

## Create Additional Test Users (Optional)

### Storekeeper User:

1. **Authentication → Add User:**
   ```
   Email: storekeeper@test.com
   Password: store123456
   ☑ Auto Confirm User
   ```

2. **SQL Editor → New Query:**
   ```sql
   INSERT INTO public.users (id, email, full_name, role, department, is_active)
   VALUES (
     'STOREKEEPER_USER_ID',  -- Replace with actual ID
     'storekeeper@test.com',
     'מחסנאי',
     'storekeeper',
     'Operations',
     true
   );
   ```

### Regular User:

1. **Authentication → Add User:**
   ```
   Email: user@test.com
   Password: user123456
   ☑ Auto Confirm User
   ```

2. **SQL Editor → New Query:**
   ```sql
   INSERT INTO public.users (id, email, full_name, role, department, is_active)
   VALUES (
     'REGULAR_USER_ID',  -- Replace with actual ID
     'user@test.com',
     'משתמש רגיל',
     'user',
     'Security',
     true
   );
   ```

---

## Test Login

Once you've created the admin user:

1. Run your Flutter app:
   ```bash
   flutter run -d chrome
   ```

2. Login with:
   ```
   Email: admin@test.com
   Password: admin123456
   ```

3. You should see the dashboard with admin privileges! 🎉

---

## Troubleshooting

### Error: "User not found in database"
- Make sure you created the profile record (step 4)
- Verify the user ID matches between `auth.users` and `public.users`

### Error: "Email not confirmed"
- Go back to Authentication → Users
- Find the user and click the "..." menu
- Click "Confirm User"

### Error: "Invalid login credentials"
- Double-check email and password
- Try resetting password in Authentication → Users

---

## Quick Check: All Tables

Run this to see all your tables were created:

```sql
SELECT
  table_name,
  (SELECT COUNT(*) FROM information_schema.columns WHERE table_name = t.table_name) as column_count
FROM information_schema.tables t
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;
```

You should see:
- attachments
- audit_log
- departments
- device_allocations
- devices
- notifications
- signatures
- transactions
- users

**If you see all 9 tables, you're ready to go! ✅**
