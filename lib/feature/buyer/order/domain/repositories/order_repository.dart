import '../entities/order_entity.dart';

abstract interface class OrderRepository {
  Future<List<OrderSummaryEntity>> getOrders({int page = 1, int limit = 20});

  Future<OrderDetailEntity> getOrderDetail(String orderId);

  Future<void> cancelOrder(String orderId);

  Future<String> reorder(String orderId);
}
