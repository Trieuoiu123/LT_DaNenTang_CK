import 'package:dngo/feature/buyer/review/domain/entities/review_entity.dart';
import 'package:dngo/feature/buyer/review/domain/repositories/review_repository.dart';
import 'package:dngo/feature/buyer/review/domain/usecases/review_usecases.dart';
import 'package:dngo/feature/buyer/review/presentation/cubit/review_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockReviewRepository extends Mock implements ReviewRepository {}

void main() {
  late MockReviewRepository mockRepo;
  late ReviewCubit cubit;

  setUp(() {
    mockRepo = MockReviewRepository();
    cubit = ReviewCubit(
      getStoreReviewsUseCase: GetStoreReviewsUseCase(mockRepo),
      submitReviewUseCase: SubmitReviewUseCase(mockRepo),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('ReviewCubit', () {
    test('loadReviews fetches real reviews and computes average rating',
        () async {
      when(() => mockRepo.getStoreReviews('GH01')).thenAnswer(
        (_) async => [
          ReviewEntity(
            id: 'R1',
            shopId: 'GH01',
            userName: 'An',
            rating: 5,
            comment: 'Rất tươi ngon',
            createdAt: DateTime(2026, 12, 8),
          ),
          ReviewEntity(
            id: 'R2',
            shopId: 'GH01',
            userName: 'Bình',
            rating: 4,
            comment: 'Đóng gói sạch sẽ',
            createdAt: DateTime(2026, 12, 7),
          ),
        ],
      );

      await cubit.loadReviews('GH01');

      expect(cubit.state, isA<ReviewLoaded>());
      final loaded = cubit.state as ReviewLoaded;
      expect(loaded.totalReviews, 2);
      expect(loaded.averageRating, 4.5);
      expect(loaded.ratingCounts[5], 1);
      expect(loaded.ratingCounts[4], 1);
    });

    test('submitReview validates short comment and sends valid review with rating',
        () async {
      await cubit.submitReview(reviewText: 'Quá ngắn', rating: 4);
      expect(cubit.state, isA<ReviewValidationError>());

      when(() => mockRepo.getStoreReviews(any())).thenAnswer((_) async => []);
      when(() => mockRepo.submitReview(
            shopId: any(named: 'shopId'),
            rating: any(named: 'rating'),
            comment: any(named: 'comment'),
            orderId: any(named: 'orderId'),
            ingredientId: any(named: 'ingredientId'),
            images: any(named: 'images'),
          )).thenAnswer((_) async {});

      cubit.updateRating(4);
      await cubit.submitReview(
        reviewText: 'Thịt tươi ngon, giao hàng rất đúng giờ!',
      );

      verify(() => mockRepo.submitReview(
            shopId: any(named: 'shopId'),
            rating: 4,
            comment: 'Thịt tươi ngon, giao hàng rất đúng giờ!',
            orderId: null,
            ingredientId: null,
            images: const [],
          )).called(1);
    });
  });
}
