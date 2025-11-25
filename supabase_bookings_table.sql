-- SQL script untuk membuat tabel bookings di Supabase
-- Jalankan script ini di Supabase SQL Editor

CREATE TABLE IF NOT EXISTS bookings (
  id TEXT PRIMARY KEY,
  product_id TEXT NOT NULL,
  owner_id TEXT NOT NULL,
  owner_name TEXT NOT NULL,
  owner_contact TEXT DEFAULT NULL,
  renter_id TEXT NOT NULL,
  renter_name TEXT NOT NULL,
  renter_image TEXT,
  start_date TIMESTAMP NOT NULL,
  end_date TIMESTAMP NOT NULL,
  payment_method TEXT NOT NULL,
  delivery_method TEXT NOT NULL,
  subtotal NUMERIC NOT NULL,
  service_fee NUMERIC NOT NULL,
  total_price NUMERIC NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- Index untuk query yang sering digunakan
CREATE INDEX IF NOT EXISTS idx_bookings_product_id ON bookings(product_id);
CREATE INDEX IF NOT EXISTS idx_bookings_owner_id ON bookings(owner_id);
CREATE INDEX IF NOT EXISTS idx_bookings_renter_id ON bookings(renter_id);
CREATE INDEX IF NOT EXISTS idx_bookings_status ON bookings(status);

-- Enable Row Level Security
ALTER TABLE bookings ENABLE ROW LEVEL SECURITY;

-- Policy: Pemilik bisa melihat semua booking untuk produknya
CREATE POLICY "Pemilik can view bookings for their products"
ON bookings FOR SELECT
USING (owner_id = auth.uid()::text);

-- Policy: Peminjam bisa melihat booking mereka sendiri
CREATE POLICY "Renter can view their own bookings"
ON bookings FOR SELECT
USING (renter_id = auth.uid()::text);

-- Policy: Peminjam bisa membuat booking
CREATE POLICY "Renter can create bookings"
ON bookings FOR INSERT
WITH CHECK (renter_id = auth.uid()::text);

-- Policy: Pemilik bisa update status booking produknya
CREATE POLICY "Owner can update booking status"
ON bookings FOR UPDATE
USING (owner_id = auth.uid()::text);

-- Trigger untuk update updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_bookings_updated_at
BEFORE UPDATE ON bookings
FOR EACH ROW
EXECUTE FUNCTION update_updated_at_column();
