import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/report.dart';

class ReportRepository {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ==================== USER OPERATIONS ====================

  /// Submit a new report
  Future<Report> submitReport({
    required String subject,
    required String description,
    required ReportCategory category,
    String? reportedUserId,
    String? relatedProductId,
    String? relatedBookingId,
    List<String> attachmentUrls = const [],
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Insert report
      final response = await _supabase
          .from('reports')
          .insert({
            'user_id': userId,
            'subject': subject,
            'description': description,
            'category': category.value,
            'reported_user_id': reportedUserId,
            'related_product_id': relatedProductId,
            'related_booking_id': relatedBookingId,
            'status': 'pending',
            'priority': 'normal',
          })
          .select('''
        *,
        profiles!reports_user_id_fkey (
          username,
          email,
          profile_image
        )
      ''')
          .single();

      // Insert attachments if any
      if (attachmentUrls.isNotEmpty) {
        final attachments = attachmentUrls
            .map(
              (url) => {
                'report_id': response['id'],
                'file_url': url,
                'file_type': 'image',
              },
            )
            .toList();

        await _supabase.from('report_attachments').insert(attachments);
      }

      return _parseReportFromJson(response);
    } catch (e) {
      throw Exception('Failed to submit report: $e');
    }
  }

  /// Get current user's reports
  Future<List<Report>> getUserReports() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('reports')
          .select('''
            *,
            profiles!reports_user_id_fkey (
              username,
              email,
              profile_image
            )
          ''')
          .eq('user_id', userId)
          .eq('is_deleted', false)
          .order('created_at', ascending: false);

      final reports = <Report>[];
      for (var item in response) {
        final report = await _parseReportWithAttachments(item);
        reports.add(report);
      }

