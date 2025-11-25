# Fitur Verifikasi Identitas (KYC) - RentLens

## Overview
Sistem KYC (Know Your Customer) untuk verifikasi identitas peminjam dan pemilik, dengan review manual oleh admin. Admin adalah akun khusus yang tidak dapat dibuat melalui aplikasi seperti role lainnya.

## Komponen Sistem

### 1. Database Schema
**File:** `supabase/kyc_schema.sql`

**Tabel: `kyc_submissions`**
- `id` - UUID primary key
- `user_id` - Reference ke auth.users (CASCADE DELETE)
- `username`, `email`, `user_role` - Info user
- `ktp_image_url`, `selfie_image_url` - URL foto identitas
- `full_name`, `ktp_number`, `address` - Data KTP
- `status` - 'pending', 'approved', 'rejected'
- `rejection_reason` - Alasan penolakan (jika ditolak)
- `submitted_at`, `reviewed_at`, `reviewed_by` - Timestamp dan reviewer

**Update tabel `profiles`**
- `kyc_status` - 'unverified', 'pending', 'verified', 'rejected'
- `kyc_submitted_at` - Waktu pengajuan KYC

**Storage Bucket: `kyc-documents`**
- Menyimpan foto KTP dan selfie
- Private access (hanya user sendiri dan admin)
- Struktur: `{user_id}/ktp_{timestamp}.jpg` dan `{user_id}/selfie_{timestamp}.jpg`

**RLS Policies:**
- User dapat view/insert/update submission sendiri
- Admin dapat view/update semua submissions
- Admin dapat view semua KYC documents

**Triggers:**
- `kyc_submission_created` - Auto update profile.kyc_status = 'pending' saat submit
- `kyc_submission_reviewed` - Auto update profile.kyc_status = 'verified'/'rejected' saat review

### 2. Models

**File:** `lib/models/kyc_submission.dart`
```dart
class KycSubmission {
  final String id, userId, username, email, userRole;
  final String ktpImageUrl, selfieImageUrl;
  final String fullName, ktpNumber, address;
  final String status; // pending/approved/rejected
  final String? rejectionReason;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  
  bool get isPending, isApproved, isRejected;
}
```

**Update:** `lib/models/session.dart`
- Added `UserRole.admin` enum
- Added `static bool get isAdmin`

### 3. Repository

**File:** `lib/repositories/kyc_repository.dart`

**User Operations:**
- `submitKyc()` - Upload foto, create submission
- `getUserKycSubmission()` - Get status KYC user
- `isUserVerified()` - Check if user verified

**Admin Operations:**
- `getPendingSubmissions()` - List pending submissions
- `getAllSubmissions()` - List all with optional filter
- `approveKyc()` - Approve submission
- `rejectKyc()` - Reject with reason
- `getKycStatistics()` - Get counts (pending/approved/rejected)

### 4. UI Pages

#### User Pages

**`lib/pages/kyc_status_page.dart`**
- Tampilan status verifikasi user
- Jika belum submit: info benefits + button "Ajukan Verifikasi"
- Jika sudah submit: status card (pending/approved/rejected)
- Jika rejected: tampilkan alasan + button "Ajukan Ulang"
- Detail pengajuan (nama, KTP, alamat, tanggal)

**`lib/pages/kyc_submit_page.dart`**
- Form pengajuan KYC
- Input: Nama Lengkap, Nomor KTP (16 digit), Alamat
- Upload foto KTP (dari galeri/kamera)
- Upload foto selfie dengan KTP (dari galeri/kamera)
- Validasi lengkap sebelum submit
- Upload ke Supabase Storage + create submission

#### Admin Pages

**`lib/pages/admin_kyc_page.dart`**
- Dashboard review KYC (admin only)
- Tab filter: Pending, Approved, Rejected, All
- Statistics badge di setiap tab
- Card submission: avatar, nama, username, KTP number, role, status
- Jika rejected: tampilkan alasan penolakan
- Tap card untuk detail dan review

