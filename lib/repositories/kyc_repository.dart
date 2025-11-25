import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/kyc_submission.dart';

class KycRepository {
  final _c = Supabase.instance.client;

  /// Submit KYC for verification
  Future<KycSubmission> submitKyc({
    required String fullName,
    required String ktpNumber,
    required String address,
    required File ktpImage,
    required File selfieImage,
  }) async {
    try {
      final userId = _c.auth.currentUser!.id;
      final userEmail = _c.auth.currentUser!.email!;

      // Get user profile info
      final profileData = await _c
          .from('profiles')
          .select('username, role')
          .eq('id', userId)
          .single();

      debugPrint('📤 Uploading KYC documents for user $userId');

      // Upload KTP image
      final ktpFileName =
          '$userId/ktp_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _c.storage
          .from('kyc-documents')
          .upload(
            ktpFileName,
            ktpImage,
            fileOptions: const FileOptions(upsert: false),
          );

      final ktpUrl = _c.storage.from('kyc-documents').getPublicUrl(ktpFileName);

      // Upload selfie image
      final selfieFileName =
          '$userId/selfie_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _c.storage
          .from('kyc-documents')
          .upload(
            selfieFileName,
            selfieImage,
            fileOptions: const FileOptions(upsert: false),
          );

      final selfieUrl = _c.storage
          .from('kyc-documents')
          .getPublicUrl(selfieFileName);

      debugPrint('✅ Images uploaded successfully');

      // Create KYC submission
      final data = {
        'user_id': userId,
        'username': profileData['username'],
        'email': userEmail,
        'user_role': profileData['role'],
        'ktp_image_url': ktpUrl,
        'selfie_image_url': selfieUrl,
        'full_name': fullName,
        'ktp_number': ktpNumber,
        'address': address,
        'status': 'pending',
      };

      final row = await _c
          .from('kyc_submissions')
          .upsert(data)
          .select()
          .single();

      debugPrint('✅ KYC submission created');
      return KycSubmission.fromJson(row);
    } catch (e) {
      debugPrint('❌ Error submitting KYC: $e');
      rethrow;
    }
  }

  /// Get user's KYC submission status
  Future<KycSubmission?> getUserKycSubmission() async {
    try {
      final userId = _c.auth.currentUser!.id;

      debugPrint('🔍 Fetching KYC submission for user $userId');

      final row = await _c
          .from('kyc_submissions')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (row == null) {
        debugPrint('ℹ️ No KYC submission found');
        return null;
      }

      debugPrint('✅ KYC submission found: ${row['status']}');
      return KycSubmission.fromJson(row);
    } catch (e) {
      debugPrint('❌ Error fetching KYC submission: $e');
      return null;
    }
  }

  /// Get all pending KYC submissions (admin only)
  Future<List<KycSubmission>> getPendingSubmissions() async {
    try {
      debugPrint('🔍 Fetching pending KYC submissions');

      final rows = await _c
          .from('kyc_submissions')
          .select('''
            *,
            profile:profiles!kyc_submissions_user_id_fkey(profile_image)
          ''')
          .eq('status', 'pending')
          .order('submitted_at', ascending: true);

      final submissions = rows.map<KycSubmission>((row) {
        return KycSubmission.fromJson({
          ...row,
          'profile_image': row['profile']?['profile_image'],
        });
      }).toList();

      debugPrint('✅ Found ${submissions.length} pending submissions');
      return submissions;
    } catch (e) {
      debugPrint('❌ Error fetching pending submissions: $e');
      return [];
    }
  }

  /// Get all KYC submissions with filters (admin only)
  Future<List<KycSubmission>> getAllSubmissions({String? statusFilter}) async {
    try {
      debugPrint('🔍 Fetching all KYC submissions');

      var query = _c.from('kyc_submissions').select('''
            *,
            profile:profiles!kyc_submissions_user_id_fkey(profile_image)
          ''');

      if (statusFilter != null && statusFilter != 'all') {
        query = query.eq('status', statusFilter);
      }

      final rows = await query.order('submitted_at', ascending: false);

      final submissions = rows.map<KycSubmission>((row) {
        return KycSubmission.fromJson({
          ...row,
          'profile_image': row['profile']?['profile_image'],
        });
      }).toList();

      debugPrint('✅ Found ${submissions.length} submissions');
      return submissions;
    } catch (e) {
      debugPrint('❌ Error fetching submissions: $e');
      return [];
    }
  }

  /// Approve KYC submission (admin only)
  Future<void> approveKyc(String submissionId, String adminUsername) async {
    try {
      debugPrint('✅ Approving KYC submission $submissionId');

      await _c
          .from('kyc_submissions')
          .update({
            'status': 'approved',
            'reviewed_at': DateTime.now().toIso8601String(),
            'reviewed_by': adminUsername,
            'rejection_reason': null,
          })
          .eq('id', submissionId);

      debugPrint('✅ KYC approved successfully');
    } catch (e) {
      debugPrint('❌ Error approving KYC: $e');
      rethrow;
    }
  }

  /// Reject KYC submission (admin only)
  Future<void> rejectKyc(
    String submissionId,
    String adminUsername,
    String reason,
  ) async {
    try {
      debugPrint('❌ Rejecting KYC submission $submissionId');

      await _c
          .from('kyc_submissions')
          .update({
            'status': 'rejected',
            'reviewed_at': DateTime.now().toIso8601String(),
            'reviewed_by': adminUsername,
            'rejection_reason': reason,
          })
          .eq('id', submissionId);

      debugPrint('✅ KYC rejected successfully');
    } catch (e) {
      debugPrint('❌ Error rejecting KYC: $e');
      rethrow;
    }
  }

  /// Check if user is verified
  Future<bool> isUserVerified() async {
    try {
      final userId = _c.auth.currentUser!.id;

      final profile = await _c
          .from('profiles')
          .select('kyc_status')
          .eq('id', userId)
          .single();

      return profile['kyc_status'] == 'verified';
    } catch (e) {
      debugPrint('❌ Error checking verification status: $e');
      return false;
    }
  }

  /// Get KYC statistics (admin only)
  Future<Map<String, int>> getKycStatistics() async {
    try {
      debugPrint('📊 Fetching KYC statistics');

      final pending = await _c
          .from('kyc_submissions')
          .select()
          .eq('status', 'pending');

      final approved = await _c
          .from('kyc_submissions')
          .select()
          .eq('status', 'approved');

      final rejected = await _c
          .from('kyc_submissions')
          .select()
          .eq('status', 'rejected');

      return {
        'pending': pending.length,
        'approved': approved.length,
        'rejected': rejected.length,
        'total': pending.length + approved.length + rejected.length,
      };
    } catch (e) {
      debugPrint('❌ Error fetching statistics: $e');
      return {'pending': 0, 'approved': 0, 'rejected': 0, 'total': 0};
    }
  }
}
