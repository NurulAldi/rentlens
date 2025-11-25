# Sistem Laporan Pengguna (User Reports/Complaints)

## 📋 Gambaran Umum

Sistem laporan pengguna memungkinkan admin untuk mengelola pengaduan dan laporan dari pengguna aplikasi. Sistem ini mencakup:

- **Database Schema**: Tabel reports dengan status tracking dan referensi
- **Model & Repository**: Report model dengan ReportRepository untuk operasi CRUD
- **Admin UI**: Halaman dashboard dan detail untuk review laporan
- **Navigation**: Menu sidebar terintegrasi untuk admin

## 🗄️ Database Schema

### Tabel `reports`

Tabel utama untuk menyimpan semua laporan pengguna.

**Kolom:**
- `id` (UUID): Primary key
- `user_id` (UUID): FK ke auth.users (pelapor)
- `subject` (TEXT): Judul/subjek laporan
- `description` (TEXT): Deskripsi detail laporan
- `category` (TEXT): Kategori laporan (product, user, transaction, technical, other)
- `reported_user_id` (UUID): FK ke profiles (user yang dilaporkan, opsional)
- `related_product_id` (TEXT): ID produk terkait (opsional)
- `related_booking_id` (TEXT): ID booking terkait (opsional)
- `status` (TEXT): Status laporan (pending, in_review, resolved, rejected)
- `priority` (TEXT): Prioritas (low, normal, high, urgent)
- `reviewed_by` (UUID): FK ke profiles (admin reviewer)
- `admin_response` (TEXT): Respon admin untuk user
- `admin_notes` (TEXT): Catatan internal admin
- `created_at` (TIMESTAMP): Waktu laporan dibuat
- `reviewed_at` (TIMESTAMP): Waktu mulai direview
- `resolved_at` (TIMESTAMP): Waktu diselesaikan
- `is_deleted` (BOOLEAN): Soft delete flag

### Tabel `report_attachments`

Untuk menyimpan lampiran (foto/dokumen) laporan.

**Kolom:**
- `id` (UUID): Primary key
- `report_id` (UUID): FK ke reports
- `file_url` (TEXT): URL file di storage
- `file_type` (TEXT): Tipe file (image, document)
- `created_at` (TIMESTAMP): Waktu upload

### Storage Bucket

**Nama bucket:** `report-attachments`
**Visibility:** Private
**Path structure:** `{user_id}/report_{report_id}_{timestamp}.{ext}`

### Indexes

```sql
- idx_reports_user_id: Pada reports(user_id)
- idx_reports_status: Pada reports(status)
- idx_reports_category: Pada reports(category)
- idx_reports_reviewed_by: Pada reports(reviewed_by)
- idx_reports_created_at: Pada reports(created_at DESC)
- idx_report_attachments_report_id: Pada report_attachments(report_id)
```

### RLS Policies

**Untuk tabel `reports`:**
1. Users dapat melihat laporan mereka sendiri
2. Users dapat membuat laporan baru
3. Users dapat update laporan pending mereka
4. Admin dapat melihat semua laporan
5. Admin dapat update semua laporan

**Untuk tabel `report_attachments`:**
1. Users dapat melihat lampiran laporan mereka
2. Users dapat upload lampiran untuk laporan mereka
3. Admin dapat melihat semua lampiran

**Untuk storage `report-attachments`:**
1. Users dapat upload ke folder mereka sendiri
2. Users dapat melihat file di folder mereka
3. Admin dapat melihat semua file

### Triggers & Functions

**Function: `update_profile_report_stats()`**
- Auto-increment `total_reports_submitted` saat laporan dibuat
- Auto-increment `total_reports_resolved` saat laporan diselesaikan
- Auto-set `reviewed_at` saat status berubah dari pending
- Auto-set `resolved_at` saat status menjadi resolved

**Function: `get_report_statistics()`**
- Return JSON dengan statistik laporan:
  - total: Total semua laporan
  - pending: Jumlah laporan pending
  - in_review: Jumlah laporan dalam review
  - resolved: Jumlah laporan selesai
  - rejected: Jumlah laporan ditolak
  - by_category: Breakdown per kategori

