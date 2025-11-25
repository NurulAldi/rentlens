# Quick Start: Sistem Laporan Pengguna untuk Admin

## 🎯 Fitur yang Ditambahkan

Admin sekarang memiliki halaman **Laporan Pengguna** untuk memproses pengaduan/report dari pengguna.

## 📦 File-file Baru

### Models & Repository
1. **`lib/models/report.dart`** - Model untuk laporan dengan status tracking
2. **`lib/repositories/report_repository.dart`** - Operasi database untuk laporan

### UI Pages  
3. **`lib/pages/admin_reports_page.dart`** - Dashboard admin dengan 4 tab (Pending/Review/Selesai/Semua)
4. **`lib/pages/report_detail_page.dart`** - Halaman detail untuk review & respond laporan

### Database
5. **`supabase/reports_schema.sql`** - Schema lengkap (tabel, storage, policies, triggers)

### Documentation
6. **`REPORTS_SYSTEM_DOCUMENTATION.md`** - Dokumentasi lengkap sistem

## 🔄 File yang Dimodifikasi

1. **`lib/widgets/app_drawer.dart`** - Tambah menu "Laporan Pengguna" untuk admin
2. **`lib/utils/drawer_navigator.dart`** - Routing ke `/admin/reports`
3. **`lib/main.dart`** - Routes untuk admin reports pages

## 🚀 Cara Setup

### 1. Run Database Schema

```bash
# 1. Buka Supabase Dashboard
# 2. Pilih project Anda
# 3. Buka SQL Editor
# 4. Copy-paste isi file supabase/reports_schema.sql
# 5. Klik Run
```

### 2. Verifikasi Admin Account

```sql
-- Check di SQL Editor
SELECT id, username, email, role FROM profiles WHERE role = 'admin';
```

Jika belum ada, buat admin account (lihat ADMIN_SETUP.md).

### 3. Test Insert Data (Optional)

```sql
-- Insert test report untuk testing
INSERT INTO reports (user_id, subject, description, category)
VALUES (
  (SELECT id FROM profiles WHERE role != 'admin' LIMIT 1),
  'Test Laporan Produk Rusak',
  'Saya menyewa kamera Canon EOS R5 tapi lensanya tidak bisa fokus dengan baik. Sudah coba ganti settingan tapi tetap blur.',
  'product'
);
```

### 4. Run Aplikasi

```bash
flutter pub get
flutter run
```

## 📱 Cara Menggunakan

### Sebagai Admin:

1. **Login** via Admin Login page
2. **Buka Drawer** (sidebar kiri)
3. **Klik "Laporan Pengguna"** 
4. **Lihat Dashboard** dengan 4 tab:
   - **Pending**: Laporan baru yang belum ditangani
   - **Review**: Laporan yang sedang direview
   - **Selesai**: Laporan yang sudah diselesaikan
   - **Semua**: Semua laporan

5. **Tap laporan** untuk melihat detail
6. **Di Detail Page:**
   - Set prioritas (Low/Normal/High/Urgent)
   - Untuk **Pending**: Klik "Mulai Review"
   - Untuk **In Review**:
     - Isi "Respon untuk Pengguna" (wajib)
     - Isi "Catatan Internal" (opsional, hanya untuk admin)
     - Klik "Selesaikan" (hijau) atau "Tolak" (merah)

7. **Laporan akan update** statusnya dan user bisa lihat responnya

## 🎨 Tampilan UI

### Dashboard (AdminReportsPage)
```
┌─────────────────────────────────────┐
│ ☰  Laporan Pengguna           🔄    │
├─────────────────────────────────────┤
│ Pending(5) │ Review(2) │ Selesai(12) │ Semua(19) │
├─────────────────────────────────────┤
│ 👤 Username    │         [Pending]  │
│ 2 jam lalu     │                    │
│ [Produk] Kamera Rusak               │
│ Lensa tidak bisa fokus...           │
│ 🔴 Tinggi  📎 2 lampiran            │
├─────────────────────────────────────┤
│ 👤 Another User │         [Review]  │
│ ...                                 │
└─────────────────────────────────────┘
```

### Detail Page (ReportDetailPage)
```
┌─────────────────────────────────────┐
│ ← Detail Laporan                    │
├─────────────────────────────────────┤
│ [User Info Card]                    │
│ 👤 Username                         │
│    email@example.com                │
├─────────────────────────────────────┤
│ [Report Info]                       │
│ [Produk] [Pending]                  │
│ 📅 20/11/2025 10:30                 │
├─────────────────────────────────────┤
│ [Content]                           │
│ Subjek: Kamera Rusak                │
│ Deskripsi: Full text...             │
├─────────────────────────────────────┤
│ [Lampiran] 🖼️ 🖼️                   │
├─────────────────────────────────────┤
│ [Prioritas]                         │
│ ○ Low ○ Normal ● High ○ Urgent      │
├─────────────────────────────────────┤
│ [Admin Actions]                     │
│ Respon untuk Pengguna *             │
│ ┌────────────────────────────────┐  │
│ │ [text field]                   │  │
│ └────────────────────────────────┘  │
│ Catatan Internal                    │
│ ┌────────────────────────────────┐  │
│ │ [text field]                   │  │
│ └────────────────────────────────┘  │
│ [Tolak]  [Selesaikan]              │
└─────────────────────────────────────┘
```

