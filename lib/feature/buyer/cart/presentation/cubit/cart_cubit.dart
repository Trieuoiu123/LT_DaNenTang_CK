import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../../core/utils/app_logger.dart';
import '../../../../../core/config/app_config.dart';
import '../../../../../core/services/cart_api_service.dart';
import '../../../../../core/services/nguyen_lieu_service.dart';
import '../../../../../core/dependency/injection.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../domain/usecases/cart_usecases.dart';

part 'cart_state.dart';

/// Cart Cubit quản lý logic nghiệp vụ của giỏ hàng
class CartCubit extends Cubit<CartState> {
  final CartApiService _cartApiService;
  final NguyenLieuService _nguyenLieuService;
  final GetCartUseCase? _getCartUseCase;
  final UpdateCartItemUseCase? _updateCartItemUseCase;
  final RemoveCartItemUseCase? _removeCartItemUseCase;
  final CheckoutCartUseCase? _checkoutCartUseCase;

  List<CartItem> _cartItems = [];
  Set<String> _selectedItemIds = {};
  String? _cartId;

  CartCubit({
    CartApiService? cartApiService,
    NguyenLieuService? nguyenLieuService,
    GetCartUseCase? getCartUseCase,
    UpdateCartItemUseCase? updateCartItemUseCase,
    RemoveCartItemUseCase? removeCartItemUseCase,
    CheckoutCartUseCase? checkoutCartUseCase,
  })  : _cartApiService = cartApiService ?? getIt<CartApiService>(),
        _nguyenLieuService = nguyenLieuService ?? getIt<NguyenLieuService>(),
        _getCartUseCase = getCartUseCase ??
            (cartApiService == null && isDependencyRegistered<GetCartUseCase>()
                ? getIt<GetCartUseCase>()
                : null),
        _updateCartItemUseCase = updateCartItemUseCase ??
            (cartApiService == null &&
                    isDependencyRegistered<UpdateCartItemUseCase>()
                ? getIt<UpdateCartItemUseCase>()
                : null),
        _removeCartItemUseCase = removeCartItemUseCase ??
            (cartApiService == null &&
                    isDependencyRegistered<RemoveCartItemUseCase>()
                ? getIt<RemoveCartItemUseCase>()
                : null),
        _checkoutCartUseCase = checkoutCartUseCase ??
            (cartApiService == null &&
                    isDependencyRegistered<CheckoutCartUseCase>()
                ? getIt<CheckoutCartUseCase>()
                : null),
        super(CartInitial());

