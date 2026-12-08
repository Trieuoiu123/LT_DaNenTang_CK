import '../../domain/entities/order_entity.dart';

class OrderSummaryModel extends OrderSummaryEntity {
  const OrderSummaryModel({
    required super.orderId,
    required super.shopName,
    required super.totalAmount,
    required super.status,
    required super.orderDate,
    super.paymentStatus,
    super.paymentMethod,
  });

  factory OrderSummaryModel.fromJson(Map<String, dynamic> json) {
    return OrderSummaryModel(
      orderId: (json['orderId'] ?? json['ma_don_hang'] ?? '').toString(),
      shopName: (json['shopName'] ?? json['ten_gian_hang'] ?? 'Đơn hàng').toString(),
      totalAmount:
          (json['totalAmount'] ?? json['tong_tien'] as num?)?.toDouble() ?? 0.0,
      status: (json['status'] ?? json['tinh_trang_don_hang'] ?? 'cho_xac_nhan')
          .toString(),
      orderDate: DateTime.tryParse(
            (json['orderDate'] ?? json['thoi_gian_giao_hang'] ?? '').toString(),
          ) ??
          DateTime.now(),
      paymentStatus: json['paymentStatus']?.toString(),
      paymentMethod: json['paymentMethod']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'shopName': shopName,
      'totalAmount': totalAmount,
      'status': status,
      'orderDate': orderDate.toIso8601String(),
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
    };
  }
}
