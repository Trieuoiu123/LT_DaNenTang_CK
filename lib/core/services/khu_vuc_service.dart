import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../dependency/injection.dart';
import '../models/khu_vuc_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

class KhuVucService {
  final ApiService _apiService;

  KhuVucService([AuthService? _, ApiService? apiService])
      : _apiService = apiService ?? getIt<ApiService>();

  Future<List<KhuVucModel>> getKhuVucList({
    int page = 1,
    int limit = 12,
    String sort = 'phuong',
    String order = 'asc',
  }) async {
    try {
      const url = '/buyer/khu-vuc';
      if (AppConfig.enableApiLogging) {
        AppLogger.info('🔍 [KhuVucService] Fetching khu vuc list: $url');
      }

      final response = await _apiService.dio.get(
        url,
        queryParameters: {
          'page': page,
          'limit': limit,
          'sort': sort,
          'order': order,
        },
      );

      final khuVucResponse = KhuVucResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      if (AppConfig.enableApiLogging) {
        AppLogger.info('🔍 [KhuVucService] Parsed ${khuVucResponse.data.length} khu vuc');
      }
      return khuVucResponse.data;
    } on DioException catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [KhuVucService] DioException: ${e.type} - ${e.message}');
      }
      rethrow;
    } catch (e, stackTrace) {
      AppLogger.error('❌ [KhuVucService] Error', e, stackTrace);
      rethrow;
    }
  }
}
