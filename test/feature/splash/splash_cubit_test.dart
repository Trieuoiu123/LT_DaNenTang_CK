import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/feature/splash/presentation/cubit/splash_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockAuthService();
  });

  group('SplashCubit', () {
    for (final role in ['nguoi_mua', 'nguoi_ban', 'quan_ly_cho']) {
      test('emits SplashAuthenticated when logged in with role $role',
          () async {
        when(() => mockAuthService.isLoggedIn()).thenAnswer((_) async => true);
        when(() => mockAuthService.isTokenExpired())
            .thenAnswer((_) async => false);
        when(() => mockAuthService.getUserRole()).thenAnswer((_) async => role);
        when(() => mockAuthService.isUserApproved())
            .thenAnswer((_) async => true);

        final cubit = SplashCubit(
          authService: mockAuthService,
          splashDelay: Duration.zero,
        );

        final states = <SplashState>[];
        final sub = cubit.stream.listen(states.add);

        await cubit.initialize();
        await Future<void>.delayed(Duration.zero);

        expect(states, [
          isA<SplashLoading>(),
          isA<SplashAuthenticated>()
              .having((s) => s.role, 'role', role),
        ]);
        await sub.cancel();
        await cubit.close();
      });
    }

    test('emits SplashUnauthenticated and logs out when token expired',
        () async {
      when(() => mockAuthService.isLoggedIn()).thenAnswer((_) async => true);
      when(() => mockAuthService.isTokenExpired())
          .thenAnswer((_) async => true);
      when(() => mockAuthService.logout()).thenAnswer((_) async {});

      final cubit = SplashCubit(
        authService: mockAuthService,
        splashDelay: Duration.zero,
      );

      final states = <SplashState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.initialize();
      await Future<void>.delayed(Duration.zero);

      expect(states.last, isA<SplashUnauthenticated>());
      verify(() => mockAuthService.logout()).called(1);
      await sub.cancel();
      await cubit.close();
    });
  });
}
