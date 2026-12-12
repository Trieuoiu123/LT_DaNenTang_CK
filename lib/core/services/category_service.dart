import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/category_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

/// Service để gọi danh mục món ăn (ưu tiên Cloud Firestore, fallback REST).
class CategoryService {
  static const String _endpoint = '/buyer/danh-muc-mon-an';

  final ApiService? _apiService;
  final FirebaseFirestore? _injectedFirestore;

  CategoryService({
    ApiService? apiService,
    FirebaseFirestore? firestore,
  })  : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null),
        _injectedFirestore = firestore;

  bool get _useFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  static final List<CategoryModel> _fallbackDishCategories = [
    CategoryModel(maDanhMucMonAn: 'DM01', tenDanhMucMonAn: 'Cơm & Xôi', soMonAn: 4),
    CategoryModel(maDanhMucMonAn: 'DM02', tenDanhMucMonAn: 'Bún, Phở & Mì', soMonAn: 4),
    CategoryModel(maDanhMucMonAn: 'DM03', tenDanhMucMonAn: 'Canh & Lẩu', soMonAn: 4),
    CategoryModel(maDanhMucMonAn: 'DM04', tenDanhMucMonAn: 'Món Kho & Rim', soMonAn: 4),
    CategoryModel(maDanhMucMonAn: 'DM05', tenDanhMucMonAn: 'Món Xào & Chiên', soMonAn: 4),
    CategoryModel(maDanhMucMonAn: 'DM06', tenDanhMucMonAn: 'Món Nướng & Áp chảo', soMonAn: 4),
    CategoryModel(maDanhMucMonAn: 'DM07', tenDanhMucMonAn: 'Món Luộc & Hấp', soMonAn: 4),
    CategoryModel(maDanhMucMonAn: 'DM08', tenDanhMucMonAn: 'Gỏi & Salad', soMonAn: 4),
    CategoryModel(maDanhMucMonAn: 'DM09', tenDanhMucMonAn: 'Món Chay thanh đạm', soMonAn: 4),
    CategoryModel(maDanhMucMonAn: 'DM10', tenDanhMucMonAn: 'Cháo, Súp & Ăn sáng', soMonAn: 4),
  ];

  /// Lấy danh mục món ăn (Firestore-first -> fallback REST -> fallback mặc định)
  Future<List<CategoryModel>> getDanhMucMonAn({
    int page = 1,
    int limit = 12,
  }) async {
    if (_useFirestore) {
      try {
        final snap = await _firestore
            .collection('dish_categories')
            .limit(100)
            .get();
        final list = snap.docs.map((doc) {
          final d = doc.data();
          return CategoryModel(
            maDanhMucMonAn:
                (d['ma_danh_muc_mon_an'] ?? d['id'] ?? doc.id).toString(),
            tenDanhMucMonAn:
                (d['ten_danh_muc_mon_an'] ?? d['name'] ?? '').toString(),
            soMonAn: (d['so_mon_an'] as num?)?.toInt() ?? 0,
          );
        }).toList()
          ..sort((a, b) => a.maDanhMucMonAn.compareTo(b.maDanhMucMonAn));

        final source = list.isNotEmpty ? list : _fallbackDishCategories;
        final safePage = page < 1 ? 1 : page;
        final start = (safePage - 1) * limit;
        if (start >= source.length) return const [];
        final end =
            (start + limit > source.length) ? source.length : start + limit;
        return source.sublist(start, end);
      } catch (e) {
        AppLogger.warning('⚠️ [CategoryService] Firestore fallback: $e');
        return List<CategoryModel>.from(_fallbackDishCategories);
      }
    }

    try {
      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get(
        _endpoint,
        queryParameters: {'page': page, 'limit': limit},
      );

      final data = response.data as Map<String, dynamic>;
      final categoriesJson = data['data'] as List<dynamic>? ?? [];
      final categories = categoriesJson
          .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
          .toList();

      if (data.containsKey('meta')) {
        final meta = MetaModel.fromJson(data['meta'] as Map<String, dynamic>);
        AppLogger.info(
          'API trả về ${categories.length} danh mục (trang ${meta.page}/${(meta.total / meta.limit).ceil()})',
        );
      }

      return categories;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw NetworkException('Kết nối bị timeout, vui lòng thử lại');
      }
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.unknown) {
        throw NetworkException('Lỗi kết nối mạng, vui lòng kiểm tra kết nối');
      }
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Token không hợp lệ, vui lòng đăng nhập lại');
      }
      throw ServerException('Lỗi server: ${e.response?.statusCode ?? e.message}');
    } catch (e) {
      if (e is UnauthorizedException ||
          e is NetworkException ||
          e is ServerException) {
        rethrow;
      }
      AppLogger.error('Lỗi không xác định: $e');
      throw ServerException('Có lỗi xảy ra, vui lòng thử lại');
    }
  }
}