## 📊 Fitur Utama

### Dashboard Features:
- ✅ Tab filtering (Pending/Review/Selesai/Semua)
- ✅ Badge count per tab
- ✅ Status badges berwarna
- ✅ Category chips
- ✅ Priority flags
- ✅ Attachment indicators
- ✅ Relative time ("2 jam lalu")
- ✅ Pull to refresh
- ✅ Empty states

### Detail Page Features:
- ✅ User profile info
- ✅ Complete report metadata
- ✅ Full content display
- ✅ Image attachments dengan zoom
- ✅ Priority selector (4 levels)
- ✅ Admin response form
- ✅ Internal notes (admin only)
- ✅ Resolve/Reject actions
- ✅ Status tracking
- ✅ Confirmation dialogs

### Database Features:
- ✅ RLS policies (security)
- ✅ Triggers (auto-update stats)
- ✅ Indexes (performance)
- ✅ Foreign keys (referential integrity)
- ✅ Storage bucket (file uploads)
- ✅ Statistics function
- ✅ Soft delete support

## 🔐 Security

### Row Level Security (RLS):
- Users hanya bisa lihat laporan mereka sendiri
- Admin bisa lihat semua laporan
- Admin bisa update semua laporan
- Storage isolasi per user folder

### Admin Verification:
- Menu hanya muncul untuk role = 'admin'
- Repository checks admin authentication
- Database policies enforce admin role

## 📈 Database Schema Overview

```sql
reports
├── id (UUID PK)
├── user_id (FK → auth.users)
├── subject (TEXT)
├── description (TEXT)
├── category (TEXT) [product|user|transaction|technical|other]
├── status (TEXT) [pending|in_review|resolved|rejected]
├── priority (TEXT) [low|normal|high|urgent]
├── reviewed_by (FK → profiles)
├── admin_response (TEXT)
├── admin_notes (TEXT)
├── created_at, reviewed_at, resolved_at (TIMESTAMP)
└── is_deleted (BOOLEAN)

report_attachments
├── id (UUID PK)
├── report_id (FK → reports)
├── file_url (TEXT)
└── file_type (TEXT)

Storage: report-attachments (private bucket)
```

## 🎯 Workflow

### Report Lifecycle:

```
pending → in_review → resolved/rejected
  ↓           ↓            ↓
User       Admin      Admin closes
submits    reviews    with response
```

### Admin Actions:

1. **Pending Report:**
   - Set priority
   - Click "Mulai Review" → status = in_review

2. **In Review Report:**
   - View all details & attachments
   - Set/update priority
   - Fill admin response (required)
   - Fill internal notes (optional)
   - Click "Selesaikan" → status = resolved
   - OR click "Tolak" → status = rejected

3. **Resolved/Rejected Report:**
   - View only (read-only)
   - See admin response given
   - See internal notes (admin only)

## ⚠️ Important Notes

1. **Database Setup WAJIB** sebelum menggunakan fitur ini
2. **Admin account** harus sudah dibuat (role = 'admin')
3. **Storage bucket** akan auto-created oleh schema SQL
4. **User reporting UI** belum dibuat (future enhancement)
5. Untuk testing, insert manual data via SQL Editor

## 🐛 Troubleshooting

**Menu tidak muncul?**
- Check Session.isAdmin = true
- Verifikasi login via AdminLoginPage
- Check profiles.role = 'admin' di database

**Error saat load reports?**
- Check database schema sudah dijalankan
- Verifikasi RLS policies applied
- Check console untuk error messages

**Upload lampiran gagal?**
- Verifikasi storage bucket exists
- Check storage policies
- Pastikan admin authenticated

## 📚 Documentation Lengkap

Lihat **REPORTS_SYSTEM_DOCUMENTATION.md** untuk:
- Detail database schema
- API reference lengkap
- Security best practices
- Future enhancements roadmap
- Troubleshooting guide

## ✅ Status

**Current Version:** 1.0.0  
**Status:** ✅ Complete & Ready for Testing  
**Last Updated:** November 20, 2025

---

**Next Steps:**
1. Run database schema
2. Verify admin account
3. Run flutter app
4. Test admin flow
5. (Future) Implement user reporting UI