## 📦 Models

### `Report` Model

**Enums:**
```dart
enum ReportCategory {
  product,      // Masalah produk
  user,         // Masalah pengguna lain
  transaction,  // Masalah transaksi
  technical,    // Masalah teknis
  other         // Lainnya
}

enum ReportStatus {
  pending,      // Menunggu review
  inReview,     // Sedang direview
  resolved,     // Selesai
  rejected      // Ditolak
}

enum ReportPriority {
  low,          // Prioritas rendah
  normal,       // Prioritas normal
  high,         // Prioritas tinggi
  urgent        // Mendesak
}
```

**Properties:**
- Basic info: id, userId, username, userEmail, userProfileImage
- Content: subject, description, category
- References: reportedUserId, relatedProductId, relatedBookingId
- Status: status, priority
- Admin: reviewedBy, reviewedByUsername, adminResponse, adminNotes
- Timestamps: createdAt, reviewedAt, resolvedAt
- Attachments: attachmentUrls (List<String>)

**Methods:**
- `fromJson()`: Parse dari JSON
- `toJson()`: Convert ke JSON
- `copyWith()`: Create copy dengan perubahan
- Getters: `isPending`, `isInReview`, `isResolved`, `isRejected`, `hasAttachments`

### `ReportStatistics` Model

**Properties:**
- total: Total semua laporan
- pending: Jumlah pending
- inReview: Jumlah dalam review
- resolved: Jumlah selesai
- rejected: Jumlah ditolak
- byCategory: Map<String, int> breakdown per kategori

## 🔧 Repository

### `ReportRepository`

**User Operations:**

1. **`submitReport()`**
   - Submit laporan baru
   - Parameters: subject, description, category, reportedUserId?, relatedProductId?, relatedBookingId?, attachmentUrls?
   - Returns: Report
   - Auto-insert lampiran jika ada

2. **`getUserReports()`**
   - Get semua laporan user saat ini
   - Returns: List<Report>
   - Sorted by created_at DESC

3. **`getReportById(String reportId)`**
   - Get detail laporan by ID
   - Returns: Report
   - Include attachments dan reviewer info

**Admin Operations:**

4. **`getAllReports({ReportStatus? statusFilter})`**
   - Get semua laporan dengan filter opsional
   - Parameters: statusFilter (opsional)
   - Returns: List<Report>
   - Sorted by created_at DESC

5. **`getPendingReports()`**
   - Shortcut untuk getAllReports dengan filter pending
   - Returns: List<Report>

6. **`markAsInReview(String reportId)`**
   - Update status ke in_review
   - Set reviewed_by ke admin saat ini
   - Returns: void

7. **`resolveReport(String reportId, String adminResponse, String? adminNotes)`**
   - Selesaikan laporan dengan respon
   - Parameters: reportId, adminResponse (required), adminNotes (optional)
   - Returns: void
   - Set status ke resolved, set reviewed_by dan resolved_at

8. **`rejectReport(String reportId, String adminResponse, String? adminNotes)`**
   - Tolak laporan dengan alasan
   - Parameters: reportId, adminResponse (required), adminNotes (optional)
   - Returns: void
   - Set status ke rejected, set reviewed_by

9. **`updatePriority(String reportId, ReportPriority priority)`**
   - Update prioritas laporan
   - Parameters: reportId, priority
   - Returns: void

10. **`getReportStatistics()`**
    - Get statistik dashboard
    - Returns: ReportStatistics
    - Call RPC function get_report_statistics()

**Utility:**

11. **`uploadAttachment(String reportId, Uint8List fileBytes, String fileExtension)`**
    - Upload file lampiran ke storage
    - Returns: String (URL file)
    - Path: `{user_id}/report_{reportId}_{timestamp}.{ext}`

## 🎨 UI Pages

### `AdminReportsPage`

Halaman dashboard admin untuk melihat semua laporan.

**Features:**
- **TabBar dengan 4 tab:**
  - Pending: Laporan menunggu review
  - Review: Laporan sedang direview
  - Selesai: Laporan yang sudah diselesaikan
  - Semua: Semua laporan tanpa filter

