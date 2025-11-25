# Setup Admin Account - RentLens KYC System

## PENTING: Admin TIDAK Bisa Dibuat Via Aplikasi!

Admin adalah akun khusus yang hanya bisa dibuat secara manual melalui database Supabase. Ini untuk keamanan sistem.

## Metode 1: Via Supabase Dashboard (Recommended)

### Step 1: Buat User di Authentication
1. Buka Supabase Dashboard → **Authentication** → **Users**
2. Klik tombol **"Invite User"**
3. Masukkan email admin (contoh: `admin@rentlens.com`)
4. Set password yang kuat
5. Klik **"Send Invite"** atau **"Create User"**
6. **COPY** user ID yang muncul (format: `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`)

### Step 2: Update Profile Role Jadi Admin
1. Buka **SQL Editor** di Supabase Dashboard
2. Paste query berikut (ganti `{USER_ID}` dengan ID dari step 1):

```sql
-- Update role menjadi admin
UPDATE profiles 
SET role = 'admin' 
WHERE user_id = '{USER_ID}';

-- Verify
SELECT user_id, username, email, role 
FROM profiles 
WHERE user_id = '{USER_ID}';
```

3. Klik **"Run"**
4. Pastikan hasilnya menunjukkan `role = 'admin'`

### Step 3: Test Login
1. Buka aplikasi RentLens
2. Di halaman login, klik **"Admin Login"** (tombol di bawah)
3. Login dengan email dan password admin yang dibuat
4. Jika berhasil, akan redirect ke **Admin KYC Dashboard**

---

## Metode 2: Via SQL Langsung (Advanced)

### Full SQL Script untuk Create Admin

```sql
-- STEP 1: Create auth user
-- GANTI: email dan password dengan yang diinginkan
INSERT INTO auth.users (
  instance_id,
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  created_at,
  updated_at,
  raw_app_meta_data,
  raw_user_meta_data,
  is_super_admin,
  confirmation_token,
  recovery_token
)
VALUES (
  '00000000-0000-0000-0000-000000000000',
  gen_random_uuid(),
  'authenticated',
  'authenticated',
  'admin@rentlens.com', -- GANTI INI
  crypt('AdminPassword123', gen_salt('bf')), -- GANTI PASSWORD INI
  NOW(),
  NOW(),
  NOW(),
  '{"provider":"email","providers":["email"]}',
  '{}',
  FALSE,
  '',
  ''
)
RETURNING id;

-- STEP 2: Simpan ID yang muncul dari query di atas
-- Misal: 123e4567-e89b-12d3-a456-426614174000

-- STEP 3: Create profile dengan role admin
INSERT INTO profiles (
  user_id, 
  username, 
  email, 
  role, 
  bio,
  created_at
)
VALUES (
  '123e4567-e89b-12d3-a456-426614174000', -- GANTI dengan ID dari STEP 2
  'admin',
  'admin@rentlens.com', -- GANTI sesuai email di atas
  'admin',
  'System Administrator',
  NOW()
);

-- STEP 4: Verify
SELECT u.id, u.email, p.username, p.role
FROM auth.users u
JOIN profiles p ON p.user_id = u.id
WHERE u.email = 'admin@rentlens.com';
```

### Cara Jalankan SQL Script:
1. Buka **Supabase Dashboard** → **SQL Editor**
2. Paste script di atas
3. **GANTI** email dan password sesuai keinginan
4. Klik **"Run"**
5. Check hasil verify di output

---

## Metode 3: Via psql Command Line

Jika punya akses database via terminal:

```bash
# Connect ke database
psql "postgresql://postgres:[PASSWORD]@[HOST]:5432/postgres"

# Kemudian jalankan SQL dari Metode 2
```

---

## Troubleshooting

### Error: "Email already exists"
**Solusi:** Email sudah terdaftar di auth.users. Cek existing user:
```sql
SELECT id, email FROM auth.users WHERE email = 'admin@rentlens.com';
```
Gunakan ID tersebut untuk update profile role.

### Error: "Akses ditolak" saat login admin
**Solusi:** Role belum di-set ke 'admin'. Jalankan:
```sql
UPDATE profiles SET role = 'admin' WHERE email = 'admin@rentlens.com';
```

### Error: "User not found in profiles table"
**Solusi:** Profile belum dibuat. Insert manual:
```sql
INSERT INTO profiles (user_id, username, email, role, bio)
SELECT 
  id, 
  'admin',
  email,
  'admin',
  'System Administrator'
FROM auth.users 
WHERE email = 'admin@rentlens.com';
```

