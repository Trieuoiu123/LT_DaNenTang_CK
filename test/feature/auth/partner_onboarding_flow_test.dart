import 'package:dngo/core/config/route_name.dart';
import 'package:dngo/core/dependency/injection.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/feature/admin/approval/domain/entities/pending_account_entity.dart';
import 'package:dngo/feature/auth/data/models/auth_user_model.dart';
import 'package:dngo/feature/auth/domain/entities/auth_user_entity.dart';
import 'package:dngo/feature/auth/domain/usecases/register_usecase.dart';
import 'package:dngo/feature/signup/presentation/cubit/signup_cubit.dart';
import 'package:dngo/feature/signup/presentation/screen/signup_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRegisterUseCase extends Mock implements RegisterUseCase {}

class _MockAuthService extends Mock implements AuthService {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const RegisterParams(
        username: 'fallback',
        password: 'password123',
        fullName: 'Fallback User',
      ),
    );
  });

  group('AuthUserModel & PendingAccountEntity partner fields', () {
    test('AuthUserModel.fromFirestore parses partner approval and stall info',
        () {
      final pendingSeller = AuthUserModel.fromFirestore('U_SELL', {
        'username': 'tieu_thuong',
        'fullName': 'Cô Ba Chợ Bến Thành',
        'role': 'nguoi_ban',
        'approved': false,
        'stallName': 'Sạp Hải Sản Cô Ba',
        'marketId': 'DN01',
      });

      expect(pendingSeller.isApproved, isFalse);
      expect(pendingSeller.stallName, 'Sạp Hải Sản Cô Ba');
      expect(pendingSeller.marketId, 'DN01');

      final approvedSeller = AuthUserModel.fromFirestore('U_SELL_2', {
        'username': 'tieu_thuong_2',
        'fullName': 'Chú Tư',
        'role': 'nguoi_ban',
        'approved': true,
        'stallId': 'GH_U_SELL',
        'marketId': 'C01',
      });

      expect(approvedSeller.isApproved, isTrue);
      expect(approvedSeller.stallId, 'GH_U_SELL');
      expect(approvedSeller.marketId, 'C01');

      final legacySeller = AuthUserModel.fromFirestore('SELLER_001', {
        'username': 'nguoiban',
        'fullName': 'Trần Thị Người Bán',
        'role': 'nguoi_ban',
        'stallId': 'GH01',
      });
      expect(legacySeller.isApproved, isTrue);

      final legacyShipper = AuthUserModel.fromFirestore('SHIPPER_001', {
        'username': 'shipper',
        'fullName': 'Phạm Vĩnh Tường',
        'role': 'shipper',
        'marketId': 'C01',
      });
      expect(legacyShipper.isApproved, isTrue);
    });

    test('PendingAccountEntity.marketName resolves DNGO markets', () {
      const c01 = PendingAccountEntity(
        uid: '1',
        username: 'u1',
        fullName: 'A',
        role: 'nguoi_ban',
        phone: '0901',
        marketId: 'C01',
      );
      const dn01 = PendingAccountEntity(
        uid: '2',
        username: 'u2',
        fullName: 'B',
        role: 'shipper',
        phone: '0902',
        marketId: 'DN01',
      );
      const dn02 = PendingAccountEntity(
        uid: '3',
        username: 'u3',
        fullName: 'C',
        role: 'nguoi_ban',
        phone: '0903',
        marketId: 'DN02',
      );

      expect(c01.marketName, contains('Chợ Bến Thành'));
      expect(dn01.marketName, 'Chợ Hàn');
      expect(dn02.marketName, 'Chợ Bắc Mỹ An');
    });
  });

  group('SignUpCubit & SignUpPage partner onboarding flow', () {
    late _MockRegisterUseCase mockRegisterUseCase;
    late _MockAuthService mockAuthService;

    setUp(() async {
      await getIt.reset();
      mockRegisterUseCase = _MockRegisterUseCase();
      mockAuthService = _MockAuthService();
    });

    tearDown(() async {
      await getIt.reset();
    });

    test('SignUpCubit forwards stallName & selectedMarketId for nguoi_ban',
        () async {
      when(() => mockRegisterUseCase(any())).thenAnswer(
        (_) async => const AuthUserEntity(
          uid: 'UID_P1',
          username: 'seller_cho_han',
          fullName: 'Cô Năm',
          role: 'nguoi_ban',
          isApproved: false,
          stallName: 'Sạp Đồ Khô Cô Năm',
          marketId: 'DN01',
        ),
      );

      final cubit = SignUpCubit(registerUseCase: mockRegisterUseCase);
      cubit.setRole('nguoi_ban');
      cubit.setMarketId('DN01');

      final ok = await cubit.signUp(
        username: 'seller_cho_han',
        password: 'password123',
        confirmPassword: 'password123',
        fullName: 'Cô Năm',
        stallName: 'Sạp Đồ Khô Cô Năm',
      );

      expect(ok, isTrue);
      final captured =
          verify(() => mockRegisterUseCase(captureAny())).captured.single
              as RegisterParams;
      expect(captured.role, 'nguoi_ban');
      expect(captured.marketId, 'DN01');
      expect(captured.stallName, 'Sạp Đồ Khô Cô Năm');

      expect(cubit.state, isA<SignUpSuccess>());
      final successState = cubit.state as SignUpSuccess;
      expect(successState.isApproved, isFalse);
      expect(successState.role, 'nguoi_ban');

      await cubit.close();
    });

    testWidgets(
        'Selecting Người Bán shows market chips + stall field and routes to PartnerPendingScreen when unapproved',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      when(() => mockRegisterUseCase(any())).thenAnswer(
        (_) async => const AuthUserEntity(
          uid: 'UID_SELLER_NEW',
          username: 'seller_moi@example.com',
          fullName: 'Tiểu Thương Mới',
          role: 'nguoi_ban',
          isApproved: false,
          stallName: 'Sạp Rau Cô Út',
          marketId: 'DN02',
        ),
      );

      getIt.registerSingleton<AuthService>(mockAuthService);
      getIt.registerFactory<SignUpCubit>(
        () => SignUpCubit(
          registerUseCase: mockRegisterUseCase,
          authService: mockAuthService,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          routes: {
            '/login': (_) => const Scaffold(body: Text('Login Screen')),
            RouteName.partnerPending: (_) =>
                const Scaffold(body: Text('Partner Pending Screen')),
          },
          home: const SignUpPage(),
        ),
      );

      final sellerOption = find.text('Người Bán');
      await tester.ensureVisible(sellerOption);
      await tester.tap(sellerOption);
      await tester.pump();

      expect(find.text('Chợ Bến Thành'), findsOneWidget);
      expect(find.text('Chợ Hàn'), findsOneWidget);
      expect(find.text('Chợ Bắc Mỹ An'), findsOneWidget);

      final marketChip = find.text('Chợ Bắc Mỹ An');
      await tester.ensureVisible(marketChip);
      await tester.tap(marketChip);
      await tester.pump();

      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(5));

      await tester.enterText(fields.at(0), 'Tiểu Thương Mới');
      await tester.enterText(fields.at(1), 'password123');
      await tester.enterText(fields.at(2), 'password123');
      await tester.enterText(fields.at(3), 'seller_moi@example.com');
      await tester.enterText(fields.at(4), 'Sạp Rau Cô Út');

      final submitBtn = find.widgetWithText(ElevatedButton, 'Đăng ký');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final captured =
          verify(() => mockRegisterUseCase(captureAny())).captured.single
              as RegisterParams;
      expect(captured.role, 'nguoi_ban');
      expect(captured.marketId, 'DN02');
      expect(captured.stallName, 'Sạp Rau Cô Út');
      expect(find.text('Partner Pending Screen'), findsOneWidget);
    });
  });
}