- **Statistics Badge:**
  - Setiap tab menampilkan jumlah laporan
  - Update real-time saat data berubah

- **Report Card:**
  - Avatar & nama user
  - Waktu submit (relatif: "2 jam lalu")
  - Status badge dengan warna
  - Kategori chip
  - Subject (bold, max 1 line)
  - Description preview (max 2 line)
  - Priority flag (jika bukan normal)
  - Attachment indicator (jika ada)

- **Actions:**
  - Tap card → Navigate ke detail
  - Pull to refresh
  - Refresh button di AppBar

- **Empty State:**
  - Icon + message sesuai tab aktif
  - Friendly message untuk setiap kondisi

**Navigation:**
- Drawer: DrawerMenu.adminReports (active)
- Route: `/admin/reports`

### `ReportDetailPage`

Halaman detail laporan untuk review admin.

**Sections:**

1. **User Info Card:**
   - Avatar (atau initial)
   - Username
   - Email

2. **Report Info Card:**
   - Category chip
   - Status badge
   - Created date/time
   - Reviewed date/time (jika sudah)
   - Resolved date/time (jika selesai)
   - Reviewer name (jika ada)

3. **Report Content Card:**
   - Subject (bold, 18sp)
   - Description (full text, line height 1.5)

4. **Attachments Card (jika ada):**
   - Grid of thumbnails (100x100)
   - Tap to view fullscreen (InteractiveViewer)

5. **Priority Selector Card (jika belum resolved/rejected):**
   - ChoiceChip untuk 4 priority levels
   - Warna sesuai priority
   - Auto-update saat dipilih

6. **Admin Actions Card (jika pending/in_review):**
   
   **Untuk pending:**
   - Button "Mulai Review" → mark as in_review
   
   **Untuk in_review:**
   - TextField: Respon untuk Pengguna (required)
   - TextField: Catatan Internal (optional, untuk admin saja)
   - Button "Tolak" (red outline) → reject dengan confirm dialog
   - Button "Selesaikan" (green filled) → resolve laporan

7. **Admin Response View (jika resolved/rejected):**
   - Respon yang diberikan admin (grey box)
   - Catatan internal jika ada (orange box dengan border)

**Features:**
- Loading state
- Error handling dengan retry
- Processing state (disable buttons saat proses)
- Confirmation dialog untuk reject
- Auto-reload setelah action
- SnackBar notifications
- Back navigation ke list

**Navigation:**
- Route: `/admin/reports/detail`
- Params: reportId (String)

## 🧭 Navigation

### Drawer Menu

**Enum Update:**
```dart
enum DrawerMenu {
  home, dashboard, produk, notifikasi, inbox, 
  profil, kyc, adminKyc, adminReports
}
```

**Menu Item (Admin Only):**
```dart
if (Session.isAdmin) {
  // ... adminKyc menu
  item(
    menu: DrawerMenu.adminReports,
    label: 'Laporan Pengguna',
    iconAsset: 'assets/images/notif.svg',
  ),
}
```

### Routes

**main.dart routes:**
```dart
routes: {
  // ... existing routes
  '/admin/reports': (context) => const AdminReportsPage(),
}

onGenerateRoute: (settings) {
  if (settings.name == '/admin/reports/detail') {
    final reportId = settings.arguments as String;
    return MaterialPageRoute(
      builder: (context) => ReportDetailPage(reportId: reportId),
    );
  }
  return null;
}
```

**DrawerNavigator:**
```dart
case DrawerMenu.adminReports:
  Navigator.pushNamed(context, '/admin/reports');
  break;
```

## 🚀 Setup Instructions

### 1. Database Setup

```bash
# 1. Login ke Supabase Dashboard
# 2. Buka SQL Editor
# 3. Execute supabase/reports_schema.sql
```

**SQL Script akan:**
- Membuat tabel reports dan report_attachments
- Menambah kolom statistik ke profiles
- Membuat indexes untuk performa
- Setup storage bucket report-attachments
- Apply RLS policies
- Create triggers dan functions

### 2. Test Admin Account

Pastikan akun admin sudah ada (lihat ADMIN_SETUP.md):

```sql
-- Verifikasi admin account
SELECT id, username, email, role FROM profiles WHERE role = 'admin';
```

