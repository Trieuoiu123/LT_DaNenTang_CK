import '../../../../../core/usecase/usecase.dart';
import '../entities/review_entity.dart';
import '../repositories/review_repository.dart';

class GetStoreReviewsUseCase implements UseCase<List<ReviewEntity>, String> {
  final ReviewRepository _repository;

  const GetStoreReviewsUseCase(this._repository);

  @override
  Future<List<ReviewEntity>> call(String shopId) {
    return _repository.getStoreReviews(shopId);
  }
}

class SubmitReviewParams {
  final String shopId;
  final int rating;
  final String comment;
  final String? orderId;
  final String? ingredientId;
  final List<String> images;

  const SubmitReviewParams({
    required this.shopId,
    required this.rating,
    required this.comment,
    this.orderId,
    this.ingredientId,
    this.images = const [],
  });
}

class SubmitReviewUseCase implements UseCase<void, SubmitReviewParams> {
  final ReviewRepository _repository;

  const SubmitReviewUseCase(this._repository);

  @override
  Future<void> call(SubmitReviewParams params) {
    return _repository.submitReview(
      shopId: params.shopId,
      rating: params.rating,
      comment: params.comment,
      orderId: params.orderId,
      ingredientId: params.ingredientId,
      images: params.images,
    );
  }
}