**`lib/pages/kyc_detail_page.dart`**
- Detail lengkap submission untuk review
- User info dengan avatar
- Status badge (pending/approved/rejected)
- Data lengkap: nama, KTP, alamat, timestamps
- View foto KTP dan selfie (tap untuk zoom)
- Action buttons (hanya untuk pending):
  - **Reject** - Popup input alasan penolakan
  - **Approve** - Confirmation dialog

**`lib/pages/admin_login_page.dart`**
- Login khusus admin
- Validasi role = 'admin' setelah auth
- Jika bukan admin, auto logout
- Warning: "Hanya untuk administrator sistem"
- Link kembali ke login pengguna

### 5. Navigation Integration

**Updated Files:**
- `lib/widgets/app_drawer.dart` - Added DrawerMenu.kyc dan DrawerMenu.adminKyc
- `lib/utils/drawer_navigator.dart` - Added routing for KYC pages
- `lib/main.dart` - Added routes:
  - `/kyc/status` → KycStatusPage
  - `/admin/kyc` → AdminKycPage
  - `/admin/login` → AdminLoginPage
- `lib/login_page.dart` - Added "Admin Login" button

**Menu Visibility:**
- "Verifikasi KYC" - Tampil untuk peminjam dan pemilik (NOT admin)
- "Review KYC" - Tampil HANYA untuk admin

## Setup dan Instalasi

### 1. Database Setup
```sql
-- Run SQL script
psql -h your-supabase-host -U postgres -d postgres -f supabase/kyc_schema.sql

-- OR via Supabase Dashboard
-- SQL Editor → paste content → Run
```

### 2. Create Admin Account (Manual)
**Admin TIDAK bisa dibuat via aplikasi!**

Cara 1 - Via Supabase Dashboard:
```
1. Authentication → Users → Invite User
2. Email: admin@rentlens.com (atau email lain)
3. Set password
4. SQL Editor:
   UPDATE profiles 
   SET role = 'admin' 
   WHERE user_id = '{user_id_from_auth}';
```

Cara 2 - Via SQL:
```sql
-- Create auth user (ganti dengan kredensial yang diinginkan)
INSERT INTO auth.users (email, encrypted_password, email_confirmed_at)
VALUES ('admin@rentlens.com', crypt('AdminPassword123', gen_salt('bf')), NOW());

-- Create profile with admin role
INSERT INTO profiles (user_id, username, email, role, bio)
VALUES (
  (SELECT id FROM auth.users WHERE email = 'admin@rentlens.com'),
  'admin',
  'admin@rentlens.com',
  'admin',
  'System Administrator'
);
```

### 3. Testing Flow

**User Flow (Peminjam/Pemilik):**
1. Login sebagai peminjam/pemilik
2. Buka drawer → "Verifikasi KYC"
3. Tap "Ajukan Verifikasi"
4. Isi form: nama, KTP, alamat
5. Upload foto KTP dan selfie
6. Submit
7. Status berubah ke "Menunggu Review"

**Admin Flow:**
1. Buka Login Page → Tap "Admin Login"
2. Login dengan kredensial admin
3. Otomatis redirect ke Admin KYC Dashboard
4. Lihat tab "Pending" untuk submissions baru
5. Tap card untuk detail
6. Review foto KTP dan selfie (tap untuk zoom)
7. Approve atau Reject (dengan alasan)

**User Check Status:**
1. Buka "Verifikasi KYC" lagi
2. Lihat status: Approved (dengan badge ✅) atau Rejected (dengan alasan)
3. Jika rejected, bisa "Ajukan Ulang"

## Security Considerations

### 1. Admin Role Protection
- Admin role HANYA bisa dibuat manual via database
- Tidak ada endpoint register admin di aplikasi
- AdminLoginPage validates role after auth
- Auto logout jika login bukan admin

### 2. Storage Security
- Bucket `kyc-documents` private (public = false)
- RLS policies:
  - User hanya bisa upload/view dokumen sendiri
  - Admin bisa view semua dokumen
  - Format path: `{user_id}/ktp_*.jpg` dan `{user_id}/selfie_*.jpg`

