import 'package:dngo/core/dependency/injection.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/feature/login/presentation/cubit/login_cubit.dart';
import 'package:dngo/feature/login/presentation/screen/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockAuthService mockAuthService;

  setUp(() async {
    await clearDependencies();
    mockAuthService = MockAuthService();
    getIt.registerSingleton<AuthService>(mockAuthService);
  });

  tearDown(() async {
    await clearDependencies();
  });

  group('LoginPage Widget Test', () {
    testWidgets('shows validation error when submitting empty credentials',
        (tester) async {
      final cubit = LoginCubit(authService: mockAuthService);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit,
            child: const LoginView(),
          ),
        ),
      );

      final loginBtn = find.widgetWithText(ElevatedButton, 'Đăng nhập');
      expect(loginBtn, findsOneWidget);

      await tester.tap(loginBtn);
      await tester.pump();

      expect(
        find.text('Vui lòng nhập tên đăng nhập hoặc email'),
        findsOneWidget,
      );
      await cubit.close();
    });

    testWidgets('renders form inputs and displays LoginFailure SnackBar',
        (tester) async {
      when(() => mockAuthService.login(
            username: any(named: 'username'),
            password: any(named: 'password'),
          )).thenThrow(Exception('Sai mật khẩu'));

      final cubit = LoginCubit(authService: mockAuthService);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit,
            child: const LoginView(),
          ),
        ),
      );

      final textFields = find.byType(TextField);
      expect(textFields, findsNWidgets(2));

      await tester.enterText(textFields.at(0), 'buyer1');
      await tester.enterText(textFields.at(1), '123456');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      await cubit.close();
    });

    testWidgets('prefills email field when initialEmail is provided',
        (tester) async {
      getIt.registerFactory<LoginCubit>(
        () => LoginCubit(authService: mockAuthService),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: LoginPage(initialEmail: 'trieuoiuoiu@gmail.com'),
        ),
      );

      expect(find.text('trieuoiuoiu@gmail.com'), findsOneWidget);
    });
  });
}
