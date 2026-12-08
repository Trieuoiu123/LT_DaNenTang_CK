import 'package:dngo/feature/buyer/review/domain/repositories/review_repository.dart';
import 'package:dngo/feature/buyer/review/domain/usecases/review_usecases.dart';
import 'package:dngo/feature/buyer/review/presentation/cubit/review_cubit.dart';
import 'package:dngo/feature/buyer/review/presentation/screen/review_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockReviewRepository extends Mock implements ReviewRepository {}

void main() {
  late MockReviewRepository mockRepo;

  setUp(() {
    mockRepo = MockReviewRepository();
    when(() => mockRepo.getStoreReviews(any())).thenAnswer((_) async => []);
    when(() => mockRepo.submitReview(
          shopId: any(named: 'shopId'),
          rating: any(named: 'rating'),
          comment: any(named: 'comment'),
          orderId: any(named: 'orderId'),
          ingredientId: any(named: 'ingredientId'),
          images: any(named: 'images'),
        )).thenAnswer((_) async {});
  });

  testWidgets('ReviewPage allows selecting star rating and submitting review',
      (tester) async {
    final cubit = ReviewCubit(
      getStoreReviewsUseCase: GetStoreReviewsUseCase(mockRepo),
      submitReviewUseCase: SubmitReviewUseCase(mockRepo),
    )..loadReviews('GH01');

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const ReviewView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Select 3 stars using the interactive star selector
    await tester.tap(find.byKey(const ValueKey('review_star_3')));
    await tester.pump();
    expect(cubit.currentRating, 3);

    await tester.enterText(
      find.byType(TextField),
      'Gian hàng sạch sẽ, sản phẩm rất tươi ngon!',
    );
    await tester.tap(find.text('Đăng'));
    await tester.pumpAndSettle();

    verify(() => mockRepo.submitReview(
          shopId: 'GH01',
          rating: 3,
          comment: 'Gian hàng sạch sẽ, sản phẩm rất tươi ngon!',
          orderId: null,
          ingredientId: null,
          images: const [],
        )).called(1);
    await cubit.close();
  });
}
