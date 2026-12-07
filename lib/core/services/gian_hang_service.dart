import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/gian_hang_model.dart';
import '../models/shop_detail_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

/// Service để fetch danh sách gian hàng
class GianHangService {
  final ApiService _apiService;

  GianHangService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  /// Lấy danh sách gian hàng
  Future<GianHangResponse> getGianHangList({
    int page = 1,
    int limit = 30,
    String sort = 'ten_gian_hang',
    String order = 'asc',
  }) async {
    try {
      final response = await _apiService.dio.get(
        '/buyer/gian-hang',
        queryParameters: {
          'page': page,
          'limit': limit,
          'sort': sort,
          'order': order,
        },
      );

      return GianHangResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Phiên đăng nhập hết hạn');
      }
      if (e.response != null) {
        throw ServerException('Lỗi server: ${e.response?.statusCode}');
      }
      throw NetworkException('Lỗi kết nối: ${e.message}');
    }
  }

  /// Lấy chi tiết gian hàng theo mã
  /// API: GET /api/buyer/gian-hang/{ma_gian_hang}
  Future<ShopDetailResponse> getShopDetail(String maGianHang) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('🏪 [GIAN HANG] Fetching shop detail: $maGianHang');
    }

    try {
      final response = await _apiService.dio.get('/buyer/gian-hang/$maGianHang');
      if (AppConfig.enableApiLogging) {
        AppLogger.info('✅ [GIAN HANG] Shop detail loaded successfully');
      }
      return ShopDetailResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [GIAN HANG] Error: ${e.message}');
      }
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Phiên đăng nhập hết hạn');
      }
      if (e.response?.statusCode == 404) {
        throw ServerException('Không tìm thấy gian hàng');
      }
      if (e.response != null) {
        throw ServerException('Lỗi server: ${e.response?.statusCode}');
      }
      throw NetworkException('Lỗi kết nối: ${e.message}');
    }
  }

  /// Cập nhật trạng thái gian hàng (mo_cua / dong_cua)
  /// API: PATCH /api/seller/stall/status
  Future<bool> updateShopStatus(String status) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('🏪 [GIAN HANG] Updating stall status to: $status');
    }

    try {
      await _apiService.dio.patch(
        '/seller/stall/status',
        data: {'status': status},
      );
      return true;
    } on DioException catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [GIAN HANG] Error updating status: ${e.message}');
      }
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Phiên đăng nhập hết hạn');
      }
      throw ServerException('Lỗi server: ${e.response?.statusCode ?? e.message}');
    }
  }
}
