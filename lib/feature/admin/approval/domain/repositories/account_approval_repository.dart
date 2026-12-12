import '../entities/pending_account_entity.dart';

abstract interface class AccountApprovalRepository {
  Future<List<PendingAccountEntity>> getPendingAccounts();

  Future<void> approveAccount(String uid);

  Future<void> rejectAccount(String uid);
}
