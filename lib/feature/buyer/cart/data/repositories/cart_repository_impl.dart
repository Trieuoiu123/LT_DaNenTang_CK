import '../../../../../core/config/firebase_bootstrap.dart';
import '../../../../../core/offline/connectivity_service.dart';
import '../../../../../core/offline/sync_manager.dart';
import '../../../../../core/services/auth/auth_service.dart';
import '../../../../../core/services/cart_api_service.dart';
import '../../domain/entities/cart_entity.dart';
import '../../domain/repositories/cart_repository.dart';
import '../datasources/firebase_cart_datasource.dart';
import '../datasources/local_cart_datasource.dart';
import '../models/cart_item_model.dart';

class CartRepositoryImpl implements CartRepository {
  final FirebaseCartDataSource? _firebaseDataSource;
  final CartApiService _restCartApiService;
  final LocalCartDataSource _localCartDataSource;
  final ConnectivityService _connectivityService;
  final AuthService _authService;
  final SyncManager? _syncManager;
  final bool Function()? _isFirebaseReady;

  CartRepositoryImpl({
    FirebaseCartDataSource? firebaseDataSource,
    required CartApiService restCartApiService,
    required LocalCartDataSource localCartDataSource,
    required ConnectivityService connectivityService,
    required AuthService authService,
    SyncManager? syncManager,
    bool Function()? isFirebaseReady,
  })  : _firebaseDataSource = firebaseDataSource,
        _restCartApiService = restCartApiService,
        _localCartDataSource = localCartDataSource,
        _connectivityService = connectivityService,
        _authService = authService,
        _syncManager = syncManager,
        _isFirebaseReady = isFirebaseReady;

  bool get _useFirebase =>
      (_isFirebaseReady?.call() ?? FirebaseBootstrap.isInitialized) &&
      _firebaseDataSource != null;

  Future<String> _currentUserId() async {
    return (await _authService.getBuyerId()) ?? 'guest';
  }

