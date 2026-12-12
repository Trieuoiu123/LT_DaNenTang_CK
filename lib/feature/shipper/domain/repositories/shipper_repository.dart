import '../entities/shipper_entities.dart';

abstract interface class ShipperRepository {
  Future<List<ShipperOrderEntity>> getAvailableOrders({String? marketId});

  Future<List<ShipperOrderEntity>> getMyActiveOrders();

  Future<List<ShipperOrderEntity>> getDeliveryHistory();

  Future<ShipperOrderEntity> acceptOrder(String orderId);

  Future<ShipperOrderEntity> markStallPickedUp({
    required String orderId,
    required String stallId,
  });

  Future<ShipperOrderEntity> startShipping(String orderId);

  Future<ShipperOrderEntity> completeDelivery({
    required String orderId,
    required bool codCollected,
    String note = '',
    String? proofImageUrl,
  });

  Future<void> updateShipperLocation({
    required String orderId,
    required double lat,
    required double lng,
  });

  Future<ShipperOrderEntity> reportDeliveryIssue({
    required String orderId,
    required String reason,
  });

  Future<ShipperWalletSummaryEntity> getWalletSummary();

  Future<CodSettlementEntity> submitCodSettlement({
    required double amount,
    required List<String> orderIds,
    String note = '',
  });
}
