class UserReview {
  final String id;
  final String reviewedUserId; // User yang direview (peminjam)
  final String reviewedUsername;
  final String? reviewedUserProfileImage;
  final String reviewerId; // User yang memberikan review (pemilik)
  final String reviewerUsername;
  final String? reviewerProfileImage;
  final double rating;
  final String comment;
  final DateTime createdAt;

  const UserReview({
    required this.id,
    required this.reviewedUserId,
    required this.reviewedUsername,
    this.reviewedUserProfileImage,
    required this.reviewerId,
    required this.reviewerUsername,
    this.reviewerProfileImage,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory UserReview.fromJson(Map<String, dynamic> json) {
    return UserReview(
      id: json['id'] as String,
      reviewedUserId: json['reviewed_user_id'] as String,
      reviewedUsername: json['reviewed_username'] as String,
      reviewedUserProfileImage: json['reviewed_user_profile_image'] as String?,
      reviewerId: json['reviewer_id'] as String,
      reviewerUsername: json['reviewer_username'] as String,
      reviewerProfileImage: json['reviewer_profile_image'] as String?,
      rating: (json['rating'] as num).toDouble(),
      comment: json['comment'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reviewed_user_id': reviewedUserId,
      'reviewed_username': reviewedUsername,
      'reviewed_user_profile_image': reviewedUserProfileImage,
      'reviewer_id': reviewerId,
      'reviewer_username': reviewerUsername,
      'reviewer_profile_image': reviewerProfileImage,
      'rating': rating,
      'comment': comment,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
