import '../config/app_config.dart';
import '../dependency/injection.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

/// Service để xử lý thanh toán VNPay
class VNPayService {
  final ApiService _apiService;
  final AuthService _authService;

  VNPayService({ApiService? apiService, AuthService? authService})
      : _apiService = apiService ?? getIt<ApiService>(),
        _authService = authService ?? getIt<AuthService>();

  /// Get order status để check kết quả thanh toán
  Future<OrderStatusResponse> getOrderStatus(String maDonHang) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('💳 [VNPAY] Getting order status for: $maDonHang');
    }

    try {
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final response = await _apiService.dio.get('/orders/$maDonHang');
      return OrderStatusResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      AppLogger.error('❌ [VNPAY] Error', e);
      rethrow;
    }
  }

  /// Verify payment result từ VNPay callback
  Future<VNPayReturnResponse> verifyPaymentReturn({
    required Map<String, String> queryParams,
  }) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('💳 [VNPAY] Verifying payment return...');
    }

    try {
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final url = '${AppConfig.imageBaseUrl}/vnpay/return';
      final response = await _apiService.dio.get(
        url,
        queryParameters: queryParams,
      );

      return VNPayReturnResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      AppLogger.error('❌ [VNPAY] Error', e);
      rethrow;
    }
  }

  /// Tạo checkout VNPay
  Future<VNPayCheckoutResponse> createVNPayCheckout({
    required String maThanhToan,
    String bankCode = 'NCB',
  }) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('💳 [VNPAY] Creating checkout for: $maThanhToan');
    }

    try {
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final url = '${AppConfig.imageBaseUrl}/vnpay/checkout';
      final response = await _apiService.dio.post(
        url,
        data: {
          'order_id': maThanhToan,
          'bankCode': bankCode,
        },
      );

      return VNPayCheckoutResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      AppLogger.error('❌ [VNPAY] Error', e);
      rethrow;
    }
  }
}

/// Model cho VNPay checkout response
class VNPayCheckoutResponse {
  final bool success;
  final String redirect;
  final String maThanhToan;
  final double amount;

  VNPayCheckoutResponse({
    required this.success,
    required this.redirect,
    required this.maThanhToan,
    required this.amount,
  });

  factory VNPayCheckoutResponse.fromJson(Map<String, dynamic> json) {
    return VNPayCheckoutResponse(
      success: json['success'] ?? false,
      redirect: json['redirect'] ?? '',
      maThanhToan: json['ma_thanh_toan'] ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Model cho Order status response
class OrderStatusResponse {
  final bool success;
  final String maDonHang;
  final String trangThai;
  final String? message;
  final double? tongTien;

  OrderStatusResponse({
    required this.success,
    required this.maDonHang,
    required this.trangThai,
    this.message,
    this.tongTien,
  });

  factory OrderStatusResponse.fromJson(Map<String, dynamic> json) {
    final orderData = json['order'] as Map<String, dynamic>? ?? json;

    return OrderStatusResponse(
      success: json['success'] ?? true,
      maDonHang: orderData['ma_don_hang'] ?? json['ma_don_hang'] ?? '',
      trangThai: orderData['trang_thai'] ?? json['trang_thai'] ?? '',
      message: json['message'],
      tongTien: (orderData['tong_tien'] as num?)?.toDouble() ??
          (json['tong_tien'] as num?)?.toDouble(),
    );
  }

  bool get isPaid => trangThai == 'da_thanh_toan' || trangThai == 'paid';
  bool get isPending => trangThai == 'cho_thanh_toan' || trangThai == 'pending';
  bool get isCancelled => trangThai == 'huy' || trangThai == 'cancelled';
}

/// Model cho VNPay return response (kết quả thanh toán)
class VNPayReturnResponse {
  final bool success;
  final String message;
  final String maDonHang;
  final bool clearCart;

  VNPayReturnResponse({
    required this.success,
    required this.message,
    required this.maDonHang,
    required this.clearCart,
  });

  factory VNPayReturnResponse.fromJson(Map<String, dynamic> json) {
    return VNPayReturnResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      maDonHang: json['ma_don_hang'] ?? '',
      clearCart: json['clear_cart'] ?? false,
    );
  }
}
