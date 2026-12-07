import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../dependency/injection.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

class RevenueService {
  final ApiService _apiService;

  RevenueService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  Future<Map<String, dynamic>> getRevenue({
    required String fromDate,
    required String toDate,
  }) async {
    try {
      if (AppConfig.enableApiLogging) {
        AppLogger.info('💰 [REVENUE_SERVICE] GET /seller/revenue ($fromDate -> $toDate)');
      }

      final response = await _apiService.dio.get(
        '/seller/revenue',
        queryParameters: {
          'from_date': fromDate,
          'to_date': toDate,
        },
      );

      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      AppLogger.error('💰 [REVENUE_SERVICE] Exception', e);
      if (e.response?.statusCode == 401) {
        throw Exception('Phiên đăng nhập hết hạn');
      }
      throw Exception('Failed to load revenue: ${e.response?.statusCode ?? e.message}');
    }
  }
}
