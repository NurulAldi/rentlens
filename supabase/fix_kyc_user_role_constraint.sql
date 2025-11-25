-- Migration: Fix KYC user_role constraint to match profiles table
-- This fixes the error: "new row violates check constraint kyc_submissions_user_role_check"

-- Drop the old constraint
ALTER TABLE kyc_submissions DROP CONSTRAINT IF EXISTS kyc_submissions_user_role_check;

-- Add the corrected constraint (with capital first letter to match profiles table)
ALTER TABLE kyc_submissions ADD CONSTRAINT kyc_submissions_user_role_check 
  CHECK (user_role IN ('Peminjam', 'Pemilik'));

-- Verify the constraint was updated
SELECT conname, pg_get_constraintdef(oid) 
FROM pg_constraint 
WHERE conrelid = 'kyc_submissions'::regclass 
AND conname = 'kyc_submissions_user_role_check';
