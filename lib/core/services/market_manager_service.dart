import 'package:flutter/foundation.dart';
import '../dependency/injection.dart';
import '../models/market_info_model.dart';
import '../models/market_map_model.dart';
import '../models/seller_list_model.dart';
import 'api_service.dart';

/// Service để quản lý thông tin chợ cho market manager
class MarketManagerService {
  final ApiService _apiService;

  MarketManagerService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  /// Lấy thông tin chợ của market manager
  Future<MarketInfoResponse> getMarketInfo() async {
    try {
      final response = await _apiService.dio.get('/market-manager/market');
      return MarketInfoResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [MARKET MANAGER] Error: $e');
      rethrow;
    }
  }

  /// Lấy dữ liệu sơ đồ chợ
  Future<MarketMapResponse> getMapData() async {
    try {
      final response = await _apiService.dio.get('/market-manager/map');
      return MarketMapResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [MARKET MAP] Error: $e');
      rethrow;
    }
  }

  /// Cập nhật cấu hình grid sơ đồ chợ
  Future<bool> updateGridConfig({
    required int gridCellWidth,
    required int gridCellHeight,
    required int gridColumns,
    required int gridRows,
  }) async {
    try {
      final response = await _apiService.dio.put(
        '/market-manager/grid-config',
        data: {
          'grid_cell_width': gridCellWidth,
          'grid_cell_height': gridCellHeight,
          'grid_columns': gridColumns,
          'grid_rows': gridRows,
        },
      );
      return response.data['success'] == true;
    } catch (e) {
      debugPrint('❌ [GRID CONFIG] Error: $e');
      rethrow;
    }
  }

  /// Cập nhật vị trí gian hàng trên sơ đồ
  Future<bool> updateStorePosition({
    required String maGianHang,
    required int gridRow,
    required int gridCol,
    int gridFloor = 1,
  }) async {
    try {
      final response = await _apiService.dio.put(
        '/market-manager/map/$maGianHang',
        data: {
          'grid_row': gridRow,
          'grid_col': gridCol,
          'grid_floor': gridFloor,
        },
      );
      return response.data['success'] == true;
    } catch (e) {
      debugPrint('❌ [STORE POSITION] Error: $e');
      rethrow;
    }
  }

  /// Lấy danh sách tiểu thương với phân trang
  Future<SellerListResponse> getSellers({
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final response = await _apiService.dio.get(
        '/market-manager/sellers',
        queryParameters: {'page': page, 'limit': limit},
      );
      return SellerListResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [SELLERS] Error: $e');
      rethrow;
    }
  }

  /// Thêm tiểu thương mới
  Future<bool> addSeller({
    required String tenDangNhap,
    required String matKhau,
    required String tenNguoiDung,
    required String sdt,
    required String diaChi,
    required String gioiTinh,
    required String tenGianHang,
    required String viTri,
  }) async {
    try {
      final response = await _apiService.dio.post(
        '/market-manager/sellers',
        data: {
          'ten_dang_nhap': tenDangNhap,
          'mat_khau': matKhau,
          'ten_nguoi_dung': tenNguoiDung,
          'sdt': sdt,
          'dia_chi': diaChi,
          'gioi_tinh': gioiTinh,
          'ten_gian_hang': tenGianHang,
          'vi_tri': viTri,
        },
      );
      return response.data['success'] == true;
    } catch (e) {
      debugPrint('❌ [ADD SELLER] Error: $e');
      rethrow;
    }
  }
}
