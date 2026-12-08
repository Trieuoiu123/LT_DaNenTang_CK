import '../../../../../core/offline/local_database_service.dart';
import '../models/cart_item_model.dart';

/// DataSource cục bộ cho Giỏ hàng trên SQLite + hàng đợi đồng bộ `sync_queue`.
class LocalCartDataSource {
  final LocalDatabaseService _localDb;

  LocalCartDataSource(this._localDb);

  Future<List<CartItemModel>> getLocalCart(String userId) async {
    final records = await _localDb.getLocalCartItems(userId: userId);
    return records.map(CartItemModel.fromLocalRecord).toList();
  }

  Future<void> replaceLocalCart(String userId, List<CartItemModel> items) async {
    final records = items
        .map((item) => LocalCartRecord(
              id: item.id,
              userId: userId,
              ingredientId: item.ingredientId,
              stallId: item.stallId,
              payload: item.toJson(),
              updatedAt: DateTime.now(),
              syncStatus: 'synced',
            ))
        .toList();
    await _localDb.replaceLocalCartForUser(userId, records);
  }

  Future<void> saveOfflineAddOrUpdate({
    required String userId,
    required CartItemModel item,
    required String operation,
    String? cartId,
  }) async {
    await _localDb.upsertLocalCartItem(
      LocalCartRecord(
        id: item.id,
        userId: userId,
        ingredientId: item.ingredientId,
        stallId: item.stallId,
        payload: item.toJson(),
        updatedAt: DateTime.now(),
        syncStatus: 'pending',
      ),
    );

    await _localDb.enqueueSyncOperation(
      entityType: 'cart',
      entityId: item.id,
      operation: operation,
      payload: {
        ...item.toJson(),
        if (cartId != null) 'cartId': cartId,
      },
    );
  }

  Future<void> saveOfflineRemove({
    required String itemId,
    required String ingredientId,
    required String stallId,
    String? cartId,
  }) async {
    await _localDb.deleteLocalCartItem(itemId);
    await _localDb.enqueueSyncOperation(
      entityType: 'cart',
      entityId: itemId,
      operation: 'delete',
      payload: {
        'ingredientId': ingredientId,
        'stallId': stallId,
        if (cartId != null) 'cartId': cartId,
      },
    );
  }

  /// Cập nhật hoặc chèn bản ghi đã đồng bộ vào cache cục bộ khi đang online.
  Future<void> upsertSyncedItem(String userId, CartItemModel item) async {
    await _localDb.upsertLocalCartItem(
      LocalCartRecord(
        id: item.id,
        userId: userId,
        ingredientId: item.ingredientId,
        stallId: item.stallId,
        payload: item.toJson(),
        updatedAt: DateTime.now(),
        syncStatus: 'synced',
      ),
    );
  }

  /// Cập nhật số lượng trên cache cục bộ mà không làm mất metadata sản phẩm.
  Future<void> updateSyncedQuantity(
    String userId,
    String itemId,
    int quantity,
  ) async {
    final existing = (await getLocalCart(userId))
        .where((e) => e.id == itemId)
        .firstOrNull;
    if (existing == null) return;
    final updated = CartItemModel(
      id: existing.id,
      ingredientId: existing.ingredientId,
      stallId: existing.stallId,
      stallName: existing.stallName,
      ingredientName: existing.ingredientName,
      imageUrl: existing.imageUrl,
      price: existing.price,
      quantity: quantity,
      cartId: existing.cartId,
    );
    await upsertSyncedItem(userId, updated);
  }

  /// Xóa một bản ghi khỏi cache cục bộ (không đưa vào hàng đợi offline).
  Future<void> removeLocalItem(String itemId) async {
    await _localDb.deleteLocalCartItem(itemId);
  }
}
