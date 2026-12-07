import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../dependency/injection.dart';
import '../models/cart_response.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

/// Service để fetch thông tin giỏ hàng từ API
class CartApiService {
  final ApiService _apiService;
  final AuthService _authService;

  CartApiService({ApiService? apiService, AuthService? authService})
      : _apiService = apiService ?? getIt<ApiService>(),
        _authService = authService ?? getIt<AuthService>();

  /// Thêm sản phẩm vào giỏ hàng
  Future<AddToCartResponse> addToCart({
    required String maNguyenLieu,
    required String maGianHang,
    required double soLuong,
    String maCho = 'C01',
  }) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('🛒 [CART API] Adding item to cart: $maNguyenLieu');
    }

    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final buyerId = await _authService.getBuyerId();
      if (buyerId == null) throw Exception('Buyer ID not found');

      final requestBody = {
        'ingredient_id': maNguyenLieu,
        'stall_id': maGianHang,
        'cart_quantity': soLuong == soLuong.toInt() ? soLuong.toInt() : soLuong,
      };

      final response = await _apiService.dio.post(
        '/buyer/cart/items',
        queryParameters: {'buyer_id': buyerId},
        data: requestBody,
      );

      final result = AddToCartResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      if (!result.success) {
        throw Exception(result.message ?? 'Không thể thêm vào giỏ hàng');
      }
      return result;
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [CART API] Add to cart error: $e');
      }
      rethrow;
    }
  }

  /// Update item quantity in cart
  Future<void> updateCartItem({
    required String ingredientId,
    required String stallId,
    required String cartId,
    required num quantity,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      await _apiService.dio.put(
        '/buyer/cart/',
        queryParameters: {
          'cart_id': cartId,
          'ingredient_id': ingredientId,
          'stall_id': stallId,
        },
        data: {'cart_quantity': quantity},
      );
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [CART API] Update item error: $e');
      }
      rethrow;
    }
  }

  /// Add dish to cart
  Future<AddToCartResponse> addDishToCart({
    required String dishId,
    required String marketId,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final buyerId = await _authService.getBuyerId();
      if (buyerId == null) throw Exception('Buyer ID not found');

      final response = await _apiService.dio.post(
        '/buyer/cart/dishes',
        queryParameters: {'buyer_id': buyerId},
        data: {
          'dish_id': dishId,
          'market_id': marketId,
        },
      );

      final result = AddToCartResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      if (!result.success) {
        throw Exception(result.message ?? 'Failed to add dish to cart');
      }
      return result;
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [CART API] Add dish error: $e');
      }
      rethrow;
    }
  }

  /// Checkout giỏ hàng với các items đã chọn
  Future<CheckoutResponse> checkout({
    required List<Map<String, String>> selectedItems,
    String? paymentMethod,
    Map<String, String>? recipient,
    String? deliveryAddress,
    String timeSlotId = '1',
  }) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('💳 [CART API] Checkout with ${selectedItems.length} items');
    }

    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final buyerId = await _authService.getBuyerId();
      if (buyerId == null) throw Exception('Buyer ID not found');

      final requestBody = <String, dynamic>{
        'selected_items': selectedItems,
        if (paymentMethod != null) 'payment_method': paymentMethod,
        if (recipient != null) ...{
          'recipient': recipient,
          'delivery_address': deliveryAddress ?? recipient['address'] ?? '',
        },
        'time_slot_id': timeSlotId,
      };

      final response = await _apiService.dio.post(
        '/buyer/cart/checkout',
        queryParameters: {'buyer_id': buyerId},
        data: requestBody,
      );

      return CheckoutResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [CART API] Checkout error: $e');
      }
      rethrow;
    }
  }

  /// Fetch thông tin giỏ hàng
  Future<CartResponse> getCart() async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('🛒 [CART API] Fetching cart data');
    }

    try {
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final buyerId = await _authService.getBuyerId();
      if (buyerId == null) {
        throw Exception('Buyer ID not found');
      }

      final response = await _apiService.dio.get(
        '/buyer/cart/',
        queryParameters: {'buyer_id': buyerId},
      );

      final cartResponse = CartResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      if (AppConfig.enableApiLogging) {
        AppLogger.info('✅ [CART API] Success - ${cartResponse.cart.soMatHang} items');
      }
      return cartResponse;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        if (AppConfig.enableApiLogging) {
          AppLogger.info('🛒 [CART API] Cart is empty (404)');
        }
        return CartResponse(
          success: true,
          cart: CartSummary(
            maDonHang: '',
            tongTien: 0,
            tongTienGoc: 0,
            tietKiem: 0,
            soMatHang: 0,
          ),
          items: const [],
        );
      }
      rethrow;
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [CART API] Error: $e');
      }
      rethrow;
    }
  }

  /// Xóa sản phẩm khỏi giỏ hàng
  Future<DeleteCartItemResponse> deleteCartItem({
    required String maNguyenLieu,
    required String maGianHang,
    String? cartId,
  }) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('🗑️ [CART API] Deleting item: $maNguyenLieu from shop: $maGianHang');
    }

    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response = await _apiService.dio.delete(
        '/buyer/cart/',
        queryParameters: {
          'cart_id': cartId ?? '',
          'ingredient_id': maNguyenLieu,
          'stall_id': maGianHang,
        },
      );

      if (response.data == null ||
          (response.data is String && (response.data as String).isEmpty)) {
        return DeleteCartItemResponse(
          success: true,
          message: 'Item deleted successfully',
        );
      }
      return DeleteCartItemResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [CART API] Delete item error: $e');
      }
      rethrow;
    }
  }
}
