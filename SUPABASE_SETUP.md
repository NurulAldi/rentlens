# Setup Supabase untuk RentLens

## Cara Membuat Tabel Bookings

Untuk menyimpan data booking ke Supabase, Anda perlu membuat tabel `bookings`. Ikuti langkah-langkah berikut:

### 1. Buka Supabase Dashboard
- Login ke https://supabase.com
- Pilih project RentLens Anda

### 2. Jalankan SQL Script
- Klik menu **SQL Editor** di sidebar kiri
- Klik tombol **New query**
- Copy seluruh isi file `supabase_bookings_table.sql`
- Paste ke SQL Editor
- Klik tombol **Run** untuk menjalankan script

### 3. Verifikasi Tabel Berhasil Dibuat
- Klik menu **Table Editor** di sidebar kiri
- Cari tabel bernama **bookings**
- Pastikan tabel memiliki kolom-kolom berikut:
  - id (TEXT, PRIMARY KEY)
  - product_id (TEXT) - Foreign key ke tabel products
  - owner_id (TEXT)
  - owner_name (TEXT)
  - owner_contact (TEXT, DEFAULT NULL)
  - renter_id (TEXT)
  - renter_name (TEXT)
  - renter_image (TEXT)
  - start_date (TIMESTAMP)
  - end_date (TIMESTAMP)
  - payment_method (TEXT)
  - delivery_method (TEXT)
  - subtotal (NUMERIC)
  - service_fee (NUMERIC)
  - total_price (NUMERIC)
  - status (TEXT)
  - created_at (TIMESTAMP)
  - updated_at (TIMESTAMP)

**Catatan:** Detail produk (nama, gambar, harga) diambil dari tabel `products` via JOIN, tidak disimpan duplikat di tabel `bookings`.

## Fitur Row Level Security (RLS)

Tabel bookings sudah dilengkapi dengan Row Level Security untuk keamanan data:

### Policy untuk Pemilik:
- ✅ Pemilik bisa **melihat** semua booking untuk produk mereka
- ✅ Pemilik bisa **mengupdate** status booking (approve, reject, complete)

### Policy untuk Peminjam:
- ✅ Peminjam bisa **melihat** booking mereka sendiri
- ✅ Peminjam bisa **membuat** booking baru

### Policy untuk Keamanan:
- ❌ User tidak bisa melihat booking user lain
- ❌ User tidak bisa mengubah booking yang bukan milik mereka
- ❌ Peminjam tidak bisa mengubah status booking

## Cara Kerja Persistent Booking

Sebelumnya, data booking hanya disimpan di memori aplikasi (List `_bookings`). Ketika user logout atau aplikasi di-restart, data booking hilang.

### Masalah Lama:
```dart
// ❌ Data hanya di memory
class BookingProvider {
  final List<Booking> _bookings = []; // Hilang saat logout!
  
  void addBooking(Booking booking) {
    _bookings.add(booking); // Tidak tersimpan ke database
  }
}
```

### Solusi Baru:
```dart
// ✅ Data disimpan ke Supabase dengan normalisasi database
class BookingProvider {
  Future<void> addBooking(Booking booking) async {
    // Hanya simpan data minimal (product_id saja, bukan nama/gambar)
    await _supabase.from('bookings').insert(booking.toJson());
    _bookings.add(booking);
  }
  
  Future<void> loadBookings() async {
    // JOIN dengan tabel products untuk dapat detail produk
    final response = await _supabase
      .from('bookings')
      .select('*, products:product_id(name, image, price)');
    
    _bookings.clear();
    for (var json in response) {
      _bookings.add(Booking.fromJson(json));
    }
  }
}
```

**Keuntungan normalisasi database:**
- ✅ Tidak ada duplikasi data produk
- ✅ Jika harga/nama produk berubah, otomatis update
- ✅ Database lebih efisien dan konsisten

### Flow Booking Sekarang:
1. **Peminjam membuat booking** → Data disimpan ke Supabase
2. **User logout** → Data tetap ada di Supabase
3. **User login lagi** → `loadBookings()` dipanggil otomatis
4. **Produk tetap "booked"** → Status restored dari database ✅

## Testing

Untuk memastikan persistent booking berfungsi:

1. **Login sebagai Peminjam**
2. **Rental produk** dan pastikan berhasil
3. **Logout**
4. **Login lagi sebagai Peminjam**
5. **Cek halaman "Rental Saya"** → Booking masih ada ✅
6. **Login sebagai Pemilik**
7. **Cek produk yang di-rental** → Status masih "Dirental" ✅

Jika semua langkah di atas berhasil, artinya persistent booking sudah bekerja dengan baik!

## Troubleshooting

### Error: "relation bookings does not exist"
**Solusi:** Jalankan SQL script `supabase_bookings_table.sql` di Supabase SQL Editor

### Error: "Row Level Security policy violation"
**Solusi:** Pastikan user sudah login dengan auth yang benar. Cek di Supabase Dashboard > Authentication > Users

### Booking tidak muncul setelah login
**Solusi:** 
1. Cek di Supabase Table Editor apakah data booking ada
2. Pastikan `owner_id` atau `renter_id` sama dengan User ID di Authentication
3. Check console log untuk error message

### Produk masih "Dirental" padahal sudah diselesaikan
**Solusi:**
1. Cek status booking di tabel `bookings` (harus "completed")
2. Pastikan `markProductAsAvailable()` dipanggil setelah `completeBooking()`
