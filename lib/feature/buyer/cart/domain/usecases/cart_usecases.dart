import '../../../../../core/usecase/usecase.dart';
import '../entities/cart_entity.dart';
import '../repositories/cart_repository.dart';

class GetCartUseCase implements UseCase<CartSnapshotEntity, NoParams> {
  final CartRepository _repository;

  const GetCartUseCase(this._repository);

  @override
  Future<CartSnapshotEntity> call(NoParams params) => _repository.getCart();
}

class AddToCartParams {
  final String ingredientId;
  final String stallId;
  final double quantity;
  final String stallName;
  final String ingredientName;
  final String imageUrl;
  final double price;

  const AddToCartParams({
    required this.ingredientId,
    required this.stallId,
    required this.quantity,
    this.stallName = '',
    this.ingredientName = '',
    this.imageUrl = '',
    this.price = 0,
  });
}

class AddToCartUseCase implements UseCase<void, AddToCartParams> {
  final CartRepository _repository;

  const AddToCartUseCase(this._repository);

  @override
  Future<void> call(AddToCartParams params) {
    return _repository.addToCart(
      ingredientId: params.ingredientId,
      stallId: params.stallId,
      quantity: params.quantity,
      stallName: params.stallName,
      ingredientName: params.ingredientName,
      imageUrl: params.imageUrl,
      price: params.price,
    );
  }
}

class UpdateCartItemParams {
  final String ingredientId;
  final String stallId;
  final String cartId;
  final int quantity;

  const UpdateCartItemParams({
    required this.ingredientId,
    required this.stallId,
    required this.cartId,
    required this.quantity,
  });
}

class UpdateCartItemUseCase implements UseCase<void, UpdateCartItemParams> {
  final CartRepository _repository;

  const UpdateCartItemUseCase(this._repository);

  @override
  Future<void> call(UpdateCartItemParams params) {
    return _repository.updateQuantity(
      ingredientId: params.ingredientId,
      stallId: params.stallId,
      cartId: params.cartId,
      quantity: params.quantity,
    );
  }
}

class RemoveCartItemParams {
  final String ingredientId;
  final String stallId;
  final String? cartId;

  const RemoveCartItemParams({
    required this.ingredientId,
    required this.stallId,
    this.cartId,
  });
}

class RemoveCartItemUseCase implements UseCase<void, RemoveCartItemParams> {
  final CartRepository _repository;

  const RemoveCartItemUseCase(this._repository);

  @override
  Future<void> call(RemoveCartItemParams params) {
    return _repository.removeItem(
      ingredientId: params.ingredientId,
      stallId: params.stallId,
      cartId: params.cartId,
    );
  }
}

class CheckoutCartUseCase
    implements UseCase<String, List<Map<String, String>>> {
  final CartRepository _repository;

  const CheckoutCartUseCase(this._repository);

  @override
  Future<String> call(List<Map<String, String>> selectedItems) {
    return _repository.checkout(selectedItems: selectedItems);
  }

  Future<String> callWithDetails({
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
  }) {
    return _repository.checkout(
      selectedItems: selectedItems,
      paymentMethod: paymentMethod,
      deliveryAddress: deliveryAddress,
      recipient: recipient,
      timeSlotId: timeSlotId,
      deliveryFee: deliveryFee,
      discountAmount: discountAmount,
      voucherCode: voucherCode,
      deliveryLat: deliveryLat,
      deliveryLng: deliveryLng,
      distanceKm: distanceKm,
      marketId: marketId,
      marketName: marketName,
      deliveryMode: deliveryMode,
    );
  }
}
