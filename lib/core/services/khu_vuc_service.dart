import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../models/khu_vuc_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

class KhuVucService {
  final ApiService? _apiService;

  static final List<KhuVucModel> _fallbackRegions = [
    KhuVucModel(
      maKhuVuc: 'KV01',
      phuong: 'Quận 1, TP. Hồ Chí Minh',
      longitude: 106.6983,
      latitude: 10.7720,
      soCho: 1,
    ),
    KhuVucModel(
      maKhuVuc: 'KV02',
      phuong: 'Quận Hải Châu, Đà Nẵng',
      longitude: 108.2244,
      latitude: 16.0680,
      soCho: 1,
    ),
    KhuVucModel(
      maKhuVuc: 'KV03',
      phuong: 'Quận Ngũ Hành Sơn, Đà Nẵng',
      longitude: 108.2430,
      latitude: 16.0467,
      soCho: 1,
    ),
  ];

  KhuVucService([AuthService? _, ApiService? apiService])
      : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null);

  Future<List<KhuVucModel>> getKhuVucList({
    int page = 1,
    int limit = 12,
    String sort = 'phuong',
    String order = 'asc',
  }) async {
    if (FirebaseBootstrap.isInitialized) {
      return List<KhuVucModel>.from(_fallbackRegions);
    }
    try {
      const url = '/buyer/khu-vuc';
      if (AppConfig.enableApiLogging) {
        AppLogger.info('🔍 [KhuVucService] Fetching khu vuc list: $url');
      }

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get(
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
      if (khuVucResponse.data.isNotEmpty) {
        return khuVucResponse.data;
      }
      return List<KhuVucModel>.from(_fallbackRegions);
    } on DioException catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.warning(
          '⚠️ [KhuVucService] DioException (${e.type}), dùng danh sách khu vực mặc định: ${e.message}',
        );
      }
      return List<KhuVucModel>.from(_fallbackRegions);
    } catch (e, stackTrace) {
      AppLogger.warning(
        '⚠️ [KhuVucService] Lỗi tải khu vực, dùng danh sách mặc định: $e\n$stackTrace',
      );
      return List<KhuVucModel>.from(_fallbackRegions);
    }
  }
}