  @override
  Future<CartSnapshotEntity> getCart() async {
    final userId = await _currentUserId();
    final online = await _connectivityService.isOnline;

    if (!online) {
      final localItems = await _localCartDataSource.getLocalCart(userId);
      return CartSnapshotEntity(
        cartId: 'LOCAL_CART_$userId',
        items: localItems,
        isFromOfflineCache: true,
      );
    }

    try {
      if (_useFirebase) {
        final fbItems = await _firebaseDataSource!.getCartItems();
        await _localCartDataSource.replaceLocalCart(userId, fbItems);
        return CartSnapshotEntity(cartId: 'FB_CART_$userId', items: fbItems);
      }

      final response = await _restCartApiService.getCart();
      final mapped = response.items
          .map((item) => CartItemModel(
                id: '${item.maNguyenLieu}_${item.maGianHang}',
                ingredientId: item.maNguyenLieu,
                stallId: item.maGianHang,
                stallName: item.tenGianHang,
                ingredientName: item.tenNguyenLieu,
                imageUrl: item.hinhAnh ?? '',
                price: item.giaCuoi,
                quantity: item.soLuong,
                cartId: response.cart.maDonHang,
              ))
          .toList();
      await _localCartDataSource.replaceLocalCart(userId, mapped);
      return CartSnapshotEntity(
        cartId: response.cart.maDonHang,
        items: mapped,
      );
    } catch (_) {
      final cached = await _localCartDataSource.getLocalCart(userId);
      if (cached.isNotEmpty) {
        return CartSnapshotEntity(
          cartId: 'LOCAL_CART_$userId',
          items: cached,
          isFromOfflineCache: true,
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> addToCart({
    required String ingredientId,
    required String stallId,
    required double quantity,
    String stallName = '',
    String ingredientName = '',
    String imageUrl = '',
    double price = 0,
  }) async {
    final userId = await _currentUserId();
    final item = CartItemModel(
      id: '${ingredientId}_$stallId',
      ingredientId: ingredientId,
      stallId: stallId,
      stallName: stallName,
      ingredientName: ingredientName,
      imageUrl: imageUrl,
      price: price,
      quantity: quantity.round().clamp(1, 999),
    );

    final online = await _connectivityService.isOnline;
    if (!online) {
      await _localCartDataSource.saveOfflineAddOrUpdate(
        userId: userId,
        item: item,
        operation: 'upsert',
      );
      await _syncManager?.refreshPendingCount(isOnlineOverride: false);
      return;
    }

    if (_useFirebase) {
      await _firebaseDataSource!.upsertItem(item);
      await _localCartDataSource.upsertSyncedItem(userId, item);
      return;
    }

    await _restCartApiService.addToCart(
      maNguyenLieu: ingredientId,
      maGianHang: stallId,
      soLuong: quantity,
    );
  }

  @override
  Future<void> updateQuantity({
    required String ingredientId,
    required String stallId,
    required String cartId,
    required int quantity,
  }) async {
    final userId = await _currentUserId();
    final itemId = '${ingredientId}_$stallId';
    final online = await _connectivityService.isOnline;

    if (!online) {
      final existing = (await _localCartDataSource.getLocalCart(userId))
          .where((e) => e.id == itemId)
          .firstOrNull;
      final updated = CartItemModel(
        id: itemId,
        ingredientId: ingredientId,
        stallId: stallId,
        stallName: existing?.stallName ?? '',
        ingredientName: existing?.ingredientName ?? '',
        imageUrl: existing?.imageUrl ?? '',
        price: existing?.price ?? 0,
        quantity: quantity,
        cartId: cartId,
      );
      await _localCartDataSource.saveOfflineAddOrUpdate(
        userId: userId,
        item: updated,
        operation: 'update',
        cartId: cartId,
      );
      await _syncManager?.refreshPendingCount(isOnlineOverride: false);
      return;
    }

    if (_useFirebase) {
      await _firebaseDataSource!.updateQuantityOnly(itemId, quantity);
      await _localCartDataSource.updateSyncedQuantity(userId, itemId, quantity);
      return;
    }

    await _restCartApiService.updateCartItem(
      ingredientId: ingredientId,
      stallId: stallId,
      cartId: cartId,
      quantity: quantity,
    );
  }

  @override
  Future<void> removeItem({
    required String ingredientId,
    required String stallId,
    String? cartId,
  }) async {
    final itemId = '${ingredientId}_$stallId';
    final online = await _connectivityService.isOnline;

    if (!online) {
      await _localCartDataSource.saveOfflineRemove(
        itemId: itemId,
        ingredientId: ingredientId,
        stallId: stallId,
        cartId: cartId,
      );
      await _syncManager?.refreshPendingCount(isOnlineOverride: false);
      return;
    }

    if (_useFirebase) {
      await _firebaseDataSource!.deleteItem(itemId);
      await _localCartDataSource.removeLocalItem(itemId);
      return;
    }

    await _restCartApiService.deleteCartItem(
      maNguyenLieu: ingredientId,
      maGianHang: stallId,
      cartId: cartId,
    );
  }

  @override
  Future<String> checkout({
    required List<Map<String, String>> selectedItems,
    String paymentMethod = 'tien_mat',
    String? deliveryAddress,
    Map<String, dynamic>? recipient,
    String? timeSlotId,
    double deliveryFee = 0,
    double discountAmount = 0,
    String? voucherCode,
    double? deliveryLat,
    double? deliveryLng,
    double? distanceKm,
    String? marketId,
    String? marketName,
    String? deliveryMode,
  }) async {
    final online = await _connectivityService.isOnline;
    if (!online) {
      throw Exception('Cần kết nối mạng để xác nhận thanh toán đơn hàng.');
    }

    if (_useFirebase) {
      final userId = await _currentUserId();
      var all = await _localCartDataSource.getLocalCart(userId);
      final selectedKeys = selectedItems
          .map((e) => '${e['ingredient_id']}_${e['stall_id']}')
          .toSet();
      var chosen = all.where((e) => selectedKeys.contains(e.id)).toList();
      if (chosen.length < selectedKeys.length) {
        final remoteItems = await _firebaseDataSource!.getCartItems();
        await _localCartDataSource.replaceLocalCart(userId, remoteItems);
        chosen = remoteItems.where((e) => selectedKeys.contains(e.id)).toList();
      }
      final orderId = await _firebaseDataSource!.checkout(
        chosen,
        paymentMethod: paymentMethod,
        deliveryAddress: deliveryAddress,
        recipient: recipient,
        timeSlotId: timeSlotId,
        deliveryFee: deliveryFee,
        discountAmount: discountAmount,
        voucherCode: voucherCode,
        deliveryLat: deliveryLat,
        deliveryLng: deliveryLng,
        distanceKm: distanceKm,
        marketId: marketId,
        marketName: marketName,
        deliveryMode: deliveryMode,
      );
      for (final item in chosen) {
        await _localCartDataSource.removeLocalItem(item.id);
      }
      return orderId;
    }

    final res = await _restCartApiService.checkout(
      selectedItems: selectedItems,
      paymentMethod: paymentMethod,
      recipient: recipient?.map((k, v) => MapEntry(k, v.toString())),
      deliveryAddress: deliveryAddress,
      timeSlotId: timeSlotId ?? '1',
    );
    return res.maDonHang;
  }
}
