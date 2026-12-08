import '../../../../../core/config/firebase_bootstrap.dart';
import '../../../../../core/offline/connectivity_service.dart';
import '../../../../../core/offline/local_database_service.dart';
import '../../../../../core/offline/sync_manager.dart';
import '../../../../../core/services/review_api_service.dart';
import '../../domain/entities/review_entity.dart';
import '../../domain/repositories/review_repository.dart';
import '../datasources/firebase_review_datasource.dart';
import '../models/review_model.dart';

class ReviewRepositoryImpl implements ReviewRepository {
  final FirebaseReviewDataSource? _firebaseDataSource;
  final ReviewApiService _restReviewService;
  final LocalDatabaseService _localDb;
  final ConnectivityService _connectivityService;
  final SyncManager? _syncManager;
  final bool Function()? _isFirebaseReady;

  ReviewRepositoryImpl({
    FirebaseReviewDataSource? firebaseDataSource,
    required ReviewApiService restReviewService,
    required LocalDatabaseService localDb,
    required ConnectivityService connectivityService,
    SyncManager? syncManager,
    bool Function()? isFirebaseReady,
  })  : _firebaseDataSource = firebaseDataSource,
        _restReviewService = restReviewService,
        _localDb = localDb,
        _connectivityService = connectivityService,
        _syncManager = syncManager,
        _isFirebaseReady = isFirebaseReady;

  bool get _useFirebase =>
      (_isFirebaseReady?.call() ?? FirebaseBootstrap.isInitialized) &&
      _firebaseDataSource != null;

  @override
  Future<List<ReviewEntity>> getStoreReviews(String shopId) async {
    final online = await _connectivityService.isOnline;
    if (!online) {
      return _readCachedReviews(shopId);
    }

    try {
      final List<ReviewModel> items;
      if (_useFirebase) {
        items = await _firebaseDataSource!.getStoreReviews(shopId);
      } else {
        final response = await _restReviewService.getStoreReviews(shopId);
        items = response.items
            .map((r) => ReviewModel(
                  id: r.maDanhGia,
                  shopId: shopId,
                  userName: r.nguoiDanhGia?.tenHienThi ?? 'Người dùng',
                  rating: r.rating.toDouble(),
                  comment: r.binhLuan,
                  createdAt: r.ngayDanhGia ?? DateTime.now(),
                  isVerifiedPurchase: true,
                ))
            .toList();
      }
      await _localDb.putCache(
        key: 'reviews_$shopId',
        collection: 'reviews',
        payload: {'items': items.map((e) => e.toJson()).toList()},
      );
      return items;
    } catch (_) {
      final cached = await _readCachedReviews(shopId);
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  Future<List<ReviewModel>> _readCachedReviews(String shopId) async {
    final data = await _localDb.getCache('reviews_$shopId');
    final items = data?['items'];
    if (items is! List) return [];
    return items
        .whereType<Map>()
        .map((e) => ReviewModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<void> submitReview({
    required String shopId,
    required int rating,
    required String comment,
    String? orderId,
    String? ingredientId,
    List<String> images = const [],
  }) async {
    final online = await _connectivityService.isOnline;
    if (!online) {
      await _localDb.enqueueSyncOperation(
        entityType: 'review',
        entityId: '${shopId}_${DateTime.now().millisecondsSinceEpoch}',
        operation: 'create',
        payload: {
          'shopId': shopId,
          'rating': rating,
          'comment': comment,
          'orderId': orderId ?? '',
          'ingredientId': ingredientId ?? '',
          'images': images,
        },
      );
      await _syncManager?.refreshPendingCount(isOnlineOverride: false);
      return;
    }

    if (_useFirebase) {
      await _firebaseDataSource!.submitReview(
        shopId: shopId,
        rating: rating,
        comment: comment,
        orderId: orderId,
        ingredientId: ingredientId,
        images: images,
      );
      return;
    }

    await _restReviewService.submitReview(
      maDonHang: orderId ?? '',
      maNguyenLieu: ingredientId ?? '',
      maGianHang: shopId,
      rating: rating,
      binhLuan: comment,
    );
  }
}
