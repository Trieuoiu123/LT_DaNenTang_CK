part of 'account_approval_cubit.dart';

abstract class AccountApprovalState extends Equatable {
  const AccountApprovalState();

  @override
  List<Object?> get props => [];
}

class AccountApprovalInitial extends AccountApprovalState {
  const AccountApprovalInitial();
}

class AccountApprovalLoading extends AccountApprovalState {
  const AccountApprovalLoading();
}

class AccountApprovalLoaded extends AccountApprovalState {
  final List<PendingAccountEntity> accounts;
  final String? processingUid;
  final String? actionMessage;
  final bool actionIsError;

  const AccountApprovalLoaded({
    required this.accounts,
    this.processingUid,
    this.actionMessage,
    this.actionIsError = false,
  });

  @override
  List<Object?> get props => [accounts, processingUid, actionMessage, actionIsError];
}

class AccountApprovalError extends AccountApprovalState {
  final String message;

  const AccountApprovalError({required this.message});

  @override
  List<Object?> get props => [message];
}