  Future<void> loadCart() async {
    if (AppConfig.enableApiLogging) AppLogger.info('🎯 [CART] Bắt đầu tải giỏ hàng');

    try {
      emit(CartLoading());
      if (_getCartUseCase != null) {
        final snapshot = await _getCartUseCase(const NoParams());
        _cartId = snapshot.cartId;
        if (isClosed) return;
        _cartItems = snapshot.items
            .map((item) => CartItem(
                  id: item.id,
                  productId: item.ingredientId,
                  shopId: item.stallId,
                  shopName: item.stallName,
                  productName: item.ingredientName,
                  productImage: item.imageUrl,
                  price: item.price,
                  quantity: item.quantity,
                  isSelected: false,
                ))
            .toList();
      } else {
        final cartResponse = await _cartApiService.getCart();
        _cartId = cartResponse.cart.maDonHang;

        if (isClosed) return;

        _cartItems = cartResponse.items.map((item) {
          if (AppConfig.enableApiLogging) {
            AppLogger.info(
                '🛒 [CART] Item: maNguyenLieu=${item.maNguyenLieu}, maGianHang=${item.maGianHang}');
          }
          return CartItem(
            id: '${item.maNguyenLieu}_${item.maGianHang}',
            productId: item.maNguyenLieu,
            shopId: item.maGianHang,
            shopName: item.tenGianHang,
            productName: item.tenNguyenLieu,
            productImage: item.hinhAnh ?? '',
            price: item.giaCuoi,
            quantity: item.soLuong,
            isSelected: false,
          );
        }).toList();
      }

      // Enrich missing images with deduplicated productIds (avoids duplicate N+1 requests)
      final missingIds = _cartItems
          .where((item) => item.productImage.isEmpty)
          .map((item) => item.productId)
          .toSet();
      if (missingIds.isNotEmpty) {
        try {
          final imageMap = <String, String>{};
          await Future.wait(missingIds.map((productId) async {
            try {
              final detail = await _nguyenLieuService.getNguyenLieuDetail(productId);
              final img = detail.data.hinhAnh;
              if (img != null && img.isNotEmpty) {
                imageMap[productId] = img;
              }
            } catch (e) {
              AppLogger.warning('⚠️ [CART] Could not fetch image for $productId: $e');
            }
          }));

          if (isClosed) return;

          if (imageMap.isNotEmpty) {
            _cartItems = _cartItems.map((item) {
              if (item.productImage.isEmpty && imageMap.containsKey(item.productId)) {
                return item.copyWith(productImage: imageMap[item.productId]);
              }
              return item;
            }).toList();
          }
        } catch (e) {
          AppLogger.error('❌ [CART] Error enriching images: $e');
        }
      }
      
      final totalAmount = _calculateTotalAmount();
      final computedTotal = _cartItems.fold<double>(
        0,
        (sum, item) => sum + (item.price * item.quantity),
      );

      if (AppConfig.enableApiLogging) {
        AppLogger.info('✅ [CART] Tải thành công ${_cartItems.length} sản phẩm');
        AppLogger.info('💰 [CART] Tổng tiền: ${computedTotal.toStringAsFixed(0)}đ');
      }

      emit(CartLoaded(
        items: _cartItems,
        totalAmount: totalAmount,
        selectedItemIds: _selectedItemIds,
        apiTotalAmount: computedTotal,
        orderCode: _cartId,
      ));
    } catch (e) {
      if (AppConfig.enableApiLogging) AppLogger.error('❌ [CART] Lỗi khi tải giỏ hàng: ${e.toString()}');
      if (!isClosed) emit(CartFailure(errorMessage: 'Không thể tải giỏ hàng: ${e.toString()}'));
    }
  }

  void toggleItemSelection(String itemId) {
    if (AppConfig.enableApiLogging) AppLogger.info('🔘 [CART] Toggle selection cho item: $itemId');

    if (_selectedItemIds.contains(itemId)) {
      _selectedItemIds.remove(itemId);
    } else {
      _selectedItemIds.add(itemId);
    }

    _cartItems = _cartItems.map((item) {
      if (item.id == itemId) return item.copyWith(isSelected: !item.isSelected);
      return item;
    }).toList();

    emit(CartLoaded(items: _cartItems, totalAmount: _calculateTotalAmount(), selectedItemIds: _selectedItemIds));
  }

  void toggleSelectAll() {
    if (AppConfig.enableApiLogging) AppLogger.info('🔘 [CART] Toggle select all');

    final allSelected = _selectedItemIds.length == _cartItems.length;

    if (allSelected) {
      _selectedItemIds.clear();
      _cartItems = _cartItems.map((item) => item.copyWith(isSelected: false)).toList();
    } else {
      _selectedItemIds = _cartItems.map((item) => item.id).toSet();
      _cartItems = _cartItems.map((item) => item.copyWith(isSelected: true)).toList();
    }

    emit(CartLoaded(items: _cartItems, totalAmount: _calculateTotalAmount(), selectedItemIds: _selectedItemIds));
  }

  Future<void> updateQuantity(String itemId, int newQuantity) async {
    if (newQuantity <= 0) { await removeItem(itemId); return; }
    if (AppConfig.enableApiLogging) AppLogger.info('🔢 [CART] Cập nhật số lượng item $itemId: $newQuantity');

    try {
      emit(CartUpdating());

      final item = _cartItems.firstWhere((i) => i.id == itemId);

      if (_updateCartItemUseCase != null) {
        await _updateCartItemUseCase(UpdateCartItemParams(
          ingredientId: item.productId,
          stallId: item.shopId ?? '',
          cartId: _cartId ?? '',
          quantity: newQuantity,
        ));
      } else {
        await _cartApiService.updateCartItem(
          ingredientId: item.productId,
          stallId: item.shopId ?? '',
          cartId: _cartId ?? '',
          quantity: newQuantity,
        );
      }

      _cartItems = _cartItems.map((item) {
        if (item.id == itemId) return item.copyWith(quantity: newQuantity);
        return item;
      }).toList();

      emit(CartLoaded(items: _cartItems, totalAmount: _calculateTotalAmount(), selectedItemIds: _selectedItemIds));
    } catch (e) {
      if (AppConfig.enableApiLogging) AppLogger.error('❌ [CART] Lỗi khi cập nhật số lượng: ${e.toString()}');
      emit(CartFailure(errorMessage: 'Không thể cập nhật số lượng: ${e.toString()}'));
    }
  }

