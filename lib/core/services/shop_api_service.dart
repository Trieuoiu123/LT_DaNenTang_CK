import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/app_config.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

/// Service để fetch thông tin gian hàng (ưu tiên Cloud Firestore, fallback REST).
class ShopApiService {
  final ApiService? _apiService;
  final AuthService? _authService;
  final FirebaseFirestore? _injectedFirestore;

  ShopApiService({
    ApiService? apiService,
    AuthService? authService,
    FirebaseFirestore? firestore,
  })  : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null),
        _authService = authService ??
            (isDependencyRegistered<AuthService>() ? getIt<AuthService>() : null),
        _injectedFirestore = firestore;

  bool get _useFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  /// Fetch thông tin chi tiết của một gian hàng
  Future<ShopDetailResponse> getShopDetail(String maGianHang) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('🏪 [SHOP API] Fetching shop detail: $maGianHang');
    }

    if (_useFirestore) {
      try {
        final doc =
            await _firestore.collection('stalls').doc(maGianHang).get();
        if (doc.exists && doc.data() != null) {
          final d = doc.data()!;
          return ShopDetailResponse(
            success: true,
            shop: ShopDetail(
              maGianHang: (d['ma_gian_hang'] ?? doc.id).toString(),
              tenGianHang: (d['ten_gian_hang'] ?? 'Gian hàng DNGO').toString(),
              hinhAnh: d['hinh_anh']?.toString(),
              danhGia:
                  (d['danh_gia'] ?? d['rating'] as num?)?.toDouble() ?? 5.0,
              soMatHangBan: (d['so_san_pham'] as num?)?.toInt() ?? 0,
              soDonHangBan: (d['so_don_hang_ban'] as num?)?.toInt() ?? 0,
              diaChi: (d['dia_chi'] ?? d['vi_tri'])?.toString(),
            ),
          );
        }
      } catch (e) {
        AppLogger.warning('⚠️ [SHOP API] Firestore detail fallback: $e');
      }
    }

    try {
      final token = await (_authService ?? getIt<AuthService>()).getToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get('/buyer/shops/$maGianHang');
      final shopResponse = ShopDetailResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );

      if (AppConfig.enableApiLogging) {
        AppLogger.info('✅ [SHOP API] Success - ${shopResponse.shop.maGianHang}');
      }

      return shopResponse;
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [SHOP API] Error: $e');
      }
      rethrow;
    }
  }

  /// Fetch danh sách sản phẩm của gian hàng
  Future<ShopProductsResponse> getShopProducts(String maGianHang) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('🏪 [SHOP API] Fetching shop products: $maGianHang');
    }

    if (_useFirestore) {
      try {
        var snap = await _firestore
            .collection('ingredients')
            .where('ma_gian_hang', isEqualTo: maGianHang)
            .limit(80)
            .get();
        if (snap.docs.isEmpty) {
          snap = await _firestore
              .collection('ingredients')
              .where('stall_id', isEqualTo: maGianHang)
              .limit(80)
              .get();
        }
        final products = snap.docs.map((doc) {
          final d = doc.data();
          return ShopProductItem(
            maNguyenLieu: (d['ma_nguyen_lieu'] ?? doc.id).toString(),
            tenNguyenLieu: (d['ten_nguyen_lieu'] ?? d['name'] ?? '').toString(),
            giaCuoi: ShopProductItem._parseToDouble(d['gia_cuoi'] ?? d['gia']),
            hinhAnh: d['hinh_anh']?.toString(),
            maGianHang: (d['ma_gian_hang'] ?? maGianHang).toString(),
          );
        }).toList();
        return ShopProductsResponse(success: true, products: products);
      } catch (e) {
        AppLogger.warning('⚠️ [SHOP API] Firestore products fallback: $e');
      }
    }

    try {
      final token = await (_authService ?? getIt<AuthService>()).getToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get('/buyer/shops/$maGianHang/products');
      return ShopProductsResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [SHOP API] Error loading products: $e');
      }
      rethrow;
    }
  }
}

/// Response model cho shop detail
class ShopDetailResponse {
  final bool success;
  final ShopDetail shop;

  ShopDetailResponse({
    required this.success,
    required this.shop,
  });

  factory ShopDetailResponse.fromJson(Map<String, dynamic> json) {
    return ShopDetailResponse(
      success: json['success'] ?? false,
      shop: ShopDetail.fromJson(json['shop'] ?? {}),
    );
  }
}

/// Model cho thông tin chi tiết gian hàng
class ShopDetail {
  final String maGianHang;
  final String tenGianHang;
  final String? hinhAnh;
  final double? danhGia;
  final int? soMatHangBan;
  final int? soDonHangBan;
  final String? diaChi;

  ShopDetail({
    required this.maGianHang,
    required this.tenGianHang,
    this.hinhAnh,
    this.danhGia,
    this.soMatHangBan,
    this.soDonHangBan,
    this.diaChi,
  });

  factory ShopDetail.fromJson(Map<String, dynamic> json) {
    return ShopDetail(
      maGianHang: json['ma_gian_hang'] ?? '',
      tenGianHang: json['ten_gian_hang'] ?? '',
      hinhAnh: json['hinh_anh'],
      danhGia: _parseToDouble(json['danh_gia']),
      soMatHangBan: _parseToInt(json['so_mat_hang_ban']),
      soDonHangBan: _parseToInt(json['so_don_hang_ban']),
      diaChi: json['dia_chi'],
    );
  }

  static int _parseToInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _parseToDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}

/// Response model cho shop products
class ShopProductsResponse {
  final bool success;
  final List<ShopProductItem> products;

  ShopProductsResponse({
    required this.success,
    required this.products,
  });

  factory ShopProductsResponse.fromJson(Map<String, dynamic> json) {
    final productsList = json['products'] as List<dynamic>? ?? [];
    return ShopProductsResponse(
      success: json['success'] ?? false,
      products: productsList
          .map((item) => ShopProductItem.fromJson(item))
          .toList(),
    );
  }
}

/// Model cho sản phẩm trong gian hàng
class ShopProductItem {
  final String maNguyenLieu;
  final String tenNguyenLieu;
  final double giaCuoi;
  final String? hinhAnh;
  final String maGianHang;

  ShopProductItem({
    required this.maNguyenLieu,
    required this.tenNguyenLieu,
    required this.giaCuoi,
    this.hinhAnh,
    required this.maGianHang,
  });

  factory ShopProductItem.fromJson(Map<String, dynamic> json) {
    return ShopProductItem(
      maNguyenLieu: json['ma_nguyen_lieu'] ?? '',
      tenNguyenLieu: json['ten_nguyen_lieu'] ?? '',
      giaCuoi: _parseToDouble(json['gia_cuoi']),
      hinhAnh: json['hinh_anh'],
      maGianHang: json['ma_gian_hang'] ?? '',
    );
  }

  static double _parseToDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
