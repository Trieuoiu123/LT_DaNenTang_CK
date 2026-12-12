import '../../../buyer/order/domain/entities/order_entity.dart';

class ShipperOrderItemEntity {
  final String ingredientId;
  final String stallId;
  final String stallName;
  final String name;
  final double quantity;
  final double price;
  final String? unit;

  const ShipperOrderItemEntity({
    required this.ingredientId,
    required this.stallId,
    required this.stallName,
    required this.name,
    required this.quantity,
    required this.price,
    this.unit,
  });
}

class ShipperOrderEntity {
  final String orderId;
  final String marketId;
  final String marketName;
  final String buyerName;
  final String buyerPhone;
  final String deliveryAddress;
  final String status;
  final double totalAmount;
  final double deliveryFee;
  final bool isCod;
  final bool codCollected;
  final bool codSettled;
  final List<ShipperOrderItemEntity> items;
  final List<String> stallIds;
  final List<String> pickedUpStallIds;
  final List<OrderTimelineEventEntity> timeline;
  final String? shipperId;
  final String? deliveryNote;
  final double? shipperLat;
  final double? shipperLng;
  final double? deliveryLat;
  final double? deliveryLng;
  final String? proofImageUrl;
  final DateTime? createdAt;

  const ShipperOrderEntity({
    required this.orderId,
    required this.marketId,
    required this.marketName,
    required this.buyerName,
    required this.buyerPhone,
    required this.deliveryAddress,
    required this.status,
    required this.totalAmount,
    this.deliveryFee = 15000,
    required this.isCod,
    this.codCollected = false,
    this.codSettled = false,
    this.items = const [],
    this.stallIds = const [],
    this.pickedUpStallIds = const [],
    this.timeline = const [],
    this.shipperId,
    this.deliveryNote,
    this.shipperLat,
    this.shipperLng,
    this.deliveryLat,
    this.deliveryLng,
    this.proofImageUrl,
    this.createdAt,
  });

  bool get allStallsPickedUp =>
      stallIds.isNotEmpty &&
      stallIds.every((id) => pickedUpStallIds.contains(id));

  ShipperOrderEntity copyWith({
    String? status,
    bool? codCollected,
    bool? codSettled,
    List<String>? pickedUpStallIds,
    List<OrderTimelineEventEntity>? timeline,
    String? shipperId,
    String? deliveryNote,
    double? shipperLat,
    double? shipperLng,
    String? proofImageUrl,
  }) {
    return ShipperOrderEntity(
      orderId: orderId,
      marketId: marketId,
      marketName: marketName,
      buyerName: buyerName,
      buyerPhone: buyerPhone,
      deliveryAddress: deliveryAddress,
      status: status ?? this.status,
      totalAmount: totalAmount,
      deliveryFee: deliveryFee,
      isCod: isCod,
      codCollected: codCollected ?? this.codCollected,
      codSettled: codSettled ?? this.codSettled,
      items: items,
      stallIds: stallIds,
      pickedUpStallIds: pickedUpStallIds ?? this.pickedUpStallIds,
      timeline: timeline ?? this.timeline,
      shipperId: shipperId ?? this.shipperId,
      deliveryNote: deliveryNote ?? this.deliveryNote,
      shipperLat: shipperLat ?? this.shipperLat,
      shipperLng: shipperLng ?? this.shipperLng,
      deliveryLat: deliveryLat,
      deliveryLng: deliveryLng,
      proofImageUrl: proofImageUrl ?? this.proofImageUrl,
      createdAt: createdAt,
    );
  }
}

class CodSettlementEntity {
  final String id;
  final String shipperId;
  final double amount;
  final List<String> orderIds;
  final String note;
  final String status;
  final DateTime createdAt;

  const CodSettlementEntity({
    required this.id,
    required this.shipperId,
    required this.amount,
    required this.orderIds,
    this.note = '',
    this.status = 'da_doi_soat',
    required this.createdAt,
  });
}

class ShipperWalletSummaryEntity {
  final int deliveredCount;
  final double totalEarnings;
  final double pendingCodAmount;
  final double settledCodAmount;
  final List<String> pendingCodOrderIds;
  final List<CodSettlementEntity> settlements;

  const ShipperWalletSummaryEntity({
    required this.deliveredCount,
    required this.totalEarnings,
    required this.pendingCodAmount,
    required this.settledCodAmount,
    this.pendingCodOrderIds = const [],
    this.settlements = const [],
  });
}
