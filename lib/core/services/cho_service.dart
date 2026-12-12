import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../models/cho_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

class ChoService {
  final ApiService? _apiService;
  final FirebaseFirestore? _injectedFirestore;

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

  ChoService([
    AuthService? _,
    ApiService? apiService,
    FirebaseFirestore? firestore,
  ])  : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null),
        _injectedFirestore = firestore;

  bool get _useFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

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
    if (_useFirestore) {
      try {
        final snap = await _firestore.collection('markets').limit(50).get();
        if (snap.docs.isNotEmpty) {
          final fallbackByCode = {
            for (final m in _fallbackMarkets) m.maCho: m,
          };
          var items = snap.docs.map((doc) {
            final d = doc.data();
            final maCho = (d['ma_cho'] ?? doc.id).toString();
            final fb = fallbackByCode[maCho];
            return ChoModel(
              maCho: maCho,
              tenCho: (d['ten_cho'] ?? fb?.tenCho ?? 'Chợ DNGO').toString(),
              maKhuVuc: (d['ma_khu_vuc'] ?? fb?.maKhuVuc ?? 'KV01').toString(),
              tenKhuVuc: (d['ten_khu_vuc'] ?? fb?.tenKhuVuc ?? '').toString(),
              diaChi: (d['dia_chi'] ?? fb?.diaChi ?? '').toString(),
              hinhAnh: (d['hinh_anh'] ?? fb?.hinhAnh ?? 'assets/img/shop_seller_1.png')
                  .toString(),
              soGianHang:
                  (d['so_gian_hang'] as num?)?.toInt() ?? fb?.soGianHang ?? 0,
            );
          }).toList();
          if (maKhuVuc.isNotEmpty) {
            items = items.where((c) => c.maKhuVuc == maKhuVuc).toList();
          }
          if (items.isNotEmpty) {
            return ChoResponse(
              data: items,
              meta: ChoMetaData(
                page: page,
                limit: limit,
                total: items.length,
                hasNext: false,
              ),
            );
          }
        }
      } catch (e) {
        AppLogger.warning('⚠️ [ChoService] Firestore fallback: $e');
      }
      return _fallbackChoResponse(maKhuVuc, page, limit);
    }

    try {
      const url = '/buyer/cho';
      if (AppConfig.enableApiLogging) {
        AppLogger.info('🔍 [ChoService] Fetching cho list: $url (maKhuVuc: $maKhuVuc)');
      }

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get(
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