### 3. Test Database

```sql
-- Test insert laporan
INSERT INTO reports (user_id, subject, description, category)
VALUES (
  '{user_id}',
  'Test Laporan',
  'Ini adalah test laporan untuk sistem baru',
  'other'
);

-- Test statistics function
SELECT get_report_statistics();

-- Test query dengan filters
SELECT * FROM reports WHERE status = 'pending';
SELECT * FROM reports WHERE category = 'product';
```

### 4. Run Application

```bash
flutter pub get
flutter run
```

### 5. Test Flow

**Sebagai User:**
1. Login sebagai peminjam/pemilik
2. (Future: Submit laporan via user UI - belum dibuat)

**Sebagai Admin:**
1. Login sebagai admin via Admin Login
2. Buka drawer → "Laporan Pengguna"
3. Lihat list laporan dengan tabs
4. Tap laporan → Detail page
5. Set priority jika perlu
6. Untuk pending: Klik "Mulai Review"
7. Untuk in_review:
   - Isi respon untuk user
   - Isi catatan internal (optional)
   - Klik "Selesaikan" atau "Tolak"
8. Verifikasi status update di list

## 🔐 Security

### Row Level Security (RLS)

**Aktif untuk:**
- Tabel `reports`
- Tabel `report_attachments`
- Storage bucket `report-attachments`

**Policies:**
1. Users hanya bisa akses laporan mereka sendiri
2. Admin bisa akses semua laporan
3. Users bisa update laporan pending mereka saja
4. Admin bisa update semua laporan
5. Storage isolasi per user folder

### Admin Verification

Semua admin operations di repository menggunakan:
```dart
final adminId = _supabase.auth.currentUser?.id;
if (adminId == null) throw Exception('Admin not authenticated');
```

RLS di database memastikan hanya user dengan `role = 'admin'` yang bisa:
- SELECT semua reports
- UPDATE semua reports
- SELECT semua attachments
- SELECT semua storage files

## 📊 Statistics & Analytics

### Dashboard Metrics

`ReportStatistics` menyediakan:
- **Total Reports**: Semua laporan (tidak termasuk deleted)
- **By Status**: Breakdown pending/in_review/resolved/rejected
- **By Category**: Jumlah per kategori (product/user/transaction/technical/other)

### Profile Statistics

Profiles table tracking:
- `total_reports_submitted`: Jumlah laporan yang dibuat user
- `total_reports_resolved`: Jumlah laporan user yang diselesaikan

Auto-update via triggers saat:
- Laporan baru dibuat
- Laporan diselesaikan

## 🎯 Best Practices

### Untuk Admin:

1. **Prioritas Review:**
   - Urgent → High → Normal → Low
   - Pending lebih dulu dari In Review

2. **Respon yang Baik:**
   - Jelas dan sopan
   - Berikan solusi atau penjelasan
   - Hindari jargon teknis
   - Sertakan timeline jika perlu tindakan lebih lanjut

3. **Catatan Internal:**
   - Dokumentasi temuan
   - Link ke resources terkait
   - Catatan untuk follow-up
   - Koordinasi dengan admin lain

4. **Status Management:**
   - Pending: Belum ditangani
   - In Review: Sedang investigasi/proses
   - Resolved: Masalah selesai atau dijelaskan
   - Rejected: Bukan laporan valid atau duplikat

### Untuk Development:

1. **Error Handling:**
   - Semua repository methods throw Exception
   - UI catch dan tampilkan error dengan friendly message
   - Provide retry mechanism

2. **Loading States:**
   - Show CircularProgressIndicator saat fetch
   - Disable buttons saat processing
   - Use RefreshIndicator untuk pull-to-refresh

3. **Validation:**
   - Required fields: subject, description, category, adminResponse (untuk resolve/reject)
   - Min length checks
   - Confirmation dialogs untuk destructive actions

## 🐛 Troubleshooting

### Database Issues

**Error: Column does not exist**
- Pastikan sudah run reports_schema.sql
- Check kolom profiles sudah ada total_reports_submitted dan total_reports_resolved

