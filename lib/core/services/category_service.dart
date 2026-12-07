import 'package:dio/dio.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/category_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

/// Service để gọi API lấy danh mục món ăn
class CategoryService {
  static const String _endpoint = '/buyer/danh-muc-mon-an';

  final ApiService _apiService;

  CategoryService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  /// Lấy danh mục món ăn từ API
  Future<List<CategoryModel>> getDanhMucMonAn({
    int page = 1,
    int limit = 12,
  }) async {
    try {
      final response = await _apiService.dio.get(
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
