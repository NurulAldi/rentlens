# Fitur Booking Produk - RentLens

## Ringkasan Implementasi

Saya telah berhasil mengimplementasikan alur booking produk lengkap yang terdiri dari beberapa halaman dan fitur baru. Berikut adalah detail implementasinya:

## 📁 File Baru yang Dibuat

### 1. **Models**
- `lib/models/booking.dart` - Model untuk data booking rental dengan status (pending, approved, rejected, completed, cancelled)

### 2. **Providers**
- `lib/providers/booking_provider.dart` - State management untuk mengelola booking, termasuk approve/reject pengajuan

### 3. **Pages - Peminjam**
- `lib/peminjam/booking_page.dart` - Halaman form booking dengan semua detail
- `lib/peminjam/booking_success_page.dart` - Halaman konfirmasi sukses (auto redirect ke home setelah 3 detik)

### 4. **Pages - Pemilik**
- `lib/pemilik/rental_requests_page.dart` - Halaman daftar pengajuan rental untuk setiap produk
- `lib/pemilik/renter_profile_page.dart` - Halaman profil calon peminjam

## 🎨 Fitur yang Diimplementasikan

### Untuk Peminjam:

#### 1. **Halaman Booking** (`booking_page.dart`)
Diakses dari tombol "Rental" di halaman detail produk.

**Struktur Halaman:**
- **AppBar** dengan tombol back
- **Body** dengan `SingleChildScrollView` yang berisi:

  **a. Card Informasi Pemilik**
  - Foto profil pemilik
  - Nama pemilik
  - Kontak WhatsApp (dummy: WA : 081282304058)

  **b. Card Detail Produk & Durasi**
  - Gambar produk
  - Nama produk dan harga per hari
  - Jumlah hari rental (x{jumlah_hari})
  - Input tanggal "Dari" dengan icon kalender (calendar.svg)
  - Input tanggal "Sampai" dengan icon kalender
  - Kalender popup menggunakan `showDatePicker`
  - Default: hari ini s/d hari ini (1 hari)
  - Validasi: tanggal selesai tidak boleh sebelum tanggal mulai
  - Auto calculate total harga berdasarkan durasi

  **c. Card Metode Pembayaran**
  - Radio button dengan logo untuk:
    - Dana (dana.png)
    - Gopay (gopay.png)
    - Ovo (ovo.png)
    - Cash (icon payments)

  **d. Card Metode Pengambilan**
  - Radio button dengan icon untuk:
    - Ambil langsung di lokasi pemilik (lokasipemilik.svg)
    - Dikirim ke alamat saya (alamatsaya.svg)

  **e. Card Rincian Pembayaran**
  - Subtotal Pesanan (harga × durasi)
  - Biaya Layanan (Rp 10,000)
  - Total Bayar (subtotal + biaya layanan)

