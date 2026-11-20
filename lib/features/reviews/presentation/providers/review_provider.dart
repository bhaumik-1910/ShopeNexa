import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/services/firestore_services.dart';
import '../../../../data/models/review_model.dart';

final reviewsProvider = StreamProvider.family<List<ReviewModel>, String>((ref, productId) {
  return ref.read(reviewServiceProvider).streamApprovedReviews(productId);
});

final allReviewsAdminProvider = StreamProvider<List<ReviewModel>>((ref) {
  return ref.read(reviewServiceProvider).streamAllReviews();
});

class ReviewNotifier extends StateNotifier<AsyncValue<void>> {
  final ReviewService _reviewService;

  ReviewNotifier(this._reviewService) : super(const AsyncValue.data(null));

  Future<void> createReview(ReviewModel review) async {
    state = const AsyncValue.loading();
    try {
      await _reviewService.createReview(review);
      state = const AsyncValue.data(null);
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
      rethrow;
    }
  }

  Future<void> approveReview(String productId, String reviewId) async {
    try {
      await _reviewService.approveReview(productId, reviewId);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> hideReview(String productId, String reviewId) async {
    try {
      await _reviewService.hideReview(productId, reviewId);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteReview(String productId, String reviewId) async {
    try {
      await _reviewService.deleteReview(productId, reviewId);
    } catch (e) {
      rethrow;
    }
  }
}

final reviewNotifierProvider =
    StateNotifierProvider<ReviewNotifier, AsyncValue<void>>((ref) {
  return ReviewNotifier(ref.read(reviewServiceProvider));
});
