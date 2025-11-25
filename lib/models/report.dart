class Report {
  final String id;
  final String userId;
  final String username;
  final String userEmail;
  final String? userProfileImage;

  // Report content
  final String subject;
  final String description;
  final ReportCategory category;

  // Optional references
  final String? reportedUserId;
  final String? reportedUsername;
  final String? relatedProductId;
  final String? relatedBookingId;

  // Status tracking
  final ReportStatus status;
  final ReportPriority priority;

  // Admin review
  final String? reviewedBy;
  final String? reviewedByUsername;
  final String? adminResponse;
  final String? adminNotes;

  // Timestamps
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final DateTime? resolvedAt;

  // Attachments
  final List<String> attachmentUrls;

  Report({
    required this.id,
    required this.userId,
    required this.username,
    required this.userEmail,
    this.userProfileImage,
    required this.subject,
    required this.description,
    required this.category,
    this.reportedUserId,
    this.reportedUsername,
    this.relatedProductId,
    this.relatedBookingId,
    required this.status,
    this.priority = ReportPriority.normal,
    this.reviewedBy,
    this.reviewedByUsername,
    this.adminResponse,
    this.adminNotes,
    required this.createdAt,
    this.reviewedAt,
    this.resolvedAt,
    this.attachmentUrls = const [],
  });

  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      username: json['username'] as String? ?? 'Unknown',
      userEmail: json['user_email'] as String? ?? '',
      userProfileImage: json['user_profile_image'] as String?,
      subject: json['subject'] as String,
      description: json['description'] as String,
      category: ReportCategory.fromString(json['category'] as String),
      reportedUserId: json['reported_user_id'] as String?,
      reportedUsername: json['reported_username'] as String?,
      relatedProductId: json['related_product_id'] as String?,
      relatedBookingId: json['related_booking_id'] as String?,
      status: ReportStatus.fromString(json['status'] as String),
      priority: ReportPriority.fromString(
        json['priority'] as String? ?? 'normal',
      ),
      reviewedBy: json['reviewed_by'] as String?,
      reviewedByUsername: json['reviewed_by_username'] as String?,
      adminResponse: json['admin_response'] as String?,
      adminNotes: json['admin_notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'] as String)
          : null,
      resolvedAt: json['resolved_at'] != null
          ? DateTime.parse(json['resolved_at'] as String)
          : null,
      attachmentUrls: json['attachment_urls'] != null
          ? List<String>.from(json['attachment_urls'] as List)
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'subject': subject,
      'description': description,
      'category': category.value,
      'reported_user_id': reportedUserId,
      'related_product_id': relatedProductId,
      'related_booking_id': relatedBookingId,
      'status': status.value,
      'priority': priority.value,
      'reviewed_by': reviewedBy,
      'admin_response': adminResponse,
      'admin_notes': adminNotes,
      'created_at': createdAt.toIso8601String(),
      'reviewed_at': reviewedAt?.toIso8601String(),
      'resolved_at': resolvedAt?.toIso8601String(),
    };
  }

  // Convenience getters
  bool get isPending => status == ReportStatus.pending;
  bool get isInReview => status == ReportStatus.inReview;
  bool get isResolved => status == ReportStatus.resolved;
  bool get isRejected => status == ReportStatus.rejected;
  bool get hasAttachments => attachmentUrls.isNotEmpty;

  Report copyWith({
    String? id,
    String? userId,
    String? username,
    String? userEmail,
    String? userProfileImage,
    String? subject,
    String? description,
    ReportCategory? category,
    String? reportedUserId,
    String? reportedUsername,
    String? relatedProductId,
    String? relatedBookingId,
    ReportStatus? status,
    ReportPriority? priority,
    String? reviewedBy,
    String? reviewedByUsername,
    String? adminResponse,
    String? adminNotes,
    DateTime? createdAt,
    DateTime? reviewedAt,
    DateTime? resolvedAt,
    List<String>? attachmentUrls,
  }) {
    return Report(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      userEmail: userEmail ?? this.userEmail,
      userProfileImage: userProfileImage ?? this.userProfileImage,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      category: category ?? this.category,
      reportedUserId: reportedUserId ?? this.reportedUserId,
      reportedUsername: reportedUsername ?? this.reportedUsername,
      relatedProductId: relatedProductId ?? this.relatedProductId,
      relatedBookingId: relatedBookingId ?? this.relatedBookingId,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedByUsername: reviewedByUsername ?? this.reviewedByUsername,
      adminResponse: adminResponse ?? this.adminResponse,
      adminNotes: adminNotes ?? this.adminNotes,
      createdAt: createdAt ?? this.createdAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      attachmentUrls: attachmentUrls ?? this.attachmentUrls,
    );
  }
}

enum ReportCategory {
  product('product', 'Produk', 'Masalah terkait produk'),
  user('user', 'Pengguna', 'Masalah terkait pengguna lain'),
  transaction('transaction', 'Transaksi', 'Masalah terkait transaksi'),
  technical('technical', 'Teknis', 'Masalah teknis aplikasi'),
  other('other', 'Lainnya', 'Masalah lainnya');

  final String value;
  final String label;
  final String description;

  const ReportCategory(this.value, this.label, this.description);

  static ReportCategory fromString(String value) {
    return ReportCategory.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ReportCategory.other,
    );
  }
}

enum ReportStatus {
  pending('pending', 'Menunggu', 'Menunggu review admin'),
  inReview('in_review', 'Dalam Review', 'Sedang ditinjau admin'),
  resolved('resolved', 'Selesai', 'Laporan telah diselesaikan'),
  rejected('rejected', 'Ditolak', 'Laporan ditolak');

  final String value;
  final String label;
  final String description;

  const ReportStatus(this.value, this.label, this.description);

  static ReportStatus fromString(String value) {
    return ReportStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ReportStatus.pending,
    );
  }
}

enum ReportPriority {
  low('low', 'Rendah'),
  normal('normal', 'Normal'),
  high('high', 'Tinggi'),
  urgent('urgent', 'Mendesak');

  final String value;
  final String label;

  const ReportPriority(this.value, this.label);

  static ReportPriority fromString(String value) {
    return ReportPriority.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ReportPriority.normal,
    );
  }
}

class ReportStatistics {
  final int total;
  final int pending;
  final int inReview;
  final int resolved;
  final int rejected;
  final Map<String, int> byCategory;

  ReportStatistics({
    required this.total,
    required this.pending,
    required this.inReview,
    required this.resolved,
    required this.rejected,
    required this.byCategory,
  });

  factory ReportStatistics.fromJson(Map<String, dynamic> json) {
    return ReportStatistics(
      total: json['total'] as int? ?? 0,
      pending: json['pending'] as int? ?? 0,
      inReview: json['in_review'] as int? ?? 0,
      resolved: json['resolved'] as int? ?? 0,
      rejected: json['rejected'] as int? ?? 0,
      byCategory: json['by_category'] != null
          ? Map<String, int>.from(json['by_category'] as Map)
          : {},
    );
  }
}
