import 'package:dngo/core/error/app_exception.dart';
import 'package:dngo/core/services/auth/auth_response.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/feature/login/presentation/cubit/login_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockAuthService mockAuthService;
  late LoginCubit cubit;

  setUp(() {
    mockAuthService = MockAuthService();
    cubit = LoginCubit(authService: mockAuthService);
  });

  tearDown(() async {
    await cubit.close();
  });

  group('LoginCubit', () {
    test('validateEmail accepts valid username and email, rejects invalid', () {
      expect(cubit.validateEmail(''), isNotNull);
      expect(cubit.validateEmail('ab'), isNotNull);
      expect(cubit.validateEmail('buyer_1'), isNull);
      expect(cubit.validateEmail('bad@email'), isNotNull);
      expect(cubit.validateEmail('user@example.com'), isNull);
      expect(cubit.validateEmail(' trieuoiuoiu@gmail.com '), isNull);
    });

    test('login emits LoginValidationError when inputs are invalid', () async {
      final states = <LoginState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.login(email: 'ab', password: '123');
      await Future<void>.delayed(Duration.zero);

      expect(states, hasLength(1));
      expect(states.first, isA<LoginValidationError>());
      verifyNever(() => mockAuthService.login(
            username: any(named: 'username'),
            password: any(named: 'password'),
          ));
      await sub.cancel();
    });

    test('login emits [LoginLoading, LoginSuccess] on valid credentials', () async {
      when(() => mockAuthService.login(
            username: 'buyer1',
            password: 'password123',
          )).thenAnswer((_) async => AuthResponse(
            token: 'token',
            data: UserData.fromJson({
              'sub': 'U01',
              'ma_nguoi_dung': 'U01',
              'ten_dang_nhap': 'buyer1',
              'ten_nguoi_dung': 'Buyer One',
              'vai_tro': 'nguoi_mua',
            }),
          ));

      final states = <LoginState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.login(email: 'buyer1', password: 'password123');
      await Future<void>.delayed(Duration.zero);

      expect(states, [
        isA<LoginLoading>(),
        isA<LoginSuccess>(),
      ]);
      await sub.cancel();
    });

    test('login emits [LoginLoading, LoginFailure] on UnauthorizedException', () async {
      when(() => mockAuthService.login(
            username: 'buyer1',
            password: 'wrongpassword',
          )).thenThrow(UnauthorizedException(message: 'Sai thông tin'));

      final states = <LoginState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.login(email: 'buyer1', password: 'wrongpassword');
      await Future<void>.delayed(Duration.zero);

      expect(states, [
        isA<LoginLoading>(),
        isA<LoginFailure>(),
      ]);
      await sub.cancel();
    });
  });
}