### 3. Data Protection
- Unique constraint pada `kyc_submissions.user_id` (1 submission per user)
- User hanya bisa update submission yang masih pending
- Foto KTP dan data sensitif hanya accessible oleh user dan admin

### 4. Validation
- KTP number: 16 digit numeric only
- Image upload: max 1920x1920, quality 85%, JPEG
- Form validation: nama min 3 char, alamat min 10 char
- Admin reason required saat reject

## Best Practices

### 1. Image Handling
- Upload ke Storage SEBELUM create submission
- Generate unique filename dengan timestamp
- Compress image sebelum upload (max 1920px, quality 85%)
- Handle upload errors dengan proper error messages

### 2. Status Management
- Status hanya berubah via trigger (approved/rejected)
- Profile.kyc_status otomatis sync dengan submission status
- Pending submission bisa di-update (resubmit)
- Approved/rejected submission read-only

### 3. UI/UX
- Pull-to-refresh untuk update status
- Loading indicators saat upload
- Image preview sebelum submit
- Zoom functionality untuk review foto
- Clear rejection reasons
- Confirmation dialogs untuk approve/reject

### 4. Admin Management
- Gunakan email khusus untuk admin (@company.com)
- Strong password policy
- Audit log via `reviewed_by` field
- Regular review of pending submissions

## Troubleshooting

### Issue: "Akses ditolak" saat admin login
**Solution:** Check profile role di database:
```sql
SELECT user_id, username, email, role 
FROM profiles 
WHERE email = 'admin@rentlens.com';
```
Pastikan `role = 'admin'`

### Issue: Upload foto gagal
**Solution:** 
1. Check storage bucket `kyc-documents` exists
2. Check RLS policies enabled
3. Check file size < 10MB
4. Check network connection

### Issue: Status tidak update setelah approve
**Solution:**
1. Check trigger `kyc_submission_reviewed` exists
2. Check function `update_profile_kyc_status()` exists
3. Manual update jika perlu:
```sql
UPDATE profiles 
SET kyc_status = 'verified' 
WHERE user_id = '{user_id}';
```

### Issue: Admin tidak bisa lihat foto KYC
**Solution:** Check storage policy:
```sql
-- Should exist
SELECT * FROM storage.policies 
WHERE bucket_id = 'kyc-documents' 
AND name = 'Admins can view all KYC documents';
```

## Future Enhancements

1. **Automated Verification**
   - OCR untuk extract data KTP
   - Face matching antara KTP dan selfie
   - Address verification via API

2. **Notification System**
   - Email/push notif saat submit
   - Email/push notif saat approved/rejected
   - Reminder untuk pending submissions

3. **Analytics Dashboard**
   - Approval rate statistics
   - Average review time
   - Rejection reasons breakdown
   - Admin performance metrics

4. **Bulk Operations**
   - Bulk approve multiple submissions
   - Export submissions to CSV
   - Batch notifications

5. **Document Management**
   - Multiple document types (SIM, Passport)
   - Document expiration tracking
   - Re-verification requirements

## API Reference

### KycRepository Methods

```dart
// User Operations
Future<KycSubmission> submitKyc({
  required String fullName,
  required String ktpNumber,
  required String address,
  required File ktpImage,
  required File selfieImage,
})

Future<KycSubmission?> getUserKycSubmission()

Future<bool> isUserVerified()

// Admin Operations
Future<List<KycSubmission>> getPendingSubmissions()

Future<List<KycSubmission>> getAllSubmissions({String? statusFilter})

Future<void> approveKyc(String submissionId, String adminUsername)

Future<void> rejectKyc(String submissionId, String adminUsername, String reason)

Future<Map<String, int>> getKycStatistics()
```

## Changelog

**v1.0.0 - Initial Implementation**
- KYC submission form with photo upload
- Admin review dashboard with approve/reject
- Auto status sync with triggers
- Storage bucket with RLS policies
- Admin login with role validation
- Status page for users
- Integration with app drawer and navigation
