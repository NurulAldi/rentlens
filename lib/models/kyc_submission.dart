class KycSubmission {
  final String id;
  final String userId;
  final String username;
  final String email;
  final String userRole; // 'peminjam' or 'pemilik'
  final String ktpImageUrl;
  final String selfieImageUrl;
  final String fullName;
  final String ktpNumber;
  final String address;
  final String status; // 'pending', 'approved', 'rejected'
  final String? rejectionReason;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy; // admin username

  // Additional fields from profiles join
  final String? profileImage;

  const KycSubmission({
    required this.id,
    required this.userId,
    required this.username,
    required this.email,
    required this.userRole,
    required this.ktpImageUrl,
    required this.selfieImageUrl,
    required this.fullName,
    required this.ktpNumber,
    required this.address,
    required this.status,
    this.rejectionReason,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.profileImage,
  });

  factory KycSubmission.fromJson(Map<String, dynamic> json) {
    return KycSubmission(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      username: json['username'] as String,
      email: json['email'] as String,
      userRole: json['user_role'] as String,
      ktpImageUrl: json['ktp_image_url'] as String,
      selfieImageUrl: json['selfie_image_url'] as String,
      fullName: json['full_name'] as String,
      ktpNumber: json['ktp_number'] as String,
      address: json['address'] as String,
      status: json['status'] as String,
      rejectionReason: json['rejection_reason'] as String?,
      submittedAt: DateTime.parse(json['submitted_at'] as String),
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'] as String)
          : null,
      reviewedBy: json['reviewed_by'] as String?,
      profileImage: json['profile_image'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'username': username,
      'email': email,
      'user_role': userRole,
      'ktp_image_url': ktpImageUrl,
      'selfie_image_url': selfieImageUrl,
      'full_name': fullName,
      'ktp_number': ktpNumber,
      'address': address,
      'status': status,
      'rejection_reason': rejectionReason,
      'submitted_at': submittedAt.toIso8601String(),
      'reviewed_at': reviewedAt?.toIso8601String(),
      'reviewed_by': reviewedBy,
    };
  }

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
}
