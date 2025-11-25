import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/review.dart';

class ReviewRepository {
  final _c = Supabase.instance.client;

  /// Get all reviews for a specific product
  Future<List<Review>> getProductReviews(String productId) async {
    try {
      debugPrint(
        '🔍 ReviewRepository.getProductReviews() - Fetching reviews for product: $productId',
      );

      final rows = await _c
          .from('reviews')
          .select()
          .eq('product_id', productId)
          .order('created_at', ascending: false);

      debugPrint(
        '✅ ReviewRepository.getProductReviews() - Fetched ${rows.length} reviews',
      );

      return rows.map<Review>((r) => Review.fromJson(r)).toList();
    } catch (e) {
      debugPrint('❌ ReviewRepository.getProductReviews() - Error: $e');
      rethrow;
    }
  }

  /// Get average rating for a product
  Future<double> getAverageRating(String productId) async {
    try {
      final reviews = await getProductReviews(productId);
      if (reviews.isEmpty) return 0.0;

      final sum = reviews.fold<double>(0, (sum, review) => sum + review.rating);
      return sum / reviews.length;
    } catch (e) {
      debugPrint('❌ ReviewRepository.getAverageRating() - Error: $e');
      return 0.0;
    }
  }

  /// Get review count for a product
  Future<int> getReviewCount(String productId) async {
    try {
      final reviews = await getProductReviews(productId);
      return reviews.length;
    } catch (e) {
      debugPrint('❌ ReviewRepository.getReviewCount() - Error: $e');
      return 0;
    }
  }

  /// Check if current user has reviewed this product
  Future<bool> hasUserReviewed(String productId) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) return false;

      final rows = await _c
          .from('reviews')
          .select()
          .eq('product_id', productId)
          .eq('user_id', u.id);

      return rows.isNotEmpty;
    } catch (e) {
      debugPrint('❌ ReviewRepository.hasUserReviewed() - Error: $e');
      return false;
    }
  }

  /// Get user's review for a product (if exists)
  Future<Review?> getUserReview(String productId) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) return null;

      final rows = await _c
          .from('reviews')
          .select()
          .eq('product_id', productId)
          .eq('user_id', u.id)
          .maybeSingle();

      if (rows == null) return null;
      return Review.fromJson(rows);
    } catch (e) {
      debugPrint('❌ ReviewRepository.getUserReview() - Error: $e');
      return null;
    }
  }

  /// Add a new review
  Future<Review> addReview({
    required String productId,
    required double rating,
    required String comment,
    required String username,
    String? userProfileImage,
  }) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) throw Exception('Not authenticated');

      debugPrint(
        '📝 ReviewRepository.addReview() - Adding review for product: $productId',
      );

      final data = {
        'product_id': productId,
        'user_id': u.id,
        'username': username,
        'user_profile_image': userProfileImage,
        'rating': rating,
        'comment': comment,
      };

      final row = await _c.from('reviews').insert(data).select().single();

      debugPrint('✅ ReviewRepository.addReview() - Review added successfully');

      // Update product average rating
      await _updateProductRating(productId);

      return Review.fromJson(row);
    } catch (e) {
      debugPrint('❌ ReviewRepository.addReview() - Error: $e');
      rethrow;
    }
  }

  /// Update an existing review
  Future<Review> updateReview({
    required String reviewId,
    required double rating,
    required String comment,
  }) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) throw Exception('Not authenticated');

      debugPrint(
        '📝 ReviewRepository.updateReview() - Updating review: $reviewId',
      );

      final data = {'rating': rating, 'comment': comment};

      final row = await _c
          .from('reviews')
          .update(data)
          .eq('id', reviewId)
          .eq('user_id', u.id)
          .select()
          .single();

      debugPrint(
        '✅ ReviewRepository.updateReview() - Review updated successfully',
      );

      // Update product average rating
      final review = Review.fromJson(row);
      await _updateProductRating(review.productId);

      return review;
    } catch (e) {
      debugPrint('❌ ReviewRepository.updateReview() - Error: $e');
      rethrow;
    }
  }

  /// Delete a review
  Future<void> deleteReview(String reviewId, String productId) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) throw Exception('Not authenticated');

      debugPrint(
        '🗑️ ReviewRepository.deleteReview() - Deleting review: $reviewId',
      );

      await _c.from('reviews').delete().eq('id', reviewId).eq('user_id', u.id);

      debugPrint(
        '✅ ReviewRepository.deleteReview() - Review deleted successfully',
      );

      // Update product average rating
      await _updateProductRating(productId);
    } catch (e) {
      debugPrint('❌ ReviewRepository.deleteReview() - Error: $e');
      rethrow;
    }
  }

  /// Update product rating based on all reviews
  Future<void> _updateProductRating(String productId) async {
    try {
      final avgRating = await getAverageRating(productId);

      await _c
          .from('products')
          .update({'rating': avgRating})
          .eq('id', productId);

      debugPrint('✅ Updated product rating to: $avgRating');
    } catch (e) {
      debugPrint('❌ Error updating product rating: $e');
    }
  }
}
