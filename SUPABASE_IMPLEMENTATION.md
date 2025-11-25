# Supabase Implementation Guide - RentLens

## ✅ Implementasi Lengkap (Steps 1-10)

Semua langkah integrasi Supabase telah selesai diimplementasikan:

### Step 1-5: Foundation & Core Services ✅
- ✅ Dependencies installed (supabase_flutter, flutter_dotenv)
- ✅ Environment variables configured (.env, .env.example)
- ✅ Supabase client initialized in main.dart
- ✅ Database schema created (supabase/schema.sql)
- ✅ Supabase client helper (lib/services/supabase_service.dart)
- ✅ UserRepository for authentication & profiles
- ✅ StorageService for image uploads

### Step 6-10: Repositories, Providers & UI Integration ✅
- ✅ ProductRepository with CRUD operations
- ✅ ProfileProvider updated to use Supabase
- ✅ PeminjamProfileProvider updated to use Supabase
- ✅ ProductProvider updated to use Supabase
- ✅ login_page.dart updated to use UserRepository
- ✅ register_page.dart updated to use UserRepository
- ✅ Placeholder logic preserved (pemilik1 sees seeded data)

---

## 🏗️ Arsitektur Database

### Tables
```sql
-- profiles table (1:1 dengan auth.users)
CREATE TABLE profiles (
  id UUID REFERENCES auth.users PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,
  email TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('Pemilik', 'Peminjam')),
  bio TEXT,
  avatar_url TEXT,
  is_verified BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- products table (n:1 dengan profiles)
CREATE TABLE products (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  image_url TEXT,
  price_per_day REAL NOT NULL,
  rating REAL DEFAULT 0,
  owner_id UUID REFERENCES profiles NOT NULL,
  owner_username TEXT NOT NULL,
  description TEXT,
  category TEXT,
  status TEXT DEFAULT 'Tersedia',
  created_at TIMESTAMPTZ DEFAULT now()
);
```

### Row Level Security (RLS)
Semua tabel menggunakan RLS:
- **Read**: Semua orang bisa membaca data
- **Write**: Hanya owner yang bisa create/update/delete data mereka sendiri

### Storage Buckets
- `avatars`: Public bucket untuk foto profil
- `products`: Public bucket untuk foto produk

---

## 🔐 Environment Setup

### 1. Buat .env file
```bash
SUPABASE_URL=your-project-url.supabase.co
SUPABASE_ANON_KEY=your-anon-key
```

