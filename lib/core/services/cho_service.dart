import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../dependency/injection.dart';
import '../models/cho_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

class ChoService {
  final ApiService _apiService;

  static final List<ChoModel> _fallbackMarkets = [
    ChoModel(
      maCho: 'C01',
      tenCho: 'Chợ Bến Thành',
      maKhuVuc: 'KV01',
      tenKhuVuc: 'Quận 1, TP. Hồ Chí Minh',
      diaChi: 'Phường Bến Thành, Quận 1, TP. Hồ Chí Minh',
      hinhAnh: 'assets/img/shop_seller_1.png',
      soGianHang: 4,
    ),
    ChoModel(
      maCho: 'DN01',
      tenCho: 'Chợ Hàn',
      maKhuVuc: 'KV02',
      tenKhuVuc: 'Quận Hải Châu, Đà Nẵng',
      diaChi: '119 Trần Phú, Hải Châu, Đà Nẵng',
      hinhAnh: 'assets/img/shop_seller_2.png',
      soGianHang: 1,
    ),
    ChoModel(
      maCho: 'DN02',
      tenCho: 'Chợ Bắc Mỹ An',
      maKhuVuc: 'KV03',
      tenKhuVuc: 'Quận Ngũ Hành Sơn, Đà Nẵng',
      diaChi: 'Ngũ Hành Sơn, Đà Nẵng',
      hinhAnh: 'assets/img/ingredient_category_trai_cay-2bc751.png',
      soGianHang: 1,
    ),
  ];

  ChoService([AuthService? _, ApiService? apiService])
      : _apiService = apiService ?? getIt<ApiService>();

  ChoResponse _fallbackChoResponse(String maKhuVuc, int page, int limit) {
    final filtered = maKhuVuc.isEmpty
        ? _fallbackMarkets
        : _fallbackMarkets.where((c) => c.maKhuVuc == maKhuVuc).toList();
    return ChoResponse(
      data: filtered,
      meta: ChoMetaData(
        page: page,
        limit: limit,
        total: filtered.length,
        hasNext: false,
      ),
    );
  }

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
      if (choResponse.data.isNotEmpty) {
        return choResponse;
      }
      return _fallbackChoResponse(maKhuVuc, page, limit);
    } on DioException catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.warning(
          '⚠️ [ChoService] DioException (${e.type}), dùng danh sách chợ mặc định: ${e.message}',
        );
      }
      return _fallbackChoResponse(maKhuVuc, page, limit);
    } catch (e, stackTrace) {
      AppLogger.warning(
        '⚠️ [ChoService] Lỗi tải chợ, dùng danh sách mặc định: $e\n$stackTrace',
      );
      return _fallbackChoResponse(maKhuVuc, page, limit);
    }
  }
}
