import 'package:dngo/core/error/app_exception.dart';
import 'package:dngo/core/usecase/usecase.dart';
import 'package:dngo/feature/admin/approval/domain/entities/pending_account_entity.dart';
import 'package:dngo/feature/admin/approval/domain/usecases/account_approval_usecases.dart';
import 'package:dngo/feature/admin/approval/presentation/cubit/account_approval_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGetPendingAccountsUseCase extends Mock
    implements GetPendingAccountsUseCase {}

class MockApproveAccountUseCase extends Mock implements ApproveAccountUseCase {}

class MockRejectAccountUseCase extends Mock implements RejectAccountUseCase {}

void main() {
  late MockGetPendingAccountsUseCase mockGetPending;
  late MockApproveAccountUseCase mockApprove;
  late MockRejectAccountUseCase mockReject;
  late AccountApprovalCubit cubit;

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    mockGetPending = MockGetPendingAccountsUseCase();
    mockApprove = MockApproveAccountUseCase();
    mockReject = MockRejectAccountUseCase();
    cubit = AccountApprovalCubit(
      getPendingAccounts: mockGetPending,
      approveAccount: mockApprove,
      rejectAccount: mockReject,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  const pendingSeller = PendingAccountEntity(
    uid: 'U_SELLER_1',
    username: 'tieuthuong1',
    fullName: 'Nguyễn Thị Hoa',
    role: 'nguoi_ban',
    phone: '0901234567',
  );

  const pendingShipper = PendingAccountEntity(
    uid: 'U_SHIPPER_1',
    username: 'shipper1',
    fullName: 'Trần Văn Nam',
    role: 'shipper',
    phone: '0909876543',
  );

  group('AccountApprovalCubit', () {
    test('loadPendingAccounts emits Loading then Loaded', () async {
      when(() => mockGetPending(any()))
          .thenAnswer((_) async => [pendingSeller, pendingShipper]);

      final states = <AccountApprovalState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.loadPendingAccounts();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AccountApprovalLoading(),
        const AccountApprovalLoaded(accounts: [pendingSeller, pendingShipper]),
      ]);
    });

    test('approve removes account from loaded list', () async {
      when(() => mockGetPending(any()))
          .thenAnswer((_) async => [pendingSeller, pendingShipper]);
      when(() => mockApprove('U_SELLER_1')).thenAnswer((_) async {});

      await cubit.loadPendingAccounts();
      await cubit.approve('U_SELLER_1');

      expect(
        cubit.state,
        const AccountApprovalLoaded(
          accounts: [pendingShipper],
          actionMessage: 'Đã duyệt tài khoản thành công.',
        ),
      );
      verify(() => mockApprove('U_SELLER_1')).called(1);
    });

    test('loadPendingAccounts emits Error when usecase throws AppException',
        () async {
      when(() => mockGetPending(any())).thenThrow(
        ServerException(message: 'Chức năng duyệt tài khoản yêu cầu kết nối Firebase.'),
      );

      await cubit.loadPendingAccounts();

      expect(
        cubit.state,
        const AccountApprovalError(
          message: 'Chức năng duyệt tài khoản yêu cầu kết nối Firebase.',
        ),
      );
    });
  });
}
