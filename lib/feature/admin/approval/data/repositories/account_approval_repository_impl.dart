import '../../../../../core/error/app_exception.dart';
import '../../domain/entities/pending_account_entity.dart';
import '../../domain/repositories/account_approval_repository.dart';
import '../datasources/firebase_account_approval_datasource.dart';

class AccountApprovalRepositoryImpl implements AccountApprovalRepository {
  final FirebaseAccountApprovalDataSource? _firebaseDataSource;

  AccountApprovalRepositoryImpl({
    FirebaseAccountApprovalDataSource? firebaseDataSource,
  }) : _firebaseDataSource = firebaseDataSource;

  @override
  Future<List<PendingAccountEntity>> getPendingAccounts() async {
    if (_firebaseDataSource == null) {
      throw ServerException(
        message: 'Chức năng duyệt tài khoản yêu cầu kết nối Firebase.',
      );
    }
    return _firebaseDataSource.getPendingAccounts();
  }

  @override
  Future<void> approveAccount(String uid) async {
    if (_firebaseDataSource == null) {
      throw ServerException(
        message: 'Chức năng duyệt tài khoản yêu cầu kết nối Firebase.',
      );
    }
    await _firebaseDataSource.approveAccount(uid);
  }

  @override
  Future<void> rejectAccount(String uid) async {
    if (_firebaseDataSource == null) {
      throw ServerException(
        message: 'Chức năng duyệt tài khoản yêu cầu kết nối Firebase.',
      );
    }
    await _firebaseDataSource.rejectAccount(uid);
  }
}