**Error: Permission denied**
- Verifikasi RLS policies sudah applied
- Check user role = 'admin' di profiles table
- Pastikan sudah login sebagai admin

**Error: Function does not exist**
- Run function creation dari reports_schema.sql
- Test dengan: `SELECT get_report_statistics();`

### Application Issues

**Admin menu tidak muncul**
- Check Session.isAdmin return true
- Verifikasi login via AdminLoginPage
- Check profiles.role = 'admin' di database

**Reports tidak muncul di dashboard**
- Check ada data di tabel reports
- Verifikasi RLS policies
- Check filter status di tab aktif
- Look for errors di console/SnackBar

**Upload lampiran gagal**
- Verifikasi storage bucket 'report-attachments' exists
- Check storage policies applied
- Pastikan fileBytes bukan null
- Verify file extension valid

### UI Issues

**Navigation tidak jalan**
- Check routes registered di main.dart
- Verify DrawerNavigator case untuk adminReports
- Check arguments passed correctly untuk detail page

**Tabs tidak update count**
- Verify getReportStatistics() return data
- Check _statistics state updated setelah load
- Ensure setState() called

## 🔄 Future Enhancements

### Phase 1: User Reporting UI
- [ ] Page untuk user submit laporan
- [ ] Form dengan kategori dropdown
- [ ] Upload multiple attachments
- [ ] Page untuk user lihat status laporan mereka
- [ ] Notifikasi saat admin response

### Phase 2: Advanced Features
- [ ] In-app messaging antara admin dan user
- [ ] Escalation system untuk urgent reports
- [ ] Auto-assignment ke admin tertentu
- [ ] Report templates untuk common issues
- [ ] Bulk actions (mark multiple as resolved)

### Phase 3: Analytics
- [ ] Report trends dashboard
- [ ] Average resolution time
- [ ] Category distribution charts
- [ ] Admin performance metrics
- [ ] Export reports to CSV/PDF

### Phase 4: Integration
- [ ] Link reports ke bookings
- [ ] Link reports ke products
- [ ] Link reports ke conversations
- [ ] Auto-create reports dari failed transactions
- [ ] Integration dengan review system

## 📝 Files Modified/Created

### New Files:
- `lib/models/report.dart` - Report model dengan enums
- `lib/repositories/report_repository.dart` - Repository untuk operasi database
- `lib/pages/admin_reports_page.dart` - Dashboard admin laporan
- `lib/pages/report_detail_page.dart` - Detail & review page
- `supabase/reports_schema.sql` - Database schema lengkap
- `REPORTS_SYSTEM_DOCUMENTATION.md` - Dokumentasi ini

### Modified Files:
- `lib/widgets/app_drawer.dart` - Add DrawerMenu.adminReports dan menu item
- `lib/utils/drawer_navigator.dart` - Add routing untuk adminReports
- `lib/main.dart` - Add routes untuk admin reports pages

## 🎓 Learning Resources

### Supabase Concepts:
- Row Level Security (RLS)
- Foreign Keys & Relations
- Storage with RLS
- Postgres Functions & Triggers
- RPC (Remote Procedure Calls)

### Flutter Patterns:
- Repository Pattern
- Model-View separation
- StatefulWidget lifecycle
- TabController usage
- onGenerateRoute for dynamic routes

## ✅ Verification Checklist

- [ ] Database schema executed successfully
- [ ] All tables created (reports, report_attachments)
- [ ] Storage bucket created (report-attachments)
- [ ] RLS policies applied and working
- [ ] Triggers and functions working
- [ ] Admin account exists and verified
- [ ] Models compile without errors
- [ ] Repository compiles without errors
- [ ] UI pages compile without errors
- [ ] Navigation working (drawer → dashboard → detail)
- [ ] Can view reports list with tabs
- [ ] Can filter by status
- [ ] Can view report detail
- [ ] Can update priority
- [ ] Can mark as in review
- [ ] Can resolve with response
- [ ] Can reject with reason
- [ ] Statistics showing correctly
- [ ] Empty states working
- [ ] Error handling working
- [ ] Loading states showing properly

---

**System Status:** ✅ Completed & Ready for Testing

**Last Updated:** November 20, 2025

**Version:** 1.0.0
