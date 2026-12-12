import '../../../buyer/order/domain/entities/order_entity.dart';
import '../../domain/entities/shipper_entities.dart';

class ShipperOrderItemModel extends ShipperOrderItemEntity {
  const ShipperOrderItemModel({
    required super.ingredientId,
    required super.stallId,
    required super.stallName,
    required super.name,
    required super.quantity,
    required super.price,
    super.unit,
  });

  factory ShipperOrderItemModel.fromJson(Map<String, dynamic> json) {
    return ShipperOrderItemModel(
      ingredientId:
          (json['ingredientId'] ?? json['ma_nguyen_lieu'] ?? '').toString(),
      stallId: (json['stallId'] ?? json['ma_gian_hang'] ?? '').toString(),
      stallName:
          (json['stallName'] ?? json['ten_gian_hang'] ?? 'Gian hàng').toString(),
      name:
          (json['ingredientName'] ?? json['ten_nguyen_lieu'] ?? json['name'] ?? '')
              .toString(),
      quantity:
          ((json['quantity'] ?? json['so_luong']) as num?)?.toDouble() ?? 1,
      price: ((json['price'] ?? json['gia_cuoi']) as num?)?.toDouble() ?? 0,
      unit: (json['unit'] ?? json['don_vi'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ingredientId': ingredientId,
      'stallId': stallId,
      'stallName': stallName,
      'name': name,
      'quantity': quantity,
      'price': price,
      'unit': unit,
    };
  }
}

class ShipperOrderModel extends ShipperOrderEntity {
  const ShipperOrderModel({
    required super.orderId,
    required super.marketId,
    required super.marketName,
    required super.buyerName,
    required super.buyerPhone,
    required super.deliveryAddress,
    required super.status,
    required super.totalAmount,
    super.deliveryFee,
    required super.isCod,
    super.codCollected,
    super.codSettled,
    super.items,
    super.stallIds,
    super.pickedUpStallIds,
    super.timeline,
    super.shipperId,
    super.deliveryNote,
    super.shipperLat,
    super.shipperLng,
    super.deliveryLat,
    super.deliveryLng,
    super.proofImageUrl,
    super.createdAt,
  });

  factory ShipperOrderModel.fromEntity(ShipperOrderEntity e) {
    return ShipperOrderModel(
      orderId: e.orderId,
      marketId: e.marketId,
      marketName: e.marketName,
      buyerName: e.buyerName,
      buyerPhone: e.buyerPhone,
      deliveryAddress: e.deliveryAddress,
      status: e.status,
      totalAmount: e.totalAmount,
      deliveryFee: e.deliveryFee,
      isCod: e.isCod,
      codCollected: e.codCollected,
      codSettled: e.codSettled,
      items: e.items,
      stallIds: e.stallIds,
      pickedUpStallIds: e.pickedUpStallIds,
      timeline: e.timeline,
      shipperId: e.shipperId,
      deliveryNote: e.deliveryNote,
      createdAt: e.createdAt,
    );
  }

  factory ShipperOrderModel.fromJson(Map<String, dynamic> json, {String? id}) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final items = rawItems
        .whereType<Map>()
        .map((m) => ShipperOrderItemModel.fromJson(Map<String, dynamic>.from(m)))
        .toList();

    final rawStallIds = json['stallIds'] as List<dynamic>?;
    final stallIds = rawStallIds != null && rawStallIds.isNotEmpty
        ? rawStallIds.map((e) => e.toString()).toList()
        : items
            .map((e) => e.stallId)
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();

    final rawPicked = json['pickedUpStallIds'] as List<dynamic>? ?? const [];
    final pickedUpStallIds = rawPicked.map((e) => e.toString()).toList();

    final recipient = json['recipient'] is Map
        ? Map<String, dynamic>.from(json['recipient'] as Map)
        : const <String, dynamic>{};

    final paymentMethod =
        (json['paymentMethod'] ?? json['hinh_thuc_thanh_toan'] ?? 'tien_mat')
            .toString();
    final isCod = json['isCod'] is bool
        ? json['isCod'] as bool
        : (paymentMethod == 'tien_mat' || paymentMethod == 'cod');

    final status = (json['status'] ?? 'cho_xac_nhan').toString();
    final createdAt = _parseDate(json['createdAt']);

    final rawTimeline = json['timeline'] as List<dynamic>? ?? const [];
    final parsedTimeline = rawTimeline
        .whereType<Map>()
        .map((e) =>
            OrderTimelineEventEntity.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    final shipperLoc = json['shipperLocation'] is Map
        ? Map<String, dynamic>.from(json['shipperLocation'] as Map)
        : null;

    return ShipperOrderModel(
      orderId: (id ?? json['orderId'] ?? '').toString(),
      marketId: (json['marketId'] ?? 'C01').toString(),
      marketName: (json['marketName'] ?? 'Chợ Bến Thành').toString(),
      buyerName:
          (json['buyerName'] ?? recipient['name'] ?? 'Khách hàng DNGO')
              .toString(),
      buyerPhone:
          (json['buyerPhone'] ?? recipient['phone'] ?? '0912345678').toString(),
      deliveryAddress:
          (json['deliveryAddress'] ?? recipient['address'] ?? 'Quận 1, TP.HCM')
              .toString(),
      status: status,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      deliveryFee: (json['deliveryFee'] as num?)?.toDouble() ?? 15000,
      isCod: isCod,
      codCollected: json['codCollected'] == true,
      codSettled: json['codSettled'] == true,
      items: items,
      stallIds: stallIds,
      pickedUpStallIds: pickedUpStallIds,
      timeline: OrderTimelineBuilder.normalize(
        parsedTimeline,
        currentStatus: status,
        createdAt: createdAt,
      ),
      shipperId: json['shipperId']?.toString(),
      deliveryNote: json['deliveryNote']?.toString(),
      shipperLat: (shipperLoc?['lat'] ?? json['shipperLat'] as num?)?.toDouble(),
      shipperLng: (shipperLoc?['lng'] ?? json['shipperLng'] as num?)?.toDouble(),
      deliveryLat: (json['deliveryLat'] as num?)?.toDouble(),
      deliveryLng: (json['deliveryLng'] as num?)?.toDouble(),
      proofImageUrl: json['proofImageUrl']?.toString(),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'marketId': marketId,
      'marketName': marketName,
      'buyerName': buyerName,
      'buyerPhone': buyerPhone,
      'deliveryAddress': deliveryAddress,
      'status': status,
      'totalAmount': totalAmount,
      'deliveryFee': deliveryFee,
      'isCod': isCod,
      'codCollected': codCollected,
      'codSettled': codSettled,
      'items': items
          .map((e) => ShipperOrderItemModel(
                ingredientId: e.ingredientId,
                stallId: e.stallId,
                stallName: e.stallName,
                name: e.name,
                quantity: e.quantity,
                price: e.price,
                unit: e.unit,
              ).toJson())
          .toList(),
      'stallIds': stallIds,
      'pickedUpStallIds': pickedUpStallIds,
      'timeline': timeline.map((e) => e.toMap()).toList(),
      'shipperId': shipperId,
      'deliveryNote': deliveryNote,
      if (shipperLat != null) 'shipperLat': shipperLat,
      if (shipperLng != null) 'shipperLng': shipperLng,
      if (deliveryLat != null) 'deliveryLat': deliveryLat,
      if (deliveryLng != null) 'deliveryLng': deliveryLng,
      if (proofImageUrl != null) 'proofImageUrl': proofImageUrl,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}

class CodSettlementModel extends CodSettlementEntity {
  const CodSettlementModel({
    required super.id,
    required super.shipperId,
    required super.amount,
    required super.orderIds,
    super.note,
    super.status,
    required super.createdAt,
  });

  factory CodSettlementModel.fromJson(Map<String, dynamic> json, {String? id}) {
    return CodSettlementModel(
      id: (id ?? json['id'] ?? '').toString(),
      shipperId: (json['shipperId'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      orderIds: (json['orderIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      note: (json['note'] ?? '').toString(),
      status: (json['status'] ?? 'da_doi_soat').toString(),
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shipperId': shipperId,
      'amount': amount,
      'orderIds': orderIds,
      'note': note,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

DateTime? _parseDate(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  try {
    // Hỗ trợ Firestore Timestamp không cần import trực tiếp cloud_firestore vào model
    final dynamic toDateResult = (raw as dynamic).toDate();
    if (toDateResult is DateTime) return toDateResult;
  } catch (_) {}
  return DateTime.tryParse(raw.toString());
}
