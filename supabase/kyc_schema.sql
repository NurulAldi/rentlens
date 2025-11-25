-- KYC Submissions Table
CREATE TABLE IF NOT EXISTS kyc_submissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT NOT NULL,
  email TEXT NOT NULL,
  user_role TEXT NOT NULL CHECK (user_role IN ('Peminjam', 'Pemilik')),
  ktp_image_url TEXT NOT NULL,
  selfie_image_url TEXT NOT NULL,
  full_name TEXT NOT NULL,
  ktp_number TEXT NOT NULL,
  address TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  rejection_reason TEXT,
  submitted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  reviewed_at TIMESTAMPTZ,
  reviewed_by TEXT,
  UNIQUE(user_id)
);

-- Add verification status to profiles table
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS kyc_status TEXT DEFAULT 'unverified' CHECK (kyc_status IN ('unverified', 'pending', 'verified', 'rejected'));
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS kyc_submitted_at TIMESTAMPTZ;

-- Indexes for performance
CREATE INDEX IF NOT EXISTS idx_kyc_submissions_user_id ON kyc_submissions(user_id);
CREATE INDEX IF NOT EXISTS idx_kyc_submissions_status ON kyc_submissions(status);
CREATE INDEX IF NOT EXISTS idx_kyc_submissions_submitted_at ON kyc_submissions(submitted_at DESC);
CREATE INDEX IF NOT EXISTS idx_profiles_kyc_status ON profiles(kyc_status);

-- RLS Policies for kyc_submissions

-- Enable RLS
ALTER TABLE kyc_submissions ENABLE ROW LEVEL SECURITY;

-- Users can view their own KYC submission
CREATE POLICY "Users can view own KYC submission"
  ON kyc_submissions FOR SELECT
  USING (auth.uid() = user_id);

-- Users can insert their own KYC submission (once)
CREATE POLICY "Users can insert own KYC submission"
  ON kyc_submissions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Users can update their own pending KYC submission
CREATE POLICY "Users can update own pending KYC"
  ON kyc_submissions FOR UPDATE
  USING (auth.uid() = user_id AND status = 'pending')
  WITH CHECK (auth.uid() = user_id AND status = 'pending');

-- Admin users can view all KYC submissions
-- Note: Admin check would be done via custom claim or separate admin table
-- For now, we'll use a simple check on email domain or specific user
CREATE POLICY "Admins can view all KYC submissions"
  ON kyc_submissions FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Admin users can update any KYC submission (approve/reject)
CREATE POLICY "Admins can update KYC submissions"
  ON kyc_submissions FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Storage bucket for KYC documents
INSERT INTO storage.buckets (id, name, public) 
VALUES ('kyc-documents', 'kyc-documents', false)
ON CONFLICT (id) DO NOTHING;

-- Storage policies for KYC documents
CREATE POLICY "Users can upload own KYC documents"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'kyc-documents' AND
    auth.uid()::text = (storage.foldername(name))[1]
  );

CREATE POLICY "Users can view own KYC documents"
  ON storage.objects FOR SELECT
  USING (
    bucket_id = 'kyc-documents' AND
    auth.uid()::text = (storage.foldername(name))[1]
  );

CREATE POLICY "Admins can view all KYC documents"
  ON storage.objects FOR SELECT
  USING (
    bucket_id = 'kyc-documents' AND
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Function to update profile KYC status when submission is reviewed
CREATE OR REPLACE FUNCTION update_profile_kyc_status()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.status = 'approved' AND OLD.status != 'approved' THEN
    UPDATE profiles 
    SET kyc_status = 'verified'
    WHERE user_id = NEW.user_id;
  ELSIF NEW.status = 'rejected' AND OLD.status != 'rejected' THEN
    UPDATE profiles 
    SET kyc_status = 'rejected'
    WHERE user_id = NEW.user_id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-update profile when KYC is reviewed
CREATE TRIGGER kyc_submission_reviewed
  AFTER UPDATE ON kyc_submissions
  FOR EACH ROW
  WHEN (NEW.status != OLD.status AND NEW.status IN ('approved', 'rejected'))
  EXECUTE FUNCTION update_profile_kyc_status();

-- Function to update profile KYC status when submission is created
CREATE OR REPLACE FUNCTION set_profile_kyc_pending()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE profiles 
  SET 
    kyc_status = 'pending',
    kyc_submitted_at = NEW.submitted_at
  WHERE user_id = NEW.user_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-update profile when KYC is submitted
CREATE TRIGGER kyc_submission_created
  AFTER INSERT ON kyc_submissions
  FOR EACH ROW
  EXECUTE FUNCTION set_profile_kyc_pending();
