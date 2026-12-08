import '../entities/review_entity.dart';

abstract interface class ReviewRepository {
  Future<List<ReviewEntity>> getStoreReviews(String shopId);

  Future<void> submitReview({
    required String shopId,
    required int rating,
    required String comment,
    String? orderId,
    String? ingredientId,
    List<String> images = const [],
  });
}
