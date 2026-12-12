import '../../../../core/usecase/usecase.dart';
import '../entities/shipper_entities.dart';
import '../repositories/shipper_repository.dart';

class GetAvailableShipperOrdersUseCase
    implements UseCase<List<ShipperOrderEntity>, String?> {
  final ShipperRepository _repository;

  const GetAvailableShipperOrdersUseCase(this._repository);

  @override
  Future<List<ShipperOrderEntity>> call(String? marketId) {
    return _repository.getAvailableOrders(marketId: marketId);
  }
}

class GetMyActiveShipperOrdersUseCase
    implements UseCase<List<ShipperOrderEntity>, NoParams> {
  final ShipperRepository _repository;

  const GetMyActiveShipperOrdersUseCase(this._repository);

  @override
  Future<List<ShipperOrderEntity>> call(NoParams params) {
    return _repository.getMyActiveOrders();
  }
}

class GetShipperHistoryUseCase
    implements UseCase<List<ShipperOrderEntity>, NoParams> {
  final ShipperRepository _repository;

  const GetShipperHistoryUseCase(this._repository);

  @override
  Future<List<ShipperOrderEntity>> call(NoParams params) {
    return _repository.getDeliveryHistory();
  }
}

class AcceptShipperOrderUseCase implements UseCase<ShipperOrderEntity, String> {
  final ShipperRepository _repository;

  const AcceptShipperOrderUseCase(this._repository);

  @override
  Future<ShipperOrderEntity> call(String orderId) {
    return _repository.acceptOrder(orderId);
  }
}

class MarkStallPickedUpParams {
  final String orderId;
  final String stallId;

  const MarkStallPickedUpParams({
    required this.orderId,
    required this.stallId,
  });
}

class MarkStallPickedUpUseCase
    implements UseCase<ShipperOrderEntity, MarkStallPickedUpParams> {
  final ShipperRepository _repository;

  const MarkStallPickedUpUseCase(this._repository);

  @override
  Future<ShipperOrderEntity> call(MarkStallPickedUpParams params) {
    return _repository.markStallPickedUp(
      orderId: params.orderId,
      stallId: params.stallId,
    );
  }
}

class StartShippingUseCase implements UseCase<ShipperOrderEntity, String> {
  final ShipperRepository _repository;

  const StartShippingUseCase(this._repository);

  @override
  Future<ShipperOrderEntity> call(String orderId) {
    return _repository.startShipping(orderId);
  }
}

class CompleteDeliveryParams {
  final String orderId;
  final bool codCollected;
  final String note;
  final String? proofImageUrl;

  const CompleteDeliveryParams({
    required this.orderId,
    required this.codCollected,
    this.note = '',
    this.proofImageUrl,
  });
}

class CompleteDeliveryUseCase
    implements UseCase<ShipperOrderEntity, CompleteDeliveryParams> {
  final ShipperRepository _repository;

  const CompleteDeliveryUseCase(this._repository);

  @override
  Future<ShipperOrderEntity> call(CompleteDeliveryParams params) {
    return _repository.completeDelivery(
      orderId: params.orderId,
      codCollected: params.codCollected,
      note: params.note,
      proofImageUrl: params.proofImageUrl,
    );
  }
}

class ReportDeliveryIssueParams {
  final String orderId;
  final String reason;

  const ReportDeliveryIssueParams({
    required this.orderId,
    required this.reason,
  });
}

class ReportDeliveryIssueUseCase
    implements UseCase<ShipperOrderEntity, ReportDeliveryIssueParams> {
  final ShipperRepository _repository;

  const ReportDeliveryIssueUseCase(this._repository);

  @override
  Future<ShipperOrderEntity> call(ReportDeliveryIssueParams params) {
    return _repository.reportDeliveryIssue(
      orderId: params.orderId,
      reason: params.reason,
    );
  }
}

class GetShipperWalletUseCase
    implements UseCase<ShipperWalletSummaryEntity, NoParams> {
  final ShipperRepository _repository;

  const GetShipperWalletUseCase(this._repository);

  @override
  Future<ShipperWalletSummaryEntity> call(NoParams params) {
    return _repository.getWalletSummary();
  }
}

class SubmitCodSettlementParams {
  final double amount;
  final List<String> orderIds;
  final String note;

  const SubmitCodSettlementParams({
    required this.amount,
    required this.orderIds,
    this.note = '',
  });
}

class SubmitCodSettlementUseCase
    implements UseCase<CodSettlementEntity, SubmitCodSettlementParams> {
  final ShipperRepository _repository;

  const SubmitCodSettlementUseCase(this._repository);

  @override
  Future<CodSettlementEntity> call(SubmitCodSettlementParams params) {
    return _repository.submitCodSettlement(
      amount: params.amount,
      orderIds: params.orderIds,
      note: params.note,
    );
  }
}