### Admin bisa login tapi tidak bisa review KYC
**Solusi:** Check RLS policies untuk kyc_submissions:
```sql
-- View all policies
SELECT * FROM pg_policies WHERE tablename = 'kyc_submissions';

-- Recreate admin policies jika perlu
DROP POLICY IF EXISTS "Admins can view all KYC submissions" ON kyc_submissions;
DROP POLICY IF EXISTS "Admins can update KYC submissions" ON kyc_submissions;

CREATE POLICY "Admins can view all KYC submissions"
  ON kyc_submissions FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

CREATE POLICY "Admins can update KYC submissions"
  ON kyc_submissions FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );
```

---

## Best Practices

### 1. Email Naming Convention
Gunakan domain perusahaan atau email khusus:
- ✅ `admin@rentlens.com`
- ✅ `super.admin@company.com`
- ✅ `kyc.reviewer@rentlens.com`
- ❌ `admin@gmail.com` (tidak disarankan)

### 2. Password Security
- Minimal 12 karakter
- Kombinasi huruf besar, kecil, angka, simbol
- Tidak menggunakan kata umum
- Gunakan password manager
- Contoh strong password: `RentL3ns@dm1n2024!`

### 3. Multiple Admins
Bisa membuat beberapa admin dengan username berbeda:
```sql
-- Admin 1 (Super Admin)
INSERT INTO profiles (user_id, username, email, role, bio)
VALUES ('{USER_ID_1}', 'superadmin', 'super@rentlens.com', 'admin', 'Super Administrator');

-- Admin 2 (KYC Reviewer)
INSERT INTO profiles (user_id, username, email, role, bio)
VALUES ('{USER_ID_2}', 'kyc_reviewer', 'kyc@rentlens.com', 'admin', 'KYC Reviewer');
```

### 4. Audit Trail
Username admin akan tercatat di `kyc_submissions.reviewed_by`:
```sql
-- Check who reviewed what
SELECT 
  full_name,
  status,
  reviewed_by,
  reviewed_at
FROM kyc_submissions
WHERE reviewed_by IS NOT NULL
ORDER BY reviewed_at DESC;
```

---

## Verification Checklist

Sebelum production, pastikan:

- [ ] Admin user created in `auth.users`
- [ ] Admin profile created with `role = 'admin'`
- [ ] Admin dapat login via `/admin/login`
- [ ] Admin dapat akses `/admin/kyc` dashboard
- [ ] Admin dapat view pending submissions
- [ ] Admin dapat view KYC photos
- [ ] Admin dapat approve submissions
- [ ] Admin dapat reject submissions with reason
- [ ] Profile.kyc_status auto-update setelah review
- [ ] Username admin tercatat di `reviewed_by`
- [ ] Non-admin tidak bisa akses admin routes

Test dengan scenario lengkap:
1. User submit KYC → status jadi 'pending'
2. Admin login → lihat submission di dashboard
3. Admin approve → status jadi 'verified'
4. User refresh → status page show "Terverifikasi"

---

## Security Notes

⚠️ **JANGAN:**
- Hardcode admin credentials di aplikasi
- Share admin credentials via email/chat tidak terenkripsi
- Gunakan admin akun untuk testing biasa
- Buat endpoint API untuk create admin

✅ **LAKUKAN:**
- Store admin credentials di password manager
- Setup 2FA jika Supabase support
- Regular password rotation (3-6 bulan)
- Monitor admin activities via logs
- Restrict admin access hanya dari IP tertentu (jika memungkinkan)

---

## Contact

Jika ada masalah dengan setup admin:
1. Check dokumentasi lengkap di `KYC_FEATURE_DOCUMENTATION.md`
2. Review SQL script di `supabase/kyc_schema.sql`
3. Check Supabase logs untuk error messages

## Maintenance

### Change Admin Password
```sql
-- Via Supabase Dashboard
-- Authentication → Users → Find admin → Reset Password

-- OR via SQL (hati-hati!)
UPDATE auth.users
SET encrypted_password = crypt('NewPassword123', gen_salt('bf'))
WHERE email = 'admin@rentlens.com';
```

### Disable Admin Account
```sql
-- Soft disable (change role)
UPDATE profiles SET role = 'disabled' WHERE email = 'admin@rentlens.com';

-- Hard disable (delete - PERMANENT!)
DELETE FROM profiles WHERE email = 'admin@rentlens.com';
DELETE FROM auth.users WHERE email = 'admin@rentlens.com';
```

### List All Admins
```sql
SELECT 
  p.user_id,
  p.username,
  p.email,
  p.created_at,
  u.last_sign_in_at
FROM profiles p
JOIN auth.users u ON u.id = p.user_id
WHERE p.role = 'admin'
ORDER BY p.created_at DESC;
```
