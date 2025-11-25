# Dokumentasi Fitur Pelaporan Pengguna (User Reports)

## 📋 Deskripsi
Fitur pelaporan pengguna memungkinkan pengguna untuk melaporkan pengguna lain dengan bukti foto/video. Admin dapat meninjau laporan dan membuat keputusan untuk menyelesaikan sengketa.

## 🗄️ Database Schema

### Tabel: `user_reports`

```sql
CREATE TABLE user_reports (
  id UUID PRIMARY KEY,
  reporter_id UUID (foreign key to auth.users),
  reporter_username TEXT,
  reported_user_id UUID (foreign key to auth.users),
  reported_username TEXT,
  report_type TEXT CHECK (fraud, abuse, damage, payment_issue, other),
  description TEXT,
  evidence_urls TEXT[] (array of image/video URLs),
  status TEXT CHECK (pending, reviewing, resolved, rejected),
  admin_decision TEXT,
  admin_notes TEXT,
  created_at TIMESTAMPTZ,
  reviewed_at TIMESTAMPTZ,
  reviewed_by TEXT (admin username)
)
```

### Storage Bucket: `report-evidence`
- Bucket untuk menyimpan bukti foto/video laporan
- Private bucket (tidak public)
- File format: `{user_id}/evidence_{timestamp}_{index}.{ext}`

### Constraints & Indexes
- **Constraint**: `cannot_report_self` - User tidak bisa melaporkan diri sendiri
- **Index**: `idx_user_reports_reporter` - Index pada reporter_id
- **Index**: `idx_user_reports_reported_user` - Index pada reported_user_id
- **Index**: `idx_user_reports_status` - Index pada status
- **Index**: `idx_user_reports_created_at` - Index pada created_at

## 🔐 Row Level Security (RLS)

### Policies untuk `user_reports`:

1. **Users can view own reports** (SELECT)
   - User dapat melihat laporan yang mereka buat
   - `WHERE auth.uid() = reporter_id`

2. **Users can create reports** (INSERT)
   - User dapat membuat laporan baru
   - `WITH CHECK (auth.uid() = reporter_id)`

3. **Admins can view all reports** (SELECT)
   - Admin dapat melihat semua laporan
   - Check role = 'admin' di tabel profiles

4. **Admins can update reports** (UPDATE)
   - Admin dapat memperbarui status dan keputusan laporan
   - Check role = 'admin' di tabel profiles

### Policies untuk Storage `report-evidence`:

1. **Users can upload report evidence** (INSERT)
   - User dapat upload bukti untuk laporan mereka sendiri
   - Path harus dimulai dengan user_id mereka

2. **Users can view own report evidence** (SELECT)
   - User dapat melihat bukti dari laporan mereka

3. **Admins can view all report evidence** (SELECT)
   - Admin dapat melihat semua bukti laporan

## 📱 Struktur File

### Models
- `lib/models/user_report.dart` - Model data laporan pengguna

### Repository
- `lib/repositories/user_report_repository.dart` - Operasi database untuk laporan

### Pages
- `lib/pages/report_user_page.dart` - Form untuk melaporkan pengguna
- `lib/pages/user_reports_list_page.dart` - Daftar laporan (admin)
- `lib/pages/user_report_detail_page.dart` - Detail & review laporan (admin)

### Integration
- `lib/widgets/app_drawer.dart` - Menu "Laporan Pengguna" untuk admin
- `lib/pemilik/renter_profile_page.dart` - Tombol "Laporkan" di profil peminjam

## 🎯 Alur Penggunaan

### 1. User Melaporkan Pengguna Lain

**Dari mana:**
- Profil peminjam (RenterProfilePage) → Icon bendera merah di AppBar

**Proses:**
1. User mengklik tombol "Laporkan" (icon flag)
2. Diarahkan ke `ReportUserPage`
3. Memilih jenis laporan:
   - Penipuan (fraud)
   - Penyalahgunaan (abuse)
   - Kerusakan Barang (damage)
   - Masalah Pembayaran (payment_issue)
   - Lainnya (other)
4. Mengisi deskripsi (minimal 20 karakter)
5. Upload minimal 1 bukti (foto/video):
   - Pilih dari galeri
   - Ambil foto baru
   - Rekam video
6. Submit laporan
7. Status awal: `pending`

### 2. Admin Meninjau Laporan

**Dari mana:**
- Drawer → Menu "Laporan Pengguna"

**Proses:**
1. Admin membuka `UserReportsListPage`
2. Melihat statistik laporan:
   - Total laporan
   - Jumlah pending
   - Jumlah reviewing
3. Filter laporan berdasarkan status:
   - Semua
   - Menunggu
   - Ditinjau
   - Selesai
   - Ditolak
4. Klik laporan untuk melihat detail
5. Di `UserReportDetailPage`:
   - Melihat informasi lengkap laporan
   - Melihat deskripsi masalah
   - Melihat bukti foto/video (klik untuk preview)
   - Mengubah status laporan
   - Menulis keputusan admin (wajib untuk status non-pending)
   - Menambahkan catatan tambahan (opsional)
