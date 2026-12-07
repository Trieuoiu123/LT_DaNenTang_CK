import 'package:dio/dio.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/danh_muc_nguyen_lieu_model.dart';
import 'api_service.dart';

/// Service để fetch danh mục nguyên liệu
class DanhMucNguyenLieuService {
  final ApiService _apiService;

  DanhMucNguyenLieuService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  /// Lấy danh sách danh mục nguyên liệu
  Future<DanhMucNguyenLieuResponse> getDanhMucNguyenLieuList({
    int page = 1,
    int limit = 12,
    String sort = 'ten_nhom_nguyen_lieu',
    String order = 'asc',
  }) async {
    try {
      final response = await _apiService.dio.get(
        '/buyer/danh-muc-nguyen-lieu',
        queryParameters: {
          'page': page,
          'limit': limit,
          'sort': sort,
          'order': order,
        },
      );

      return DanhMucNguyenLieuResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Token hết hạn hoặc không hợp lệ');
      }
      if (e.response != null) {
        throw ServerException('Lỗi server: ${e.response?.statusCode}');
      }
      throw NetworkException('Lỗi kết nối: ${e.message}');
    }
  }
}
