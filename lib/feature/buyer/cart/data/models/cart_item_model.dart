import '../../../../../core/offline/local_database_service.dart';
import '../../domain/entities/cart_entity.dart';

class CartItemModel extends CartItemEntity {
  const CartItemModel({
    required super.id,
    required super.ingredientId,
    required super.stallId,
    required super.stallName,
    required super.ingredientName,
    super.imageUrl,
    required super.price,
    required super.quantity,
    super.cartId,
  });

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    final ingredientId =
        (json['ingredientId'] ?? json['ma_nguyen_lieu'] ?? '').toString();
    final stallId = (json['stallId'] ?? json['ma_gian_hang'] ?? '').toString();
    return CartItemModel(
      id: (json['id'] ?? '${ingredientId}_$stallId').toString(),
      ingredientId: ingredientId,
      stallId: stallId,
      stallName: (json['stallName'] ?? json['ten_gian_hang'] ?? '').toString(),
      ingredientName:
          (json['ingredientName'] ?? json['ten_nguyen_lieu'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? json['hinh_anh'] ?? '').toString(),
      price: (json['price'] ?? json['gia_cuoi'] as num?)?.toDouble() ?? 0.0,
      quantity: (json['quantity'] ?? json['so_luong'] as num?)?.toInt() ?? 1,
      cartId: json['cartId']?.toString() ?? json['ma_don_hang']?.toString(),
    );
  }

  factory CartItemModel.fromLocalRecord(LocalCartRecord record) {
    return CartItemModel.fromJson({
      'id': record.id,
      'ingredientId': record.ingredientId,
      'stallId': record.stallId,
      ...record.payload,
    });
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ingredientId': ingredientId,
      'stallId': stallId,
      'stallName': stallName,
      'ingredientName': ingredientName,
      'imageUrl': imageUrl,
      'price': price,
      'quantity': quantity,
      if (cartId != null) 'cartId': cartId,
    };
  }
}
