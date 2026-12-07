import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../dependency/injection.dart';
import '../models/seller_order_model.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

/// Service để quản lý đơn hàng của seller
class SellerOrderService {
  final ApiService _apiService;
  final AuthService _authService;

  SellerOrderService({ApiService? apiService, AuthService? authService})
      : _apiService = apiService ?? getIt<ApiService>(),
        _authService = authService ?? getIt<AuthService>();

  /// Lấy danh sách đơn hàng của seller
  Future<SellerOrdersResponse> getOrders({
    int page = 1,
    int limit = 10,
    String? status,
    String? maGianHang,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response = await _apiService.dio.get(
        '/seller/orders',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (status != null) 'status': status,
          if (maGianHang != null) 'ma_gian_hang': maGianHang,
        },
      );

      return SellerOrdersResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('Phiên đăng nhập hết hạn');
      }
      throw Exception('Failed to load orders: ${e.response?.statusCode ?? e.message}');
    }
  }

  /// Lấy chi tiết đơn hàng
  Future<SellerOrderDetailResponse> getOrderDetail(String maDonHang) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response = await _apiService.dio.get('/seller/orders/$maDonHang');
      return SellerOrderDetailResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [SELLER ORDER] Detail error: $e');
      rethrow;
    }
  }

  /// Xác nhận đơn hàng
  Future<ConfirmOrderResponse> confirmOrder(String maDonHang) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response = await _apiService.dio.post('/seller/orders/$maDonHang/confirm');
      return ConfirmOrderResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [SELLER ORDER] Confirm error: $e');
      rethrow;
    }
  }

  /// Lấy danh sách lý do từ chối
  Future<RejectionReasonsResponse> getRejectionReasons() async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response = await _apiService.dio.get('/seller/rejection-reasons');
      return RejectionReasonsResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [SELLER ORDER] Rejection reasons error: $e');
      rethrow;
    }
  }

  /// Từ chối đơn hàng
  Future<RejectOrderResponse> rejectOrder(String maDonHang, {required String reasonCode}) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response = await _apiService.dio.post(
        '/seller/orders/$maDonHang/reject',
        data: {'reason_code': reasonCode},
      );
      return RejectOrderResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [SELLER ORDER] Reject error: $e');
      rethrow;
    }
  }
}
