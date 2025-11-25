-- =====================================================
-- REPORTS SYSTEM DATABASE SCHEMA
-- =====================================================
-- This schema creates the infrastructure for user complaint/report management system
-- Admin can review, respond to, and resolve user reports

-- 1. Add report-related columns to profiles table (if not exists)
ALTER TABLE profiles 
ADD COLUMN IF NOT EXISTS total_reports_submitted INTEGER DEFAULT 0,
ADD COLUMN IF NOT EXISTS total_reports_resolved INTEGER DEFAULT 0;

-- 2. Create reports table
CREATE TABLE IF NOT EXISTS reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  
  -- Report content
  subject TEXT NOT NULL,
  description TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('product', 'user', 'transaction', 'technical', 'other')),
  
  -- Optional references
  reported_user_id UUID REFERENCES profiles(id) ON DELETE SET NULL,
  related_product_id TEXT, -- Product reference (if applicable)
  related_booking_id TEXT, -- Booking reference (if applicable)
  
  -- Status tracking
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'in_review', 'resolved', 'rejected')),
  priority TEXT DEFAULT 'normal' CHECK (priority IN ('low', 'normal', 'high', 'urgent')),
  
  -- Admin review
  reviewed_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
  admin_response TEXT,
  admin_notes TEXT, -- Internal notes not visible to user
  
  -- Timestamps
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  reviewed_at TIMESTAMP WITH TIME ZONE,
  resolved_at TIMESTAMP WITH TIME ZONE,
  
  -- Metadata
  is_deleted BOOLEAN DEFAULT FALSE,
  deleted_at TIMESTAMP WITH TIME ZONE
);

-- 3. Create report_attachments table for images/files
CREATE TABLE IF NOT EXISTS report_attachments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  report_id UUID NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  file_url TEXT NOT NULL,
  file_type TEXT NOT NULL CHECK (file_type IN ('image', 'document')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. Create indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_reports_user_id ON reports(user_id);
CREATE INDEX IF NOT EXISTS idx_reports_status ON reports(status);
CREATE INDEX IF NOT EXISTS idx_reports_category ON reports(category);
CREATE INDEX IF NOT EXISTS idx_reports_reviewed_by ON reports(reviewed_by);
CREATE INDEX IF NOT EXISTS idx_reports_created_at ON reports(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_report_attachments_report_id ON report_attachments(report_id);

-- 5. Create storage bucket for report attachments
INSERT INTO storage.buckets (id, name, public)
VALUES ('report-attachments', 'report-attachments', false)
ON CONFLICT (id) DO NOTHING;

-- 6. Storage policies for report attachments
-- Users can upload attachments for their own reports
CREATE POLICY "Users can upload report attachments"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'report-attachments' 
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Users can view their own report attachments
CREATE POLICY "Users can view own report attachments"
ON storage.objects FOR SELECT
TO authenticated
USING (
  bucket_id = 'report-attachments' 
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Admins can view all report attachments
CREATE POLICY "Admins can view all report attachments"
ON storage.objects FOR SELECT
TO authenticated
USING (
  bucket_id = 'report-attachments' 
  AND EXISTS (
    SELECT 1 FROM profiles 
    WHERE id = auth.uid() 
    AND role = 'admin'
  )
);

-- 7. Row Level Security (RLS) policies for reports table
ALTER TABLE reports ENABLE ROW LEVEL SECURITY;

-- Users can view their own reports
CREATE POLICY "Users can view own reports"
ON reports FOR SELECT
TO authenticated
USING (user_id = auth.uid());

-- Users can insert their own reports
CREATE POLICY "Users can create reports"
ON reports FOR INSERT
TO authenticated
WITH CHECK (user_id = auth.uid());

-- Users can update their own pending reports
CREATE POLICY "Users can update own pending reports"
ON reports FOR UPDATE
TO authenticated
USING (user_id = auth.uid() AND status = 'pending');

-- Admins can view all reports
CREATE POLICY "Admins can view all reports"
ON reports FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM profiles 
    WHERE id = auth.uid() 
    AND role = 'admin'
  )
);

-- Admins can update all reports
CREATE POLICY "Admins can update reports"
ON reports FOR UPDATE
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM profiles 
    WHERE id = auth.uid() 
    AND role = 'admin'
  )
);

