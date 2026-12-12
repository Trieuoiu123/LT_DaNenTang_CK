import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../feature/buyer/cart/data/datasources/firebase_cart_datasource.dart';
import '../../feature/buyer/cart/data/models/cart_item_model.dart';
import '../config/app_config.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../models/cart_response.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

/// Service để fetch và cập nhật giỏ hàng (ưu tiên Cloud Firestore, fallback REST).
class CartApiService {
  final ApiService? _apiService;
  final AuthService? _authService;
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;

  CartApiService({
    ApiService? apiService,
    AuthService? authService,
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null),
        _authService = authService ??
            (isDependencyRegistered<AuthService>() ? getIt<AuthService>() : null),
        _injectedFirestore = firestore,
        _injectedAuth = firebaseAuth;

  bool get _useFirestore {
    if (_injectedFirestore != null) return true;
    if (!FirebaseBootstrap.isInitialized) return false;
    try {
      return (_injectedAuth ?? FirebaseAuth.instance).currentUser != null;
    } catch (_) {
      return false;
    }
  }

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  FirebaseAuth get _firebaseAuth => _injectedAuth ?? FirebaseAuth.instance;

  FirebaseCartDataSource get _fbDataSource => FirebaseCartDataSource(
        firestore: _firestore,
        auth: _firebaseAuth,
      );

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

    if (_useFirestore) {
      final ds = _fbDataSource;
      final itemId = '${maNguyenLieu}_$maGianHang';
      String ingredientName = maNguyenLieu;
      String stallName = 'Gian hàng DNGO';
      String imageUrl = '';
      double price = 0;

      try {
        final ingDoc =
            await _firestore.collection('ingredients').doc(maNguyenLieu).get();
        if (ingDoc.exists && ingDoc.data() != null) {
          final d = ingDoc.data()!;
          ingredientName = (d['ten_nguyen_lieu'] ?? maNguyenLieu).toString();
          imageUrl = (d['hinh_anh'] ?? '').toString();
          final rawPrice = d['gia_cuoi'] ?? d['gia_goc'];
          price = rawPrice is num
              ? rawPrice.toDouble()
              : double.tryParse(rawPrice?.toString() ?? '') ?? 0;
        }
      } catch (_) {}

      try {
        final stallDoc =
            await _firestore.collection('stalls').doc(maGianHang).get();
        if (stallDoc.exists && stallDoc.data() != null) {
          stallName =
              (stallDoc.data()!['ten_gian_hang'] ?? stallName).toString();
        }
      } catch (_) {}

      int newQty = soLuong.round().clamp(1, 999);
      try {
        final existing = await ds.getItemSnapshot(itemId);
        if (existing != null) {
          final oldQty = (existing.payload['quantity'] as num?)?.toInt() ?? 0;
          newQty = (oldQty + newQty).clamp(1, 999);
        }
      } catch (_) {}

      await ds.upsertItem(CartItemModel(
        id: itemId,
        ingredientId: maNguyenLieu,
        stallId: maGianHang,
        stallName: stallName,
        ingredientName: ingredientName,
        imageUrl: imageUrl,
        price: price,
        quantity: newQty,
      ));

      return AddToCartResponse(
        success: true,
        tongTien: price * newQty,
        tongTienGoc: price * newQty,
        tietKiem: 0,
        message: 'Đã thêm vào giỏ hàng',
      );
    }

    try {
      final auth = _authService ?? getIt<AuthService>();
      final token = await auth.getToken();
      if (token == null) throw Exception('User not logged in');

      final buyerId = await auth.getBuyerId();
      if (buyerId == null) throw Exception('Buyer ID not found');

      final requestBody = {
        'ingredient_id': maNguyenLieu,
        'stall_id': maGianHang,
        'cart_quantity': soLuong == soLuong.toInt() ? soLuong.toInt() : soLuong,
      };

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.post(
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
    if (_useFirestore) {
      await _fbDataSource.updateQuantityOnly(
        '${ingredientId}_$stallId',
        quantity.toInt().clamp(1, 999),
      );
      return;
    }

    try {
      final token = await (_authService ?? getIt<AuthService>()).getToken();
      if (token == null) throw Exception('User not logged in');

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      await dio.put(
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
    if (_useFirestore) {
      final dishDoc = await _firestore.collection('dishes').doc(dishId).get();
      if (!dishDoc.exists || dishDoc.data() == null) {
        return AddToCartResponse(
          success: false,
          message: 'Không tìm thấy món ăn để thêm nguyên liệu',
        );
      }
      final rawItems = dishDoc.data()!['nguyen_lieu'] as List<dynamic>? ?? const [];
      double addedTotal = 0;
      for (final raw in rawItems) {
        if (raw is! Map) continue;
        final ingId = (raw['ma_nguyen_lieu'] ?? '').toString();
        final stalls = raw['gian_hang'] as List<dynamic>? ?? const [];
        final firstStall =
            stalls.isNotEmpty && stalls.first is Map ? stalls.first as Map : null;
        final stallId = (firstStall?['ma_gian_hang'] ?? 'GH01').toString();
        if (ingId.isEmpty) continue;
        final res = await addToCart(
          maNguyenLieu: ingId,
          maGianHang: stallId,
          soLuong: 1,
          maCho: marketId,
        );
        addedTotal += res.tongTien ?? 0;
      }
      return AddToCartResponse(
        success: true,
        tongTien: addedTotal,
        message: 'Đã thêm nguyên liệu của món ăn vào giỏ hàng',
      );
    }

    try {
      final auth = _authService ?? getIt<AuthService>();
      final token = await auth.getToken();
      if (token == null) throw Exception('User not logged in');

      final buyerId = await auth.getBuyerId();
      if (buyerId == null) throw Exception('Buyer ID not found');

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.post(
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

    if (_useFirestore) {
      final ds = _fbDataSource;
      final allItems = await ds.getCartItems();
      final selectedKeys = selectedItems
          .map((e) => '${e['ingredient_id'] ?? ''}_${e['stall_id'] ?? ''}')
          .toSet();
      final matched = allItems
          .where((item) =>
              selectedKeys.contains('${item.ingredientId}_${item.stallId}'))
          .toList();
      final chosen = matched.isNotEmpty ? matched : allItems;
      final orderId = await ds.checkout(
        chosen,
        paymentMethod: paymentMethod ?? 'tien_mat',
        deliveryAddress: deliveryAddress ?? recipient?['address'],
        recipient: recipient,
        timeSlotId: timeSlotId,
      );
      final total = chosen.fold<double>(
        0,
        (acc, item) => acc + item.price * item.quantity,
      );
      return CheckoutResponse(
        success: true,
        maDonHang: orderId,
        maThanhToan: orderId,
        tongTien: total,
        soMatHang: chosen.length,
        itemsCheckout: chosen.length,
        itemsRemaining: (allItems.length - chosen.length).clamp(0, 999),
      );
    }

    try {
      final auth = _authService ?? getIt<AuthService>();
      final token = await auth.getToken();
      if (token == null) throw Exception('User not logged in');

      final buyerId = await auth.getBuyerId();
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

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.post(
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

    if (_useFirestore) {
      final fbItems = await _fbDataSource.getCartItems();
      final items = fbItems
          .map((e) => CartItem(
                maNguyenLieu: e.ingredientId,
                tenNguyenLieu: e.ingredientName,
                maGianHang: e.stallId,
                tenGianHang: e.stallName,
                maCho: 'C01',
                soLuong: e.quantity,
                giaCuoi: e.price,
                thanhTien: e.price * e.quantity,
                hinhAnh: e.imageUrl,
              ))
          .toList();
      final total = items.fold<double>(0, (acc, e) => acc + e.thanhTien);
      return CartResponse(
        success: true,
        cart: CartSummary(
          maDonHang: 'CART_${_firebaseAuth.currentUser?.uid ?? ''}',
          tongTien: total,
          tongTienGoc: total,
          tietKiem: 0,
          soMatHang: items.length,
        ),
        items: items,
      );
    }

    try {
      final auth = _authService ?? getIt<AuthService>();
      final token = await auth.getToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final buyerId = await auth.getBuyerId();
      if (buyerId == null) {
        throw Exception('Buyer ID not found');
      }

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get(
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

    if (_useFirestore) {
      await _fbDataSource.deleteItem('${maNguyenLieu}_$maGianHang');
      return DeleteCartItemResponse(
        success: true,
        message: 'Đã xóa khỏi giỏ hàng',
      );
    }

    try {
      final token = await (_authService ?? getIt<AuthService>()).getToken();
      if (token == null) throw Exception('User not logged in');

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.delete(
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
