class UserReport {
  final String id;
  final String reporterId;
  final String reporterUsername;
  final String reportedUserId;
  final String reportedUsername;
  final String reportType;
  final String description;
  final List<String> evidenceUrls;
  final String status;
  final String? adminDecision;
  final String? adminNotes;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;

  UserReport({
    required this.id,
    required this.reporterId,
    required this.reporterUsername,
    required this.reportedUserId,
    required this.reportedUsername,
    required this.reportType,
    required this.description,
    required this.evidenceUrls,
    required this.status,
    this.adminDecision,
    this.adminNotes,
    required this.createdAt,
    this.reviewedAt,
    this.reviewedBy,
  });

  factory UserReport.fromJson(Map<String, dynamic> json) {
    return UserReport(
      id: json['id'] as String,
      reporterId: json['reporter_id'] as String,
      reporterUsername: json['reporter_username'] as String,
      reportedUserId: json['reported_user_id'] as String,
      reportedUsername: json['reported_username'] as String,
      reportType: json['report_type'] as String,
      description: json['description'] as String,
      evidenceUrls:
          (json['evidence_urls'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      status: json['status'] as String,
      adminDecision: json['admin_decision'] as String?,
      adminNotes: json['admin_notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'] as String)
          : null,
      reviewedBy: json['reviewed_by'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reporter_id': reporterId,
      'reporter_username': reporterUsername,
      'reported_user_id': reportedUserId,
      'reported_username': reportedUsername,
      'report_type': reportType,
      'description': description,
      'evidence_urls': evidenceUrls,
      'status': status,
      'admin_decision': adminDecision,
      'admin_notes': adminNotes,
      'created_at': createdAt.toIso8601String(),
      'reviewed_at': reviewedAt?.toIso8601String(),
      'reviewed_by': reviewedBy,
    };
  }

  String get reportTypeLabel {
    switch (reportType) {
      case 'fraud':
        return 'Penipuan';
      case 'abuse':
        return 'Penyalahgunaan';
      case 'damage':
        return 'Kerusakan Barang';
      case 'payment_issue':
        return 'Masalah Pembayaran';
      case 'other':
        return 'Lainnya';
      default:
        return reportType;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'pending':
        return 'Menunggu';
      case 'reviewing':
        return 'Ditinjau';
      case 'resolved':
        return 'Selesai';
      case 'rejected':
        return 'Ditolak';
      default:
        return status;
    }
  }
}