- **Bottom Navigation Bar** tetap di bawah:
  - Total harga di kiri
  - Tombol "Konfirmasi" berwarna ungu (#5C62F6) di kanan

**Dialog Konfirmasi:**
Saat tombol "Konfirmasi" ditekan:
- Muncul dialog "Apakah Anda Yakin?"
- Pesan: "Pastikan anda sudah memilih dengan benar!"
- Tombol "Tidak" dan "Konfirmasi"
- Setelah konfirmasi → navigate ke halaman sukses

#### 2. **Halaman Konfirmasi Sukses** (`booking_success_page.dart`)
- Icon check besar dalam lingkaran hijau
- Text "Pengajuan rental berhasil!"
- Subtext "Silakan tunggu konfirmasi dari pemilik"
- **Auto redirect** ke halaman utama setelah 3 detik

### Untuk Pemilik:

#### 3. **Icon Notifikasi di Halaman Produk** (Update `produk_page.dart`)
Setiap card produk sekarang memiliki:
- **Icon notifikasi** (notif.svg) untuk melihat pengajuan rental
- **Badge merah** dengan angka jika ada pengajuan pending
- Warna icon:
  - Ungu (#5C62F6) jika ada pengajuan
  - Abu-abu (Colors.black54) jika tidak ada
- Tooltip "Lihat pengajuan rental"

#### 4. **Halaman Daftar Pengajuan Rental** (`rental_requests_page.dart`)
Menampilkan semua calon peminjam yang mengajukan rental produk tertentu.

**Struktur:**
- AppBar dengan judul "Pengajuan Rental"
- List card vertikal (mirip card produk)
- Setiap card menampilkan:
  - **Header:**
    - Foto profil calon peminjam
    - Nama peminjam
    - Text "Mengajukan rental"
    - Icon chevron_right untuk navigate ke profil

  - **Detail Rental:**
    - Icon kalender + tanggal mulai-selesai (jumlah hari)
    - Icon payment + metode pembayaran
    - Icon local_shipping + metode pengambilan
    - Total harga dengan format "Rp {total}"

  - **Tombol Aksi:**
    - Tombol "Tolak" (merah, outline)
    - Tombol "Terima" (ungu #5C62F6, filled)

**Fungsi Tombol:**
- **Terima:** 
  - Mengubah status booking menjadi "approved"
  - Produk menjadi "booked" (pindah ke section "Produk Dibooking")
  - Otomatis menolak pengajuan lain untuk produk yang sama
  - Snackbar hijau: "Pengajuan rental dari {nama} diterima"

- **Tolak:**
  - Mengubah status booking menjadi "rejected"
  - Produk tetap tersedia untuk pengajuan lain
  - Snackbar merah: "Pengajuan rental dari {nama} ditolak"

**Empty State:**
- Gambar no_notif.png
- Text "Belum ada pengajuan rental"

#### 5. **Halaman Profil Calon Peminjam** (`renter_profile_page.dart`)
Diakses dengan menekan card pengajuan rental.

**Konten:**
- **Card Profil:**
  - Foto profil besar (CircleAvatar radius 50)
  - Nama peminjam
  - Badge "Akun Terverifikasi" (icon verified biru)

- **Card Detail Pengajuan Rental:**
  - Icon + Label + Value untuk:
    - Durasi rental (tanggal + jumlah hari)
    - Metode pembayaran
    - Metode pengambilan
    - Total pembayaran

- **Card Produk yang Diajukan:**
  - Gambar produk kecil
  - Nama produk
  - Harga per hari

## 🔧 Update File yang Sudah Ada

### 1. **models/session.dart**
- Tambah getter `profileImage` untuk mengambil foto profil user

### 2. **pages/product_detail_page.dart**
- Import `booking_page.dart`
- Update tombol "Rental" untuk navigate ke `BookingPage`

### 3. **main.dart**
- Tambah `BookingProvider` ke MultiProvider

### 4. **pemilik/produk_page.dart**
- Import `rental_requests_page.dart` dan `booking_provider.dart`
- Update `_ProdukList` widget dengan:
  - Parameter `onViewRequests`
  - Wrap dengan `Consumer<BookingProvider>`
  - Tambah Stack dengan icon notifikasi + badge
  - Badge merah muncul jika ada pending bookings

## 📊 State Management

### BookingProvider
**Methods:**
- `addBooking(Booking)` - Tambah booking baru
- `approveBooking(String id)` - Approve dan reject booking lain untuk produk sama
- `rejectBooking(String id)` - Tolak booking
- `getPendingBookingsForProduct(String productId)` - Get pending bookings
- `getApprovedBookingForProduct(String productId)` - Check apakah produk sedang dipinjam

### Booking Model
**Fields:**
- Product info (id, name, image, price)
- Owner info (id, name, image, contact)
- Renter info (id, name, image)
- Dates (startDate, endDate)
- Payment & delivery methods
- Prices (subtotal, serviceFee, totalPrice)
- Status (enum: pending, approved, rejected, completed, cancelled)

**Computed:**
- `rentalDays` - Menghitung jumlah hari rental

## 🎯 Alur Lengkap

### Alur Peminjam:
1. Browse produk di HomePage
2. Klik produk → ProductDetailPage
3. Klik tombol "Rental" → BookingPage
4. Isi form:
   - Pilih tanggal mulai & selesai (kalender popup)
   - Pilih metode pembayaran (Dana/Gopay/Ovo/Cash)
   - Pilih metode pengambilan (Ambil/Kirim)
5. Review rincian pembayaran
6. Klik "Konfirmasi" → Dialog konfirmasi
7. Konfirmasi di dialog → BookingSuccessPage
8. Auto redirect ke home setelah 3 detik

### Alur Pemilik:
1. Lihat produk di ProdukPage
2. Icon notifikasi menunjukkan ada pengajuan (badge merah)
3. Klik icon notifikasi → RentalRequestsPage
4. Lihat list calon peminjam
5. Opsi:
   - Klik card → RenterProfilePage (lihat detail profil & pengajuan)
   - Klik "Terima" → Booking approved, produk jadi booked
   - Klik "Tolak" → Booking rejected

### Efek Approve:
- Status booking → approved
- Produk.isBooked → true
- Produk pindah ke section "Produk Dibooking"
- Pengajuan lain untuk produk yang sama → auto rejected
- Produk tidak bisa diajukan lagi sampai rental selesai

## 🎨 Design Details

### Colors:
- Primary: #5C62F6 (Ungu)
- Success: #4CAF50 (Hijau)
- Error: Red
- Warning: #EA7A00 (Orange)
- Background: Colors.grey[100]
- Cards: Colors.white

### Icons:
- ✅ calendar.svg - Input tanggal
- ✅ dana.png - Dana payment
- ✅ gopay.png - Gopay payment
- ✅ ovo.png - Ovo payment
- ✅ Icons.payments - Cash payment (Flutter icon)
- ✅ lokasipemilik.svg - Pickup location
- ✅ alamatsaya.svg - Delivery address
- ✅ notif.svg - Notification bell
- ✅ back_button.svg - Back navigation
- ✅ no_notif.png - Empty state

### Typography:
- Titles: FontWeight.w600-w700, fontSize 16-20
- Body: fontSize 14-15
- Labels: fontSize 13-14, Colors.black54

### Spacing:
- Card padding: 16px
- Card margin: 12px
- Section spacing: 16-20px
- Border radius: 8-12px

## 🧪 Testing Checklist

### Peminjam:
- [ ] Tombol "Rental" di detail produk berfungsi
- [ ] Kalender popup muncul saat klik input tanggal
- [ ] Validasi tanggal bekerja (tanggal selesai >= tanggal mulai)
- [ ] Total harga terupdate otomatis saat ubah durasi
- [ ] Radio button payment method bisa dipilih
- [ ] Radio button delivery method bisa dipilih
- [ ] Dialog konfirmasi muncul saat klik "Konfirmasi"
- [ ] Navigate ke success page setelah konfirmasi
- [ ] Auto redirect ke home setelah 3 detik

### Pemilik:
- [ ] Icon notifikasi muncul di setiap card produk
- [ ] Badge merah muncul jika ada pengajuan pending
- [ ] Klik icon notifikasi navigate ke RentalRequestsPage
- [ ] List pengajuan ditampilkan dengan benar
- [ ] Klik card pengajuan navigate ke RenterProfilePage
- [ ] Tombol "Terima" mengubah status dan pindah produk ke "Dibooking"
- [ ] Tombol "Tolak" mengubah status pengajuan
- [ ] Snackbar muncul setelah approve/reject
- [ ] Pengajuan lain auto-rejected saat satu diapprove

## 📝 Notes

1. **Dummy Data:**
   - Kontak pemilik: "WA : 081282304058"
   - Foto pemilik: assets/images/profile_image.png
   - Biaya layanan: Rp 10,000 (fixed)

2. **Auto Calculations:**
   - Rental days = (endDate - startDate).inDays + 1
   - Subtotal = pricePerDay × rentalDays
   - Total = subtotal + serviceFee

3. **Business Logic:**
   - Satu produk hanya bisa diapprove untuk satu peminjam
   - Setelah approved, produk status menjadi "booked"
   - Produk booked tidak bisa dibooking lagi
   - Pemilik bisa lihat pengajuan untuk produk booked

4. **Future Enhancements:**
   - Integration dengan Supabase untuk persist bookings
   - Real-time notifications untuk pemilik
   - Payment gateway integration
   - Chat antara pemilik dan peminjam
   - Rating & review setelah rental selesai
   - History rental untuk peminjam

## 🚀 Cara Test

1. Run aplikasi: `flutter run`
2. Login sebagai **Peminjam**
3. Browse produk di home page
4. Klik salah satu produk
5. Klik tombol "Rental"
6. Isi form booking dan konfirmasi
7. Tunggu 3 detik untuk auto redirect

8. Logout dan login sebagai **Pemilik**
9. Buka halaman Produk
10. Lihat badge notifikasi di produk yang ada pengajuan
11. Klik icon notifikasi
12. Terima atau tolak pengajuan
13. Cek produk pindah ke "Produk Dibooking" jika approved

## ✨ Summary

Implementasi lengkap sistem booking dengan:
- ✅ 2 halaman baru untuk peminjam (booking + success)
- ✅ 2 halaman baru untuk pemilik (requests list + renter profile)
- ✅ State management dengan BookingProvider
- ✅ Model Booking dengan status management
- ✅ UI/UX sesuai design requirements
- ✅ Validasi form dan business logic
- ✅ Auto calculations dan updates
- ✅ Badge notifications untuk pemilik
- ✅ Responsive dan user-friendly

Semua file sudah dibuat dan terintegrasi dengan baik. Tidak ada compile error. Siap untuk testing! 🎉
