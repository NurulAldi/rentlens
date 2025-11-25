-- User Reports Schema
-- System for reporting users with evidence (photos/videos) and admin decisions

-- Create user_reports table
CREATE TABLE IF NOT EXISTS user_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reporter_username TEXT NOT NULL,
  reported_user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reported_username TEXT NOT NULL,
  report_type TEXT NOT NULL CHECK (report_type IN ('fraud', 'abuse', 'damage', 'payment_issue', 'other')),
  description TEXT NOT NULL,
  evidence_urls TEXT[] NOT NULL DEFAULT '{}', -- Array of image/video URLs
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'reviewing', 'resolved', 'rejected')),
  admin_decision TEXT,
  admin_notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  reviewed_at TIMESTAMPTZ,
  reviewed_by TEXT, -- Admin username who reviewed
  CONSTRAINT cannot_report_self CHECK (reporter_id != reported_user_id)
);

-- Indexes for performance
CREATE INDEX IF NOT EXISTS idx_user_reports_reporter ON user_reports(reporter_id);
CREATE INDEX IF NOT EXISTS idx_user_reports_reported_user ON user_reports(reported_user_id);
CREATE INDEX IF NOT EXISTS idx_user_reports_status ON user_reports(status);
CREATE INDEX IF NOT EXISTS idx_user_reports_created_at ON user_reports(created_at DESC);

-- Enable RLS
ALTER TABLE user_reports ENABLE ROW LEVEL SECURITY;

-- Users can view their own reports (as reporter)
CREATE POLICY "Users can view own reports"
  ON user_reports FOR SELECT
  USING (auth.uid() = reporter_id);

-- Users can create reports
CREATE POLICY "Users can create reports"
  ON user_reports FOR INSERT
  WITH CHECK (auth.uid() = reporter_id);

-- Admins can view all reports
CREATE POLICY "Admins can view all reports"
  ON user_reports FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Admins can update reports (review and decide)
CREATE POLICY "Admins can update reports"
  ON user_reports FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Storage bucket for report evidence
INSERT INTO storage.buckets (id, name, public) 
VALUES ('report-evidence', 'report-evidence', false)
ON CONFLICT (id) DO NOTHING;

-- Storage policies for report evidence

-- Users can upload evidence for their own reports
CREATE POLICY "Users can upload report evidence"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'report-evidence' AND
    auth.uid()::text = (storage.foldername(name))[1]
  );

-- Users can view evidence from their own reports
CREATE POLICY "Users can view own report evidence"
  ON storage.objects FOR SELECT
  USING (
    bucket_id = 'report-evidence' AND
    auth.uid()::text = (storage.foldername(name))[1]
  );

-- Admins can view all report evidence
CREATE POLICY "Admins can view all report evidence"
  ON storage.objects FOR SELECT
  USING (
    bucket_id = 'report-evidence' AND
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Function to notify admins when new report is created
CREATE OR REPLACE FUNCTION notify_admin_new_report()
RETURNS TRIGGER AS $$
BEGIN
  -- This could be extended to send real notifications
  -- For now, it just logs the event
  RAISE NOTICE 'New report created: % by user %', NEW.id, NEW.reporter_username;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to notify admins
CREATE TRIGGER new_report_notification
  AFTER INSERT ON user_reports
  FOR EACH ROW
  EXECUTE FUNCTION notify_admin_new_report();

-- Add report statistics to profiles (optional enhancement)
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS reports_received INTEGER DEFAULT 0;
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS reports_submitted INTEGER DEFAULT 0;

-- Function to update report counts
CREATE OR REPLACE FUNCTION update_report_counts()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    -- Increment reports_submitted for reporter
    UPDATE profiles 
    SET reports_submitted = reports_submitted + 1
    WHERE id = NEW.reporter_id;
    
    -- Increment reports_received for reported user
    UPDATE profiles 
    SET reports_received = reports_received + 1
    WHERE id = NEW.reported_user_id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-update report counts
CREATE TRIGGER update_profile_report_counts
  AFTER INSERT ON user_reports
  FOR EACH ROW
  EXECUTE FUNCTION update_report_counts();