6. Simpan keputusan
7. Status dan keputusan tersimpan dengan timestamp dan username admin

## 🔄 Status Laporan

| Status | Deskripsi | Warna Badge |
|--------|-----------|-------------|
| `pending` | Menunggu review admin | Orange |
| `reviewing` | Sedang ditinjau admin | Blue |
| `resolved` | Masalah selesai | Green |
| `rejected` | Laporan ditolak | Red |

## 📊 Fitur Tambahan

### Statistik Profil
Tabel `profiles` ditambahkan kolom:
- `reports_received` - Jumlah laporan yang diterima user
- `reports_submitted` - Jumlah laporan yang dibuat user

Otomatis update via trigger `update_profile_report_counts`

### Notifikasi Admin
Fungsi `notify_admin_new_report()` dipanggil saat ada laporan baru.
Saat ini hanya log, bisa dikembangkan untuk notifikasi real-time.

## 🛠️ Repository Methods

### UserReportRepository

```dart
// Submit laporan baru dengan bukti
Future<UserReport> submitReport({
  required String reportedUserId,
  required String reportedUsername,
  required String reportType,
  required String description,
  required List<File> evidenceFiles,
})

// Get laporan yang dibuat user
Future<List<UserReport>> getMyReports()

// Get semua laporan (admin)
Future<List<UserReport>> getAllReports({String? statusFilter})

// Get detail laporan
Future<UserReport> getReportById(String reportId)

// Update status & keputusan (admin)
Future<void> updateReportStatus({
  required String reportId,
  required String status,
  String? adminDecision,
  String? adminNotes,
})

// Get statistik laporan (admin)
Future<Map<String, int>> getReportStatistics()

// Get laporan tentang user tertentu
Future<List<UserReport>> getReportsAboutUser(String userId)
```

## 🚀 Setup & Migration

### 1. Jalankan SQL Schema
```bash
# Di Supabase Dashboard → SQL Editor
# Jalankan file: supabase/user_reports_schema.sql
```

### 2. Verifikasi Storage Bucket
Pastikan bucket `report-evidence` sudah dibuat dengan setting:
- Name: `report-evidence`
- Public: `false` (private)
- File size limit: Sesuai kebutuhan (default 50MB)
- Allowed MIME types: `image/*`, `video/*`

### 3. Testing Permissions
```sql
-- Test RLS policies
SELECT * FROM user_reports; -- User hanya lihat laporan sendiri
-- Login sebagai admin untuk test admin policies
```

## 📝 Contoh Penggunaan

### Melaporkan User
```dart
// Di halaman profil user
IconButton(
  icon: const Icon(Icons.flag, color: Colors.red),
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReportUserPage(
          reportedUserId: userId,
          reportedUsername: username,
        ),
      ),
    );
  },
)
```

### Admin Review
```dart
// Di drawer admin
ListTile(
  leading: Icon(Icons.report_problem),
  title: Text('Laporan Pengguna'),
  onTap: () {
    Navigator.pushNamed(context, '/admin/user-reports');
  },
)
```

## ⚠️ Catatan Penting

1. **Bukti Wajib**: User harus upload minimal 1 bukti (foto/video)
2. **Deskripsi Minimal**: Deskripsi harus minimal 20 karakter
3. **Tidak Bisa Self-Report**: Constraint mencegah user melaporkan diri sendiri
4. **Keputusan Admin Wajib**: Saat mengubah status dari pending, admin harus isi keputusan
5. **File Size**: Perhatikan ukuran file video yang di-upload
6. **Storage Quota**: Monitor penggunaan storage bucket

## 🔮 Pengembangan Lebih Lanjut

1. **Notifikasi Real-time**: 
   - Push notification ke admin saat ada laporan baru
   - Notifikasi ke user saat laporan di-review

2. **Action otomatis**:
   - Auto-ban user jika laporan resolved mencapai threshold
   - Auto-warning system

3. **Report analytics**:
   - Dashboard statistik laporan
   - Trend analysis
   - User dengan laporan terbanyak

4. **Evidence enhancement**:
   - Video player in-app
   - Image zoom & pan
   - Download evidence files

5. **Multi-role reporting**:
   - Pemilik bisa lapor peminjam
   - Peminjam bisa lapor pemilik
   - Konteks laporan (terkait booking tertentu)

## 📞 Troubleshooting

### Error: "Cannot upload evidence"
- Cek RLS policies di storage bucket
- Pastikan path file sesuai format: `{user_id}/evidence_*`

### Error: "Permission denied"
- Cek RLS policies di tabel user_reports
- Pastikan user sudah login
- Untuk admin, pastikan role = 'admin'

### Error: "Constraint violation"
- Cek apakah user mencoba melaporkan diri sendiri
- Cek apakah report_type dan status valid

---

**Last Updated**: November 2025
**Version**: 1.0
