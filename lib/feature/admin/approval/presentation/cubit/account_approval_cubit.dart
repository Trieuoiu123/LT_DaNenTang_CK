import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/dependency/injection.dart';
import '../../../../../core/error/app_exception.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../domain/entities/pending_account_entity.dart';
import '../../domain/usecases/account_approval_usecases.dart';

part 'account_approval_state.dart';

class AccountApprovalCubit extends Cubit<AccountApprovalState> {
  final GetPendingAccountsUseCase _getPendingAccounts;
  final ApproveAccountUseCase _approveAccount;
  final RejectAccountUseCase _rejectAccount;

  AccountApprovalCubit({
    GetPendingAccountsUseCase? getPendingAccounts,
    ApproveAccountUseCase? approveAccount,
    RejectAccountUseCase? rejectAccount,
  })  : _getPendingAccounts =
            getPendingAccounts ?? getIt<GetPendingAccountsUseCase>(),
        _approveAccount = approveAccount ?? getIt<ApproveAccountUseCase>(),
        _rejectAccount = rejectAccount ?? getIt<RejectAccountUseCase>(),
        super(const AccountApprovalInitial());

  Future<void> loadPendingAccounts() async {
    emit(const AccountApprovalLoading());
    try {
      final accounts = await _getPendingAccounts(const NoParams());
      if (!isClosed) {
        emit(AccountApprovalLoaded(accounts: accounts));
      }
    } on AppException catch (e) {
      if (!isClosed) {
        emit(AccountApprovalError(message: e.message));
      }
    } catch (e) {
      if (!isClosed) {
        emit(AccountApprovalError(
          message: 'Không thể tải danh sách tài khoản chờ duyệt: $e',
        ));
      }
    }
  }

  Future<void> approve(String uid) async {
    final current = state;
    if (current is! AccountApprovalLoaded) return;

    emit(AccountApprovalLoaded(
      accounts: current.accounts,
      processingUid: uid,
    ));
    try {
      await _approveAccount(uid);
      if (!isClosed) {
        final remaining = current.accounts.where((a) => a.uid != uid).toList();
        emit(AccountApprovalLoaded(
          accounts: remaining,
          actionMessage: 'Đã duyệt tài khoản thành công.',
        ));
      }
    } on AppException catch (e) {
      if (!isClosed) {
        emit(AccountApprovalLoaded(
          accounts: current.accounts,
          actionMessage: e.message,
          actionIsError: true,
        ));
      }
    } catch (e) {
      if (!isClosed) {
        emit(AccountApprovalLoaded(
          accounts: current.accounts,
          actionMessage: 'Lỗi khi duyệt tài khoản: $e',
          actionIsError: true,
        ));
      }
    }
  }

  Future<void> reject(String uid) async {
    final current = state;
    if (current is! AccountApprovalLoaded) return;

    emit(AccountApprovalLoaded(
      accounts: current.accounts,
      processingUid: uid,
    ));
    try {
      await _rejectAccount(uid);
      if (!isClosed) {
        final remaining = current.accounts.where((a) => a.uid != uid).toList();
        emit(AccountApprovalLoaded(
          accounts: remaining,
          actionMessage: 'Đã từ chối và chuyển tài khoản về Người mua.',
        ));
      }
    } on AppException catch (e) {
      if (!isClosed) {
        emit(AccountApprovalLoaded(
          accounts: current.accounts,
          actionMessage: e.message,
          actionIsError: true,
        ));
      }
    } catch (e) {
      if (!isClosed) {
        emit(AccountApprovalLoaded(
          accounts: current.accounts,
          actionMessage: 'Lỗi khi từ chối tài khoản: $e',
          actionIsError: true,
        ));
      }
    }
  }
}
