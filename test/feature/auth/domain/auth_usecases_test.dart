import 'package:dngo/core/error/app_exception.dart';
import 'package:dngo/core/usecase/usecase.dart';
import 'package:dngo/feature/auth/domain/entities/auth_user_entity.dart';
import 'package:dngo/feature/auth/domain/repositories/auth_repository.dart';
import 'package:dngo/feature/auth/domain/usecases/change_password_usecase.dart';
import 'package:dngo/feature/auth/domain/usecases/check_auth_session_usecase.dart';
import 'package:dngo/feature/auth/domain/usecases/login_usecase.dart';
import 'package:dngo/feature/auth/domain/usecases/logout_usecase.dart';
import 'package:dngo/feature/auth/domain/usecases/register_usecase.dart';
import 'package:dngo/feature/auth/domain/usecases/send_password_reset_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repo;

  setUp(() {
    repo = MockAuthRepository();
  });

  group('Auth Domain UseCases', () {
    test('LoginUseCase delegates to repository.login', () async {
      const expected = AuthUserEntity(
        uid: 'U1',
        username: 'buyer1',
        fullName: 'Buyer One',
        role: 'nguoi_mua',
      );
      when(() => repo.login(username: 'buyer1', password: 'secret'))
          .thenAnswer((_) async => expected);

      final useCase = LoginUseCase(repo);
      final user = await useCase(
        const LoginParams(username: 'buyer1', password: 'secret'),
      );

      expect(user.uid, 'U1');
      expect(user.role, 'nguoi_mua');
    });

    test('RegisterUseCase delegates to repository.register', () async {
      const expected = AuthUserEntity(
        uid: 'U2',
        username: 'seller1',
        fullName: 'Seller One',
        role: 'nguoi_ban',
      );
      when(() => repo.register(
            username: 'seller1',
            password: 'secret',
            fullName: 'Seller One',
            role: 'nguoi_ban',
            gender: 'M',
            phone: '0123456789',
            address: 'Chưa cập nhật',
          )).thenAnswer((_) async => expected);

      final useCase = RegisterUseCase(repo);
      final user = await useCase(const RegisterParams(
        username: 'seller1',
        password: 'secret',
        fullName: 'Seller One',
        role: 'nguoi_ban',
      ));

      expect(user.role, 'nguoi_ban');
    });

    test('CheckAuthSessionUseCase accepts admin role quan_ly_cho', () async {
      when(() => repo.checkSession()).thenAnswer(
        (_) async => const AuthSessionStatusEntity(
          isAuthenticated: true,
          role: 'quan_ly_cho',
        ),
      );

      final useCase = CheckAuthSessionUseCase(repo);
      final session = await useCase(const NoParams());

      expect(session.isAuthenticated, isTrue);
      expect(session.role, 'quan_ly_cho');
    });

    test('LogoutUseCase calls repository.logout', () async {
      when(() => repo.logout()).thenAnswer((_) async {});
      final useCase = LogoutUseCase(repo);

      await useCase(const NoParams());
      verify(() => repo.logout()).called(1);
    });

    test('ChangePasswordUseCase validates password length >= 6 and delegates',
        () async {
      when(() => repo.changePassword(
            oldPassword: 'old123',
            newPassword: 'newpassword123',
          )).thenAnswer((_) async {});

      final useCase = ChangePasswordUseCase(repo);

      expect(
        () => useCase(const ChangePasswordParams(
          oldPassword: 'old123',
          newPassword: '123',
        )),
        throwsA(isA<ValidationException>()),
      );

      await useCase(const ChangePasswordParams(
        oldPassword: 'old123',
        newPassword: 'newpassword123',
      ));
      verify(() => repo.changePassword(
            oldPassword: 'old123',
            newPassword: 'newpassword123',
          )).called(1);
    });

    test('SendPasswordResetUseCase validates email and delegates', () async {
      when(() => repo.sendPasswordResetEmail('user@example.com'))
          .thenAnswer((_) async {});

      final useCase = SendPasswordResetUseCase(repo);

      await expectLater(
        () => useCase('not-an-email'),
        throwsA(isA<ValidationException>()),
      );

      await useCase(' user@example.com ');
      verify(() => repo.sendPasswordResetEmail('user@example.com')).called(1);
    });
  });
}