-- 8. RLS policies for report_attachments table
ALTER TABLE report_attachments ENABLE ROW LEVEL SECURITY;

-- Users can view attachments for their own reports
CREATE POLICY "Users can view own report attachments"
ON report_attachments FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM reports 
    WHERE reports.id = report_attachments.report_id 
    AND reports.user_id = auth.uid()
  )
);

-- Users can insert attachments for their own reports
CREATE POLICY "Users can insert report attachments"
ON report_attachments FOR INSERT
TO authenticated
WITH CHECK (
  EXISTS (
    SELECT 1 FROM reports 
    WHERE reports.id = report_attachments.report_id 
    AND reports.user_id = auth.uid()
  )
);

-- Admins can view all report attachments
CREATE POLICY "Admins can view all report attachments"
ON report_attachments FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM profiles 
    WHERE id = auth.uid() 
    AND role = 'admin'
  )
);

-- 9. Function to update profile report statistics
CREATE OR REPLACE FUNCTION update_profile_report_stats()
RETURNS TRIGGER AS $$
BEGIN
  -- Increment total_reports_submitted when new report is created
  IF TG_OP = 'INSERT' THEN
    UPDATE profiles 
    SET total_reports_submitted = total_reports_submitted + 1
    WHERE id = NEW.user_id;
  END IF;
  
  -- Increment total_reports_resolved when report is resolved
  IF TG_OP = 'UPDATE' AND OLD.status != 'resolved' AND NEW.status = 'resolved' THEN
    UPDATE profiles 
    SET total_reports_resolved = total_reports_resolved + 1
    WHERE id = NEW.user_id;
    
    NEW.resolved_at = NOW();
  END IF;
  
  -- Set reviewed_at timestamp when status changes from pending
  IF TG_OP = 'UPDATE' AND OLD.status = 'pending' AND NEW.status != 'pending' THEN
    NEW.reviewed_at = NOW();
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 10. Create trigger for report statistics
DROP TRIGGER IF EXISTS report_stats_trigger ON reports;
CREATE TRIGGER report_stats_trigger
BEFORE INSERT OR UPDATE ON reports
FOR EACH ROW
EXECUTE FUNCTION update_profile_report_stats();

-- 11. Function to get report statistics (for admin dashboard)
CREATE OR REPLACE FUNCTION get_report_statistics()
RETURNS JSON AS $$
DECLARE
  result JSON;
BEGIN
  SELECT json_build_object(
    'total', COUNT(*),
    'pending', COUNT(*) FILTER (WHERE status = 'pending'),
    'in_review', COUNT(*) FILTER (WHERE status = 'in_review'),
    'resolved', COUNT(*) FILTER (WHERE status = 'resolved'),
    'rejected', COUNT(*) FILTER (WHERE status = 'rejected'),
    'by_category', (
      SELECT json_object_agg(category, count)
      FROM (
        SELECT category, COUNT(*) as count
        FROM reports
        WHERE is_deleted = false
        GROUP BY category
      ) cat_counts
    )
  )
  INTO result
  FROM reports
  WHERE is_deleted = false;
  
  RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 12. Comments for documentation
COMMENT ON TABLE reports IS 'User reports/complaints for admin review';
COMMENT ON COLUMN reports.category IS 'Report category: product, user, transaction, technical, other';
COMMENT ON COLUMN reports.status IS 'Report status: pending, in_review, resolved, rejected';
COMMENT ON COLUMN reports.priority IS 'Priority level: low, normal, high, urgent';
COMMENT ON COLUMN reports.admin_notes IS 'Internal admin notes, not visible to users';
COMMENT ON FUNCTION get_report_statistics() IS 'Get report statistics for admin dashboard';
