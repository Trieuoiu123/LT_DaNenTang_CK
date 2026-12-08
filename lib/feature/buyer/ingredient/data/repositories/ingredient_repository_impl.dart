import '../../../../../core/config/firebase_bootstrap.dart';
import '../../../../../core/offline/connectivity_service.dart';
import '../../../../../core/services/danh_muc_nguyen_lieu_service.dart';
import '../../../../../core/services/nguyen_lieu_service.dart';
import '../../domain/entities/ingredient_entity.dart';
import '../../domain/repositories/ingredient_repository.dart';
import '../datasources/firebase_ingredient_datasource.dart';
import '../datasources/local_ingredient_datasource.dart';
import '../models/ingredient_dto.dart';

class IngredientRepositoryImpl implements IngredientRepository {
  final FirebaseIngredientDataSource? _firebaseDataSource;
  final NguyenLieuService _nguyenLieuService;
  final DanhMucNguyenLieuService _danhMucService;
  final LocalIngredientDataSource _localDataSource;
  final ConnectivityService _connectivityService;
  final bool Function()? _isFirebaseReady;

  IngredientRepositoryImpl({
    FirebaseIngredientDataSource? firebaseDataSource,
    required NguyenLieuService nguyenLieuService,
    required DanhMucNguyenLieuService danhMucService,
    required LocalIngredientDataSource localDataSource,
    required ConnectivityService connectivityService,
    bool Function()? isFirebaseReady,
  })  : _firebaseDataSource = firebaseDataSource,
        _nguyenLieuService = nguyenLieuService,
        _danhMucService = danhMucService,
        _localDataSource = localDataSource,
        _connectivityService = connectivityService,
        _isFirebaseReady = isFirebaseReady;

  bool get _useFirebase =>
      (_isFirebaseReady?.call() ?? FirebaseBootstrap.isInitialized) &&
      _firebaseDataSource != null;

  @override
  Future<List<CategoryEntity>> getCategories({
    int page = 1,
    int limit = 20,
  }) async {
    final isOnline = await _connectivityService.isOnline;
    if (!isOnline) {
      return _localDataSource.getCachedCategories();
    }

    try {
      final List<CategoryDto> items;
      if (_useFirebase) {
        items = await _firebaseDataSource!.getCategories(limit: limit);
      } else {
        final response = await _danhMucService.getDanhMucNguyenLieuList(
          page: page,
          limit: limit,
        );
        items = response.data.map(CategoryDto.fromModel).toList();
      }
      await _localDataSource.cacheCategories(items);
      return items;
    } catch (_) {
      final cached = await _localDataSource.getCachedCategories();
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  @override
  Future<List<IngredientEntity>> getIngredients({
    int page = 1,
    int limit = 20,
    String? categoryId,
    String? marketId,
  }) async {
    final isOnline = await _connectivityService.isOnline;
    if (!isOnline) {
      return _localDataSource.getCachedIngredients(categoryId: categoryId);
    }

    try {
      final List<IngredientDto> items;
      if (_useFirebase) {
        items = await _firebaseDataSource!.getIngredients(
          limit: limit,
          categoryId: categoryId,
        );
      } else {
        final response = await _nguyenLieuService.getNguyenLieuList(
          page: page,
          limit: limit,
          maNhomNguyenLieu: categoryId,
          maCho: marketId,
        );
        items = response.data.map(IngredientDto.fromModel).toList();
      }
      await _localDataSource.cacheIngredients(items, categoryId: categoryId);
      return items;
    } catch (_) {
      final cached = await _localDataSource.getCachedIngredients(
        categoryId: categoryId,
      );
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  @override
  Future<IngredientEntity> getIngredientDetail(String ingredientId) async {
    final isOnline = await _connectivityService.isOnline;
    if (!isOnline) {
      final cached = await _localDataSource.getCachedIngredientDetail(ingredientId);
      if (cached != null) return cached;
      throw Exception('Thiết bị đang ngoại tuyến và chưa có dữ liệu cache.');
    }

    try {
      final IngredientDto detail;
      if (_useFirebase) {
        detail = await _firebaseDataSource!.getIngredientDetail(ingredientId);
      } else {
        final res = await _nguyenLieuService.getNguyenLieuDetail(ingredientId);
        detail = IngredientDto.fromDetailResponse(res);
      }
      await _localDataSource.cacheIngredientDetail(detail);
      return detail;
    } catch (_) {
      final cached = await _localDataSource.getCachedIngredientDetail(ingredientId);
      if (cached != null) return cached;
      rethrow;
    }
  }
}
