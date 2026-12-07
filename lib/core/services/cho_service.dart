import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../dependency/injection.dart';
import '../models/cho_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

class ChoService {
  final ApiService _apiService;

  ChoService([AuthService? _, ApiService? apiService])
      : _apiService = apiService ?? getIt<ApiService>();

  Future<List<ChoModel>> getChoListByKhuVuc({
    required String maKhuVuc,
    int page = 1,
    int limit = 12,
    String sort = 'ten_cho',
    String order = 'asc',
  }) async {
    final res = await getChoList(
      maKhuVuc: maKhuVuc,
      page: page,
      limit: limit,
      sort: sort,
      order: order,
    );
    return res.data;
  }

  Future<ChoResponse> getChoList({
    required String maKhuVuc,
    int page = 1,
    int limit = 12,
    String sort = 'ten_cho',
    String order = 'asc',
  }) async {
    try {
      const url = '/buyer/cho';
      if (AppConfig.enableApiLogging) {
        AppLogger.info('🔍 [ChoService] Fetching cho list: $url (maKhuVuc: $maKhuVuc)');
      }

      final response = await _apiService.dio.get(
        url,
        queryParameters: {
          'ma_khu_vuc': maKhuVuc,
          'page': page,
          'limit': limit,
          'sort': sort,
          'order': order,
        },
      );

      final choResponse = ChoResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      if (AppConfig.enableApiLogging) {
        AppLogger.info('🔍 [ChoService] Parsed ${choResponse.data.length} cho');
      }
      return choResponse;
    } on DioException catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [ChoService] DioException: ${e.type} - ${e.message}');
      }
      rethrow;
    } catch (e, stackTrace) {
      AppLogger.error('❌ [ChoService] Error', e, stackTrace);
      rethrow;
    }
  }
}
