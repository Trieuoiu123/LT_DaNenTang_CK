import 'package:dngo/core/dependency/injection.dart';
import 'package:dngo/core/error/app_exception.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/feature/auth/domain/entities/auth_user_entity.dart';
import 'package:dngo/feature/auth/domain/usecases/register_usecase.dart';
import 'package:dngo/feature/signup/presentation/cubit/signup_cubit.dart';
import 'package:dngo/feature/signup/presentation/screen/signup_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockRegisterUseCase extends Mock implements RegisterUseCase {}

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockRegisterUseCase mockRegisterUseCase;
  late MockAuthService mockAuthService;

  setUpAll(() {
    registerFallbackValue(
      const RegisterParams(
        username: 'fallback',
        password: 'password123',
        fullName: 'Fallback User',
      ),
    );
  });

  setUp(() async {
    await clearDependencies();
    mockRegisterUseCase = MockRegisterUseCase();
    mockAuthService = MockAuthService();
  });

  tearDown(() async {
    await clearDependencies();
  });

  group('SignUpCubit', () {
    test('validates email/username, password, confirmPassword, and name', () {
      final cubit = SignUpCubit(registerUseCase: mockRegisterUseCase);
      addTearDown(cubit.close);

      expect(cubit.validateName(''), isNotNull);
      expect(cubit.validateName('A'), isNotNull);
      expect(cubit.validateName('Nguyễn Văn A'), isNull);

      expect(cubit.validateEmail(''), isNotNull);
      expect(cubit.validateEmail('ab'), isNotNull);
      expect(cubit.validateEmail('buyer_1'), isNull);
      expect(cubit.validateEmail('bad@email'), isNotNull);
      expect(cubit.validateEmail('user@example.com'), isNull);

      expect(cubit.validatePassword('12345'), isNotNull);
      expect(cubit.validatePassword('123456'), isNull);

      expect(cubit.validateConfirmPassword('123456', '654321'), isNotNull);
      expect(cubit.validateConfirmPassword('123456', '123456'), isNull);
    });

    test('prioritizes RegisterUseCase over AuthService when both are provided',
        () async {
      when(() => mockRegisterUseCase(any())).thenAnswer(
        (_) async => const AuthUserEntity(
          uid: 'UID_1',
          username: 'newbuyer@example.com',
          fullName: 'Người Mua Mới',
          role: 'nguoi_mua',
        ),
      );

      final cubit = SignUpCubit(
        registerUseCase: mockRegisterUseCase,
        authService: mockAuthService,
      );
      addTearDown(cubit.close);

      final states = <SignUpState>[];
      final sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      final ok = await cubit.signUp(
        username: 'newbuyer@example.com',
        password: 'password123',
        confirmPassword: 'password123',
        fullName: 'Người Mua Mới',
      );
      await Future<void>.delayed(Duration.zero);

      expect(ok, isTrue);
      expect(states, [isA<SignUpLoading>(), isA<SignUpSuccess>()]);
      verify(() => mockRegisterUseCase(any())).called(1);
      verifyNever(() => mockAuthService.register(
            username: any(named: 'username'),
            password: any(named: 'password'),
            fullName: any(named: 'fullName'),
            role: any(named: 'role'),
            gioiTinh: any(named: 'gioiTinh'),
            sdt: any(named: 'sdt'),
            diaChi: any(named: 'diaChi'),
          ));
    });

    test('emits SignUpFailure when RegisterUseCase throws ConflictException',
        () async {
      when(() => mockRegisterUseCase(any())).thenThrow(
        ConflictException(message: 'Tên đăng nhập hoặc email đã tồn tại!'),
      );

      final cubit = SignUpCubit(registerUseCase: mockRegisterUseCase);
      addTearDown(cubit.close);

      final states = <SignUpState>[];
      final sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      final ok = await cubit.signUp(
        username: 'dup@example.com',
        password: 'password123',
        confirmPassword: 'password123',
        fullName: 'Người Dùng',
      );
      await Future<void>.delayed(Duration.zero);

      expect(ok, isFalse);
      expect(states, [isA<SignUpLoading>(), isA<SignUpFailure>()]);
    });
  });

  group('SignUpPage Widget Test', () {
    testWidgets(
        'uses registered SignUpCubit from getIt (RegisterUseCase) instead of bypassing to AuthService',
        (tester) async {
      when(() => mockRegisterUseCase(any())).thenAnswer(
        (_) async => const AuthUserEntity(
          uid: 'UID_2',
          username: 'firebase_user@example.com',
          fullName: 'Nguyễn Firebase',
          role: 'nguoi_mua',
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
          },
          home: const SignUpPage(),
        ),
      );

      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(4));

      await tester.enterText(fields.at(0), 'Nguyễn Firebase');
      await tester.enterText(fields.at(1), 'password123');
      await tester.enterText(fields.at(2), 'password123');
      await tester.enterText(fields.at(3), 'firebase_user@example.com');

      final submitBtn = find.widgetWithText(ElevatedButton, 'Đăng ký');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      verify(() => mockRegisterUseCase(any())).called(1);
      verifyNever(() => mockAuthService.register(
            username: any(named: 'username'),
            password: any(named: 'password'),
            fullName: any(named: 'fullName'),
            role: any(named: 'role'),
            gioiTinh: any(named: 'gioiTinh'),
            sdt: any(named: 'sdt'),
            diaChi: any(named: 'diaChi'),
          ));
      expect(find.text('Login Screen'), findsOneWidget);
    });

    testWidgets('allows selecting Shipper role and forwards role shipper',
        (tester) async {
      when(() => mockRegisterUseCase(any())).thenAnswer(
        (_) async => const AuthUserEntity(
          uid: 'UID_3',
          username: 'shipper_new@example.com',
          fullName: 'Shipper Mới',
          role: 'shipper',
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
          },
          home: const SignUpPage(),
        ),
      );

      final shipperOption = find.text('Shipper');
      expect(shipperOption, findsOneWidget);
      await tester.ensureVisible(shipperOption);
      await tester.tap(shipperOption);
      await tester.pump();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Shipper Mới');
      await tester.enterText(fields.at(1), 'password123');
      await tester.enterText(fields.at(2), 'password123');
      await tester.enterText(fields.at(3), 'shipper_new@example.com');

      final submitBtn = find.widgetWithText(ElevatedButton, 'Đăng ký');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final captured = verify(() => mockRegisterUseCase(captureAny())).captured;
      expect(captured, hasLength(1));
      final params = captured.single as RegisterParams;
      expect(params.role, 'shipper');
      expect(params.username, 'shipper_new@example.com');
    });
  });
}
