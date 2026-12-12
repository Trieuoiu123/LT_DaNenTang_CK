import 'package:dngo/core/error/app_exception.dart';
import 'package:dngo/feature/auth/domain/usecases/send_password_reset_usecase.dart';
import 'package:dngo/feature/forgot_password/presentation/cubit/forgot_password_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSendPasswordResetUseCase extends Mock
    implements SendPasswordResetUseCase {}

void main() {
  late MockSendPasswordResetUseCase mockUseCase;
  late ForgotPasswordCubit cubit;

  setUp(() {
    mockUseCase = MockSendPasswordResetUseCase();
    cubit = ForgotPasswordCubit(sendPasswordResetUseCase: mockUseCase);
  });

  tearDown(() async {
    await cubit.close();
  });

  group('ForgotPasswordCubit', () {
    test('emits Failure when email is invalid without calling usecase', () async {
      await cubit.submit('invalid-email');

      expect(cubit.state, isA<ForgotPasswordFailure>());
      verifyNever(() => mockUseCase(any()));
    });

    test('emits Loading then Success when usecase succeeds', () async {
      when(() => mockUseCase('buyer@gmail.com')).thenAnswer((_) async {});

      final states = <ForgotPasswordState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.submit('  buyer@gmail.com  ');
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const ForgotPasswordLoading(),
        const ForgotPasswordSuccess(email: 'buyer@gmail.com'),
      ]);
      verify(() => mockUseCase('buyer@gmail.com')).called(1);
    });

    test('emits Loading then Failure with message when usecase throws AppException',
        () async {
      when(() => mockUseCase('buyer@dngo.local')).thenThrow(
        ValidationException(
          message: 'Tài khoản nội bộ không có email thật.',
        ),
      );

      await cubit.submit('buyer@dngo.local');

      expect(
        cubit.state,
        const ForgotPasswordFailure(
          message: 'Tài khoản nội bộ không có email thật.',
        ),
      );
    });
  });
}