      return reports;
    } catch (e) {
      throw Exception('Failed to get user reports: $e');
    }
  }

  /// Get single report by ID
  Future<Report> getReportById(String reportId) async {
    try {
      final response = await _supabase
          .from('reports')
          .select('''
            *,
            profiles!reports_user_id_fkey (
              username,
              email,
              profile_image
            ),
            reviewer:profiles!reports_reviewed_by_fkey (
              username
            )
          ''')
          .eq('id', reportId)
          .single();

      return await _parseReportWithAttachments(response);
    } catch (e) {
      throw Exception('Failed to get report: $e');
    }
  }

  // ==================== ADMIN OPERATIONS ====================

  /// Get all reports (admin only)
  Future<List<Report>> getAllReports({ReportStatus? statusFilter}) async {
    try {
      var query = _supabase
          .from('reports')
          .select('''
            *,
            profiles!reports_user_id_fkey (
              username,
              email,
              profile_image
            ),
            reviewer:profiles!reports_reviewed_by_fkey (
              username
            )
          ''')
          .eq('is_deleted', false);

      if (statusFilter != null) {
        query = query.eq('status', statusFilter.value);
      }

      final response = await query.order('created_at', ascending: false);

      final reports = <Report>[];
      for (var item in response) {
        final report = await _parseReportWithAttachments(item);
        reports.add(report);
      }

      return reports;
    } catch (e) {
      throw Exception('Failed to get reports: $e');
    }
  }

  /// Get pending reports (admin only)
  Future<List<Report>> getPendingReports() async {
    return getAllReports(statusFilter: ReportStatus.pending);
  }

  /// Update report status to in_review (admin only)
  Future<void> markAsInReview(String reportId) async {
    try {
      final adminId = _supabase.auth.currentUser?.id;
      if (adminId == null) throw Exception('Admin not authenticated');

      await _supabase
          .from('reports')
          .update({'status': 'in_review', 'reviewed_by': adminId})
          .eq('id', reportId);
    } catch (e) {
      throw Exception('Failed to mark as in review: $e');
    }
  }

  /// Resolve report with admin response (admin only)
  Future<void> resolveReport({
    required String reportId,
    required String adminResponse,
    String? adminNotes,
  }) async {
    try {
      final adminId = _supabase.auth.currentUser?.id;
      if (adminId == null) throw Exception('Admin not authenticated');

      await _supabase
          .from('reports')
          .update({
            'status': 'resolved',
            'admin_response': adminResponse,
            'admin_notes': adminNotes,
            'reviewed_by': adminId,
          })
          .eq('id', reportId);
    } catch (e) {
      throw Exception('Failed to resolve report: $e');
    }
  }

  /// Reject report with reason (admin only)
  Future<void> rejectReport({
    required String reportId,
    required String adminResponse,
    String? adminNotes,
  }) async {
    try {
      final adminId = _supabase.auth.currentUser?.id;
      if (adminId == null) throw Exception('Admin not authenticated');

      await _supabase
          .from('reports')
          .update({
            'status': 'rejected',
            'admin_response': adminResponse,
            'admin_notes': adminNotes,
            'reviewed_by': adminId,
          })
          .eq('id', reportId);
    } catch (e) {
      throw Exception('Failed to reject report: $e');
    }
  }

  /// Update report priority (admin only)
  Future<void> updatePriority({
    required String reportId,
    required ReportPriority priority,
  }) async {
    try {
      await _supabase
          .from('reports')
          .update({'priority': priority.value})
          .eq('id', reportId);
    } catch (e) {
      throw Exception('Failed to update priority: $e');
    }
  }

  /// Get report statistics (admin only)
  Future<ReportStatistics> getReportStatistics() async {
    try {
      final response = await _supabase.rpc('get_report_statistics');
      return ReportStatistics.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to get statistics: $e');
    }
  }

  // ==================== HELPER METHODS ====================

  Report _parseReportFromJson(Map<String, dynamic> json) {
    final userProfile = json['profiles'] as Map<String, dynamic>?;
    final reviewer = json['reviewer'] as Map<String, dynamic>?;

    return Report(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      username: userProfile?['username'] as String? ?? 'Unknown',
      userEmail: userProfile?['email'] as String? ?? '',
      userProfileImage: userProfile?['profile_image'] as String?,
      subject: json['subject'] as String,
      description: json['description'] as String,
      category: ReportCategory.fromString(json['category'] as String),
      reportedUserId: json['reported_user_id'] as String?,
      relatedProductId: json['related_product_id'] as String?,
      relatedBookingId: json['related_booking_id'] as String?,
      status: ReportStatus.fromString(json['status'] as String),
      priority: ReportPriority.fromString(
        json['priority'] as String? ?? 'normal',
      ),
      reviewedBy: json['reviewed_by'] as String?,
      reviewedByUsername: reviewer?['username'] as String?,
      adminResponse: json['admin_response'] as String?,
      adminNotes: json['admin_notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'] as String)
          : null,
      resolvedAt: json['resolved_at'] != null
          ? DateTime.parse(json['resolved_at'] as String)
          : null,
    );
  }

  Future<Report> _parseReportWithAttachments(Map<String, dynamic> json) async {
    final report = _parseReportFromJson(json);

    // Fetch attachments
    try {
      final attachments = await _supabase
          .from('report_attachments')
          .select('file_url')
          .eq('report_id', report.id);

      final urls = attachments.map((a) => a['file_url'] as String).toList();
      return report.copyWith(attachmentUrls: urls);
    } catch (e) {
      // Return report without attachments if fetch fails
      return report;
    }
  }

  /// Upload attachment to storage
  Future<String> uploadAttachment(
    String reportId,
    Uint8List fileBytes,
    String fileExtension,
  ) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '$userId/report_${reportId}_$timestamp.$fileExtension';

      await _supabase.storage
          .from('report-attachments')
          .uploadBinary(fileName, fileBytes);

      final url = _supabase.storage
          .from('report-attachments')
          .getPublicUrl(fileName);

      return url;
    } catch (e) {
      throw Exception('Failed to upload attachment: $e');
    }
  }
}