  Future<void> removeItem(String itemId) async {
    if (AppConfig.enableApiLogging) AppLogger.info('🗑️ [CART] Xóa item: $itemId');

    try {
      final item = _cartItems.firstWhere(
        (item) => item.id == itemId,
        orElse: () => throw Exception('Không tìm thấy sản phẩm'),
      );

      if (_removeCartItemUseCase != null) {
        await _removeCartItemUseCase(RemoveCartItemParams(
          ingredientId: item.productId,
          stallId: item.shopId ?? '',
          cartId: _cartId,
        ));
      } else {
        await _cartApiService.deleteCartItem(
          maNguyenLieu: item.productId,
          maGianHang: item.shopId ?? '',
          cartId: _cartId,
        );
      }

      _cartItems = _cartItems.where((item) => item.id != itemId).toList();
      _selectedItemIds.remove(itemId);

      emit(CartItemRemoved());
      await Future.delayed(const Duration(milliseconds: 300));
      emit(CartLoaded(items: _cartItems, totalAmount: _calculateTotalAmount(), selectedItemIds: _selectedItemIds));
    } catch (e) {
      if (AppConfig.enableApiLogging) AppLogger.error('❌ [CART] Lỗi khi xóa sản phẩm: ${e.toString()}');
      emit(CartFailure(errorMessage: 'Không thể xóa sản phẩm: ${e.toString()}'));
    }
  }

  Future<String?> checkout() async {
    if (_selectedItemIds.isEmpty) {
      emit(const CartFailure(errorMessage: 'Vui lòng chọn ít nhất một sản phẩm để thanh toán'));
      return null;
    }

    if (AppConfig.enableApiLogging) AppLogger.info('💳 [CART] Bắt đầu thanh toán ${_selectedItemIds.length} sản phẩm');

    try {
      emit(CartCheckoutInProgress());

      final selectedItems = _cartItems
          .where((item) => _selectedItemIds.contains(item.id))
          .map((item) => {'ingredient_id': item.productId, 'stall_id': item.shopId ?? ''})
          .toList();

      if (AppConfig.enableApiLogging) AppLogger.info('💳 [CART] Selected items: $selectedItems');

      final String orderId;
      if (_checkoutCartUseCase != null) {
        orderId = await _checkoutCartUseCase(selectedItems);
      } else {
        final checkoutResponse =
            await _cartApiService.checkout(selectedItems: selectedItems);
        orderId = checkoutResponse.maDonHang;
      }

      if (AppConfig.enableApiLogging) {
        AppLogger.info('🎉 [CART] Checkout thành công! Mã đơn hàng: $orderId');
      }

      emit(const CartCheckoutSuccess(message: '✅ Đặt hàng thành công!'));
      return orderId;
    } catch (e) {
      if (AppConfig.enableApiLogging) AppLogger.error('❌ [CART] Lỗi khi thanh toán: ${e.toString()}');
      emit(CartFailure(errorMessage: 'Không thể thanh toán: ${e.toString()}'));
      return null;
    }
  }

  double _calculateTotalAmount() {
    return _cartItems.where((item) => _selectedItemIds.contains(item.id)).fold(0.0, (sum, item) => sum + item.totalPrice);
  }

  int get selectedItemCount => _selectedItemIds.length;
  int get totalItemCount => _cartItems.length;
  bool get isAllSelected => _selectedItemIds.length == _cartItems.length && _cartItems.isNotEmpty;

  void resetState() {
    _cartItems.clear();
    _selectedItemIds.clear();
    emit(CartInitial());
  }
}