### 2. Dapatkan credentials dari Supabase Dashboard:
1. Buka [supabase.com](https://supabase.com)
2. Login dan pilih project Anda
3. Pergi ke **Settings > API**
4. Copy **Project URL** dan **anon/public key**

---

## 🚀 Database Setup di Supabase

### 1. Jalankan SQL Schema
1. Buka Supabase Dashboard
2. Pergi ke **SQL Editor**
3. Copy isi file `supabase/schema.sql`
4. Jalankan query

### 2. Buat Storage Buckets
```sql
-- Bucket untuk avatars
INSERT INTO storage.buckets (id, name, public) 
VALUES ('avatars', 'avatars', true);

-- Bucket untuk products
INSERT INTO storage.buckets (id, name, public) 
VALUES ('products', 'products', true);
```

### 3. RLS Policies untuk Storage
```sql
-- Avatars: semua orang bisa upload
CREATE POLICY "Anyone can upload avatars" ON storage.objects
  FOR INSERT WITH CHECK (bucket_id = 'avatars');

CREATE POLICY "Anyone can view avatars" ON storage.objects
  FOR SELECT USING (bucket_id = 'avatars');

-- Products: semua orang bisa upload
CREATE POLICY "Anyone can upload product images" ON storage.objects
  FOR INSERT WITH CHECK (bucket_id = 'products');

CREATE POLICY "Anyone can view product images" ON storage.objects
  FOR SELECT USING (bucket_id = 'products');
```

---

## 👥 Test Accounts (Seeded Data)

Untuk testing, buat akun berikut secara manual di Supabase Auth:

### Pemilik Account (pemilik1)
```
Email: pemilik1@example.com
Password: password123
Role: Pemilik
Username: pemilik1
```

Setelah signup, insert ke profiles:
```sql
INSERT INTO profiles (id, username, email, role, bio, is_verified)
VALUES (
  '<uuid-from-auth.users>',
  'pemilik1',
  'pemilik1@example.com',
  'Pemilik',
  'Pemilik kamera profesional',
  true
);
```

Lalu seed products untuk pemilik1:
```sql
-- Insert beberapa produk dummy
INSERT INTO products (name, image_url, price_per_day, rating, owner_id, owner_username, description, category, status)
VALUES 
  ('Canon EOS R5', 'assets/images/gambar_produk.png', 150000, 4.8, '<pemilik1-uuid>', 'pemilik1', 'Kamera mirrorless full frame', 'Kamera', 'Tersedia'),
  ('Sony A7 IV', 'assets/images/gambar_produk.png', 120000, 4.7, '<pemilik1-uuid>', 'pemilik1', 'Hybrid camera terbaik', 'Kamera', 'Tersedia');
```

### Peminjam Account (peminjam1)
```
Email: peminjam1@example.com
Password: password123
Role: Peminjam
Username: peminjam1
```

Insert ke profiles:
```sql
INSERT INTO profiles (id, username, email, role, bio, is_verified)
VALUES (
  '<uuid-from-auth.users>',
  'peminjam1',
  'peminjam1@example.com',
  'Peminjam',
  'Fotografer pemula',
  true
);
```

---

## 📁 File Structure

```
lib/
├── models/
│   ├── user.dart              # Model User (id, username, email, role, etc)
│   ├── product.dart           # Model Product
│   └── session.dart           # Static Session (currentUser, currentRole)
├── services/
│   ├── supabase_service.dart  # Helper: Supa.client, Supa.authUser
│   └── storage_service.dart   # Image uploads (avatars, products)
├── repositories/
│   ├── user_repository.dart   # signUp, signIn, getCurrentProfile, signOut
│   └── product_repository.dart # listMine, listByOwner, add, update, remove
├── providers/
│   ├── profile_provider.dart         # Profile state (Pemilik)
│   ├── peminjam_profile_provider.dart # Profile state (Peminjam)
│   └── product_provider.dart         # Product state
├── login_page.dart            # ✅ Updated with UserRepository
├── register_page.dart         # ✅ Updated with UserRepository
└── main.dart                  # ✅ Supabase initialized, providers setup

supabase/
└── schema.sql                 # Complete database schema with RLS
```

---

## 🔄 Data Flow

### 1. Registration Flow
```
User fills form → UserRepository.signUp() 
→ Creates auth.users + profiles row 
→ Navigate to login
```

### 2. Login Flow
```
User enters credentials → UserRepository.signIn()
→ Validates role matches
→ Session.login(user, role)
→ ProfileProvider.reloadFromSupabase()
→ PeminjamProfileProvider.reloadFromSupabase()
→ ProductProvider.reloadFromSupabase()
→ Navigate to dashboard/home
```

### 3. Product CRUD Flow (Pemilik)
```
Add: ProductProvider.addProduct()
→ ProductRepository.add()
→ INSERT with owner_id = auth.uid
→ RLS enforces ownership
→ reloadFromSupabase()

Update/Delete: Same pattern with RLS enforcement
```

### 4. View Products Flow (Peminjam)
```
HomePage loads → ProductProvider.availableProducts
→ ProductRepository.listMine()
→ Returns all products (no filter for peminjam)
→ Display in grid
```

---

## 🎯 Placeholder Logic Preserved

### ProfileProvider (Pemilik)
```dart
// Untuk pemilik1, display name = "Mas Amba" (hardcoded)
// Untuk user baru, display name = username
if (user.username.toLowerCase() == 'pemilik1') {
  _displayName = 'Mas Amba';
} else {
  _displayName = user.username;
}
```

### PeminjamProfileProvider (Peminjam)
```dart
// Untuk peminjam1, display name = "Mas Rusdi" (hardcoded)
// Untuk user baru, display name = username
if (user.username.toLowerCase() == 'peminjam1') {
  _name = 'Mas Rusdi';
} else {
  _name = user.username;
}
```

### ProductProvider
```dart
// Untuk pemilik1, tampilkan semua produk (dari seed data)
// Untuk owner baru, tampilkan hanya produk mereka (kosong di awal)
if (Session.username.toLowerCase() == 'pemilik1') {
  _availableProducts = allProducts; // Seed data visible
} else {
  _availableProducts = allProducts
      .where((p) => p.owner == Session.username)
      .toList();
}
```

---

## 🧪 Testing Checklist

### ✅ Authentication
- [ ] Register new Pemilik account
- [ ] Register new Peminjam account
- [ ] Login with pemilik1 (should see "Mas Amba")
- [ ] Login with peminjam1 (should see "Mas Rusdi")
- [ ] Logout and verify Session cleared

### ✅ Pemilik Features
- [ ] Dashboard shows correct statistics
- [ ] Produk page lists only owner's products
- [ ] Add new product → saved to Supabase
- [ ] Edit product → updated in Supabase
- [ ] Delete product → removed from Supabase
- [ ] Profile shows correct data from Supabase

### ✅ Peminjam Features
- [ ] Home page shows available products
- [ ] Profile shows correct data from Supabase
- [ ] Can view product details
- [ ] Notifications page (placeholder logic intact)

### ✅ Data Persistence
- [ ] Logout and login again → data persists
- [ ] Products visible across sessions
- [ ] Profile changes saved to Supabase

---

## 🐛 Troubleshooting

### Error: "Supabase not initialized"
- Check .env file exists with correct credentials
- Verify SUPABASE_URL and SUPABASE_ANON_KEY are set
- Run `flutter clean && flutter pub get`

### Error: "User not found"
- Ensure user exists in Supabase Auth
- Check profiles table has matching row
- Verify username matches in both tables

### Error: "RLS policy violation"
- Check user is authenticated (Supa.authUser != null)
- Verify owner_id matches auth.uid
- Review RLS policies in Supabase Dashboard

### Products not showing
- Check ProductRepository.listMine() returns data
- Verify products table has rows for current user
- Check Session.username matches owner_username

### Images not uploading
- Verify storage buckets exist (avatars, products)
- Check RLS policies for storage.objects
- Ensure buckets are set to public

---

## 📚 Next Steps

### Optional Enhancements
1. **Email Verification**: Enable email confirmation in Supabase Auth
2. **Realtime Updates**: Use Supabase Realtime for live product updates
3. **Image Compression**: Optimize images before upload
4. **Error Analytics**: Add error tracking (Sentry, Firebase Crashlytics)
5. **Offline Support**: Implement local caching with Hive/SharedPreferences

### Production Checklist
- [ ] Move .env to secure location (never commit to git)
- [ ] Enable RLS on all tables
- [ ] Set up database backups
- [ ] Configure rate limiting
- [ ] Add input validation on all forms
- [ ] Test with real device (not just emulator)
- [ ] Performance testing with large datasets

---

## 🎉 Implementation Complete!

All 10 steps dari rencana implementasi Supabase sudah selesai:
- ✅ Database schema dengan RLS policies
- ✅ Repository pattern untuk data access
- ✅ Provider updates untuk state management
- ✅ UI integration dengan async/await
- ✅ Placeholder logic preserved untuk testing
- ✅ Image upload support via StorageService
- ✅ Error handling di semua async operations

**Status**: Ready for testing and deployment! 🚀
