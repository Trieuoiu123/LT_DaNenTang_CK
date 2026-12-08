import '../../../../../core/usecase/usecase.dart';
import '../entities/order_entity.dart';
import '../repositories/order_repository.dart';

class GetOrdersParams {
  final int page;
  final int limit;

  const GetOrdersParams({this.page = 1, this.limit = 20});
}

class GetOrdersUseCase
    implements UseCase<List<OrderSummaryEntity>, GetOrdersParams> {
  final OrderRepository _repository;

  const GetOrdersUseCase(this._repository);

  @override
  Future<List<OrderSummaryEntity>> call(GetOrdersParams params) {
    return _repository.getOrders(page: params.page, limit: params.limit);
  }
}

class GetOrderDetailUseCase implements UseCase<OrderDetailEntity, String> {
  final OrderRepository _repository;

  const GetOrderDetailUseCase(this._repository);

  @override
  Future<OrderDetailEntity> call(String orderId) {
    return _repository.getOrderDetail(orderId);
  }
}

class CancelOrderUseCase implements UseCase<void, String> {
  final OrderRepository _repository;

  const CancelOrderUseCase(this._repository);

  @override
  Future<void> call(String orderId) {
    return _repository.cancelOrder(orderId);
  }
}

class ReorderUseCase implements UseCase<String, String> {
  final OrderRepository _repository;

  const ReorderUseCase(this._repository);

  @override
  Future<String> call(String orderId) {
    return _repository.reorder(orderId);
  }
}
