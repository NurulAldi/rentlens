import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_review.dart';

class UserReviewRepository {
  final _c = Supabase.instance.client;

  /// Get all reviews for a specific user (peminjam)
  Future<List<UserReview>> getUserReviews(String userId) async {
    try {
      debugPrint(
        '🔍 UserReviewRepository.getUserReviews() - Fetching reviews for user: $userId',
      );

      final rows = await _c
          .from('user_reviews')
          .select()
          .eq('reviewed_user_id', userId)
          .order('created_at', ascending: false);

      debugPrint(
        '✅ UserReviewRepository.getUserReviews() - Fetched ${rows.length} reviews',
      );

      return rows.map<UserReview>((r) => UserReview.fromJson(r)).toList();
    } catch (e) {
      debugPrint('❌ UserReviewRepository.getUserReviews() - Error: $e');
      rethrow;
    }
  }

  /// Get average rating for a user
  Future<double> getAverageRating(String userId) async {
    try {
      final reviews = await getUserReviews(userId);
      if (reviews.isEmpty) return 0.0;

      final sum = reviews.fold<double>(0, (sum, review) => sum + review.rating);
      return sum / reviews.length;
    } catch (e) {
      debugPrint('❌ UserReviewRepository.getAverageRating() - Error: $e');
      return 0.0;
    }
  }

  /// Get review count for a user
  Future<int> getReviewCount(String userId) async {
    try {
      final reviews = await getUserReviews(userId);
      return reviews.length;
    } catch (e) {
      debugPrint('❌ UserReviewRepository.getReviewCount() - Error: $e');
      return 0;
    }
  }

  /// Check if current user (pemilik) has reviewed this user (peminjam)
  Future<bool> hasReviewedUser(String reviewedUserId) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) return false;

      final rows = await _c
          .from('user_reviews')
          .select()
          .eq('reviewed_user_id', reviewedUserId)
          .eq('reviewer_id', u.id);

      return rows.isNotEmpty;
    } catch (e) {
      debugPrint('❌ UserReviewRepository.hasReviewedUser() - Error: $e');
      return false;
    }
  }

  /// Get reviewer's review for a user (if exists)
  Future<UserReview?> getReviewerReview(String reviewedUserId) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) return null;

      final rows = await _c
          .from('user_reviews')
          .select()
          .eq('reviewed_user_id', reviewedUserId)
          .eq('reviewer_id', u.id)
          .maybeSingle();

      if (rows == null) return null;
      return UserReview.fromJson(rows);
    } catch (e) {
      debugPrint('❌ UserReviewRepository.getReviewerReview() - Error: $e');
      return null;
    }
  }

  /// Add a new user review
  Future<UserReview> addReview({
    required String reviewedUserId,
    required String reviewedUsername,
    String? reviewedUserProfileImage,
    required double rating,
    required String comment,
    required String reviewerUsername,
    String? reviewerProfileImage,
  }) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) throw Exception('Not authenticated');

      debugPrint(
        '📝 UserReviewRepository.addReview() - Adding review for user: $reviewedUserId',
      );

      final data = {
        'reviewed_user_id': reviewedUserId,
        'reviewed_username': reviewedUsername,
        'reviewed_user_profile_image': reviewedUserProfileImage,
        'reviewer_id': u.id,
        'reviewer_username': reviewerUsername,
        'reviewer_profile_image': reviewerProfileImage,
        'rating': rating,
        'comment': comment,
      };

      final row = await _c.from('user_reviews').insert(data).select().single();

      debugPrint(
        '✅ UserReviewRepository.addReview() - Review added successfully',
      );

      return UserReview.fromJson(row);
    } catch (e) {
      debugPrint('❌ UserReviewRepository.addReview() - Error: $e');
      rethrow;
    }
  }

  /// Update an existing user review
  Future<UserReview> updateReview({
    required String reviewId,
    required double rating,
    required String comment,
  }) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) throw Exception('Not authenticated');

      debugPrint(
        '📝 UserReviewRepository.updateReview() - Updating review: $reviewId',
      );

      final data = {'rating': rating, 'comment': comment};

      final row = await _c
          .from('user_reviews')
          .update(data)
          .eq('id', reviewId)
          .eq('reviewer_id', u.id)
          .select()
          .single();

      debugPrint(
        '✅ UserReviewRepository.updateReview() - Review updated successfully',
      );

      return UserReview.fromJson(row);
    } catch (e) {
      debugPrint('❌ UserReviewRepository.updateReview() - Error: $e');
      rethrow;
    }
  }

  /// Delete a user review
  Future<void> deleteReview(String reviewId) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) throw Exception('Not authenticated');

      debugPrint(
        '🗑️ UserReviewRepository.deleteReview() - Deleting review: $reviewId',
      );

      await _c
          .from('user_reviews')
          .delete()
          .eq('id', reviewId)
          .eq('reviewer_id', u.id);

      debugPrint(
        '✅ UserReviewRepository.deleteReview() - Review deleted successfully',
      );
    } catch (e) {
      debugPrint('❌ UserReviewRepository.deleteReview() - Error: $e');
      rethrow;
    }
  }

  /// Get reviews given by a specific reviewer (pemilik)
  Future<List<UserReview>> getReviewsByReviewer(String reviewerId) async {
    try {
      debugPrint(
        '🔍 UserReviewRepository.getReviewsByReviewer() - Fetching reviews by: $reviewerId',
      );

      final rows = await _c
          .from('user_reviews')
          .select()
          .eq('reviewer_id', reviewerId)
          .order('created_at', ascending: false);

      debugPrint(
        '✅ UserReviewRepository.getReviewsByReviewer() - Fetched ${rows.length} reviews',
      );

      return rows.map<UserReview>((r) => UserReview.fromJson(r)).toList();
    } catch (e) {
      debugPrint('❌ UserReviewRepository.getReviewsByReviewer() - Error: $e');
      rethrow;
    }
  }
}
