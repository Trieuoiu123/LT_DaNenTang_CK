import '../../../../../core/usecase/usecase.dart';
import '../entities/pending_account_entity.dart';
import '../repositories/account_approval_repository.dart';

class GetPendingAccountsUseCase
    implements UseCase<List<PendingAccountEntity>, NoParams> {
  final AccountApprovalRepository _repository;

  const GetPendingAccountsUseCase(this._repository);

  @override
  Future<List<PendingAccountEntity>> call(NoParams params) {
    return _repository.getPendingAccounts();
  }
}

class ApproveAccountUseCase implements UseCase<void, String> {
  final AccountApprovalRepository _repository;

  const ApproveAccountUseCase(this._repository);

  @override
  Future<void> call(String uid) {
    return _repository.approveAccount(uid);
  }
}

class RejectAccountUseCase implements UseCase<void, String> {
  final AccountApprovalRepository _repository;

  const RejectAccountUseCase(this._repository);

  @override
  Future<void> call(String uid) {
    return _repository.rejectAccount(uid);
  }
}
