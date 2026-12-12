import '../entities/cart_entity.dart';

abstract interface class CartRepository {
  Future<CartSnapshotEntity> getCart();

  Future<void> addToCart({
    required String ingredientId,
    required String stallId,
    required double quantity,
    String stallName = '',
    String ingredientName = '',
    String imageUrl = '',
    double price = 0,
  });

  Future<void> updateQuantity({
    required String ingredientId,
    required String stallId,
    required String cartId,
    required int quantity,
  });

  Future<void> removeItem({
    required String ingredientId,
    required String stallId,
    String? cartId,
  });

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
  });
}
