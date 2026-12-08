class CartItemEntity {
  final String id;
  final String ingredientId;
  final String stallId;
  final String stallName;
  final String ingredientName;
  final String imageUrl;
  final double price;
  final int quantity;
  final String? cartId;

  const CartItemEntity({
    required this.id,
    required this.ingredientId,
    required this.stallId,
    required this.stallName,
    required this.ingredientName,
    this.imageUrl = '',
    required this.price,
    required this.quantity,
    this.cartId,
  });

  double get subtotal => price * quantity;
}

class CartSnapshotEntity {
  final String cartId;
  final List<CartItemEntity> items;
  final bool isFromOfflineCache;

  const CartSnapshotEntity({
    required this.cartId,
    required this.items,
    this.isFromOfflineCache = false,
  });
}
