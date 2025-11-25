import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_report.dart';

class UserReportRepository {
  final _c = Supabase.instance.client;

  /// Submit a new user report with evidence
  Future<UserReport> submitReport({
    required String reportedUserId,
    required String reportedUsername,
    required String reportType,
    required String description,
    required List<File> evidenceFiles,
  }) async {
    try {
      final currentUser = _c.auth.currentUser!;
      final userId = currentUser.id;
      final userEmail = currentUser.email!;

      // Get reporter profile info
      final profileData = await _c
          .from('profiles')
          .select('username')
          .eq('id', userId)
          .single();

      debugPrint('📤 Uploading evidence files for report');

      // Upload evidence files
      final evidenceUrls = <String>[];
      for (int i = 0; i < evidenceFiles.length; i++) {
        final file = evidenceFiles[i];
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final extension = file.path.split('.').last;
        final fileName = '$userId/evidence_${timestamp}_$i.$extension';

        await _c.storage
            .from('report-evidence')
            .upload(
              fileName,
              file,
              fileOptions: const FileOptions(upsert: false),
            );

        final url = _c.storage.from('report-evidence').getPublicUrl(fileName);
        evidenceUrls.add(url);
      }

      debugPrint('✅ Evidence files uploaded: ${evidenceUrls.length}');

      // Create report
      final data = {
        'reporter_id': userId,
        'reporter_username': profileData['username'],
        'reported_user_id': reportedUserId,
        'reported_username': reportedUsername,
        'report_type': reportType,
        'description': description,
        'evidence_urls': evidenceUrls,
        'status': 'pending',
      };

      final row = await _c.from('user_reports').insert(data).select().single();

      debugPrint('✅ Report submitted successfully');
      return UserReport.fromJson(row);
    } catch (e) {
      debugPrint('❌ Error submitting report: $e');
      rethrow;
    }
  }

  /// Get all reports submitted by current user
  Future<List<UserReport>> getMyReports() async {
    try {
      final userId = _c.auth.currentUser!.id;

      debugPrint('🔍 Fetching reports by user $userId');

      final rows = await _c
          .from('user_reports')
          .select()
          .eq('reporter_id', userId)
          .order('created_at', ascending: false);

      return rows.map((row) => UserReport.fromJson(row)).toList();
    } catch (e) {
      debugPrint('❌ Error fetching my reports: $e');
      rethrow;
    }
  }

  /// Get all reports (admin only)
  Future<List<UserReport>> getAllReports({String? statusFilter}) async {
    try {
      debugPrint('🔍 Fetching all reports (admin)');

      var query = _c.from('user_reports').select();

      if (statusFilter != null && statusFilter.isNotEmpty) {
        query = query.eq('status', statusFilter);
      }

      final rows = await query.order('created_at', ascending: false);

      return rows.map((row) => UserReport.fromJson(row)).toList();
    } catch (e) {
      debugPrint('❌ Error fetching all reports: $e');
      rethrow;
    }
  }

  /// Get a specific report by ID
  Future<UserReport> getReportById(String reportId) async {
    try {
      debugPrint('🔍 Fetching report $reportId');

      final row = await _c
          .from('user_reports')
          .select()
          .eq('id', reportId)
          .single();

      return UserReport.fromJson(row);
    } catch (e) {
      debugPrint('❌ Error fetching report: $e');
      rethrow;
    }
  }

  /// Update report status (admin only)
  Future<void> updateReportStatus({
    required String reportId,
    required String status,
    String? adminDecision,
    String? adminNotes,
  }) async {
    try {
      final currentUser = _c.auth.currentUser!;

      // Get admin username
      final profileData = await _c
          .from('profiles')
          .select('username')
          .eq('id', currentUser.id)
          .single();

      final data = {
        'status': status,
        'reviewed_at': DateTime.now().toIso8601String(),
        'reviewed_by': profileData['username'],
      };

      if (adminDecision != null) {
        data['admin_decision'] = adminDecision;
      }
      if (adminNotes != null) {
        data['admin_notes'] = adminNotes;
      }

      await _c.from('user_reports').update(data).eq('id', reportId);

      debugPrint('✅ Report status updated');
    } catch (e) {
      debugPrint('❌ Error updating report status: $e');
      rethrow;
    }
  }

  /// Get reports statistics (admin only)
  Future<Map<String, int>> getReportStatistics() async {
    try {
      debugPrint('📊 Fetching report statistics');

      final rows = await _c.from('user_reports').select('status');

      final stats = {
        'total': rows.length,
        'pending': 0,
        'reviewing': 0,
        'resolved': 0,
        'rejected': 0,
      };

      for (final row in rows) {
        final status = row['status'] as String;
        stats[status] = (stats[status] ?? 0) + 1;
      }

      return stats;
    } catch (e) {
      debugPrint('❌ Error fetching statistics: $e');
      rethrow;
    }
  }

  /// Get reports about a specific user
  Future<List<UserReport>> getReportsAboutUser(String userId) async {
    try {
      debugPrint('🔍 Fetching reports about user $userId');

      final rows = await _c
          .from('user_reports')
          .select()
          .eq('reported_user_id', userId)
          .order('created_at', ascending: false);

      return rows.map((row) => UserReport.fromJson(row)).toList();
    } catch (e) {
      debugPrint('❌ Error fetching reports about user: $e');
      rethrow;
    }
  }

  /// Delete evidence file from storage
  Future<void> deleteEvidenceFile(String url) async {
    try {
      // Extract file path from URL
      final uri = Uri.parse(url);
      final path = uri.pathSegments.last;

      await _c.storage.from('report-evidence').remove([path]);

      debugPrint('✅ Evidence file deleted');
    } catch (e) {
      debugPrint('❌ Error deleting evidence file: $e');
      rethrow;
    }
  }
}
