import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../../core/config/app_config.dart';
import '../../../../../core/dependency/injection.dart';
import '../../../../../core/utils/app_logger.dart';
import '../../../../../core/utils/platform_image_source.dart';
import '../../domain/usecases/review_usecases.dart';

part 'review_state.dart';

/// Review Cubit quản lý logic nghiệp vụ của màn hình đánh giá (nối Repository/UseCase thật).
class ReviewCubit extends Cubit<ReviewState> {
  final GetStoreReviewsUseCase? _getStoreReviewsUseCase;
  final SubmitReviewUseCase? _submitReviewUseCase;
  final ImagePicker _imagePicker;

  String? _shopId;
  List<String> _selectedImages = [];
  double _currentRating = 5;

  ReviewCubit({
    GetStoreReviewsUseCase? getStoreReviewsUseCase,
    SubmitReviewUseCase? submitReviewUseCase,
    ImagePicker? imagePicker,
  })  : _getStoreReviewsUseCase = getStoreReviewsUseCase ??
            (isDependencyRegistered<GetStoreReviewsUseCase>()
                ? getIt<GetStoreReviewsUseCase>()
                : null),
        _submitReviewUseCase = submitReviewUseCase ??
            (isDependencyRegistered<SubmitReviewUseCase>()
                ? getIt<SubmitReviewUseCase>()
                : null),
        _imagePicker = imagePicker ?? ImagePicker(),
        super(ReviewInitial());

  /// Tải danh sách đánh giá thật từ Firebase/API/Cache
  Future<void> loadReviews(String shopId) async {
    _shopId = shopId;

    if (AppConfig.enableApiLogging) {
      AppLogger.info('🎯 [REVIEW] Bắt đầu tải đánh giá cho shop: $shopId');
    }

    try {
      emit(ReviewLoading());

      final useCase = _getStoreReviewsUseCase;
      if (useCase == null) {
        emit(const ReviewLoaded(
          reviews: [],
          averageRating: 0,
          ratingCounts: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
          totalReviews: 0,
        ));
        return;
      }

      final entities = await useCase(shopId);
      if (isClosed) return;

      final reviews = entities
          .map((e) => Review(
                id: e.id,
                userName: e.userName,
                userAvatar: e.userAvatar,
                rating: e.rating,
                comment: e.comment,
                images: e.images,
                createdAt: e.createdAt,
              ))
          .toList();

      final averageRating = _calculateAverageRating(reviews);
      final ratingCounts = _calculateRatingCounts(reviews);

      emit(ReviewLoaded(
        reviews: reviews,
        averageRating: averageRating,
        ratingCounts: ratingCounts,
        totalReviews: reviews.length,
      ));
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [REVIEW] Lỗi khi tải đánh giá: $e');
      }
      if (!isClosed) {
        emit(ReviewFailure(
          errorMessage: 'Không thể tải đánh giá: $e',
        ));
      }
    }
  }

  /// Validate review text
  String? validateReviewText(String? text) {
    if (text == null || text.trim().isEmpty) {
      return 'Vui lòng nhập nội dung đánh giá';
    }
    if (text.trim().length < 10) {
      return 'Đánh giá phải có ít nhất 10 ký tự';
    }
    return null;
  }

  /// Validate rating
  String? validateRating(double rating) {
    if (rating <= 0 || rating > 5) {
      return 'Vui lòng chọn số sao đánh giá (1 - 5 sao)';
    }
    return null;
  }

  /// Gửi đánh giá mới qua SubmitReviewUseCase
  Future<void> submitReview({
    required String reviewText,
    double? rating,
    String? orderId,
    String? ingredientId,
  }) async {
    final effectiveRating = rating ?? _currentRating;
    final reviewError = validateReviewText(reviewText);
    final ratingError = validateRating(effectiveRating);

    if (reviewError != null || ratingError != null) {
      emit(ReviewValidationError(
        reviewTextError: reviewError,
        ratingError: ratingError,
      ));
      return;
    }

    try {
      emit(ReviewSubmitting());

      final useCase = _submitReviewUseCase;
      if (useCase == null) {
        throw Exception('Chưa khởi tạo SubmitReviewUseCase');
      }

      await useCase(SubmitReviewParams(
        shopId: _shopId ?? '',
        rating: effectiveRating.round(),
        comment: reviewText.trim(),
        orderId: orderId,
        ingredientId: ingredientId,
        images: List<String>.from(_selectedImages),
      ));

      if (isClosed) return;

      _selectedImages.clear();
      _currentRating = 5;

      emit(const ReviewSubmitSuccess(
        message: '✅ Đánh giá đã được gửi thành công!',
      ));

      if (_shopId != null && _shopId!.isNotEmpty) {
        await loadReviews(_shopId!);
      }
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [REVIEW] Lỗi khi gửi đánh giá: $e');
      }
      if (!isClosed) {
        emit(ReviewSubmitFailure(
          errorMessage: 'Không thể gửi đánh giá: $e',
        ));
      }
    }
  }

  /// Chọn ảnh từ thư viện
  Future<void> pickImages() async {
    try {
      final List<XFile> images = await _imagePicker.pickMultiImage();
      if (images.isNotEmpty) {
        _selectedImages = images.map((img) => img.path).toList();
        emit(ReviewImagesSelected(imagePaths: _selectedImages));
      }
    } catch (e) {
      AppLogger.error('❌ [REVIEW] Lỗi khi chọn ảnh: $e');
    }
  }

  /// Chọn ảnh từ camera (trên Desktop chuyển sang thư viện)
  Future<void> pickImageFromCamera() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: resolveSupportedImageSource(ImageSource.camera),
      );
      if (image != null) {
        _selectedImages.add(image.path);
        emit(ReviewImagesSelected(imagePaths: _selectedImages));
      }
    } catch (e) {
      AppLogger.error('❌ [REVIEW] Lỗi khi chụp ảnh: $e');
    }
  }

  void removeImage(int index) {
    if (index >= 0 && index < _selectedImages.length) {
      _selectedImages.removeAt(index);
      emit(ReviewImagesSelected(imagePaths: _selectedImages));
    }
  }

  void updateRating(double rating) {
    _currentRating = rating.clamp(1, 5);
    emit(ReviewRatingChanged(rating: _currentRating));
  }

  void resetState() {
    _selectedImages.clear();
    _currentRating = 5;
    emit(ReviewInitial());
  }

  List<String> get selectedImages => _selectedImages;
  double get currentRating => _currentRating;

  double _calculateAverageRating(List<Review> reviews) {
    if (reviews.isEmpty) return 0;
    final total = reviews.fold<double>(0, (sum, r) => sum + r.rating);
    return double.parse((total / reviews.length).toStringAsFixed(1));
  }

  Map<int, int> _calculateRatingCounts(List<Review> reviews) {
    final counts = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    for (final review in reviews) {
      final ratingInt = review.rating.round();
      if (counts.containsKey(ratingInt)) {
        counts[ratingInt] = counts[ratingInt]! + 1;
      }
    }
    return counts;
  }
}
