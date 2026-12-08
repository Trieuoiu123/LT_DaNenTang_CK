class OrderSummaryEntity {
  final String orderId;
  final String shopName;
  final double totalAmount;
  final String status;
  final DateTime orderDate;
  final String? paymentStatus;
  final String? paymentMethod;

  const OrderSummaryEntity({
    required this.orderId,
    required this.shopName,
    required this.totalAmount,
    required this.status,
    required this.orderDate,
    this.paymentStatus,
    this.paymentMethod,
  });
}

class OrderItemEntity {
  final String ingredientId;
  final String stallId;
  final String name;
  final double quantity;
  final double price;
  final String? unit;
  final String? imageUrl;

  const OrderItemEntity({
    required this.ingredientId,
    required this.stallId,
    required this.name,
    required this.quantity,
    required this.price,
    this.unit,
    this.imageUrl,
  });
}

class OrderDetailEntity {
  final String orderId;
  final String status;
  final double totalAmount;
  final List<OrderItemEntity> items;

  const OrderDetailEntity({
    required this.orderId,
    required this.status,
    required this.totalAmount,
    required this.items,
  });
}
