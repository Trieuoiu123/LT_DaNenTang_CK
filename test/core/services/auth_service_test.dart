import 'package:dio/dio.dart';
import 'package:dngo/core/error/app_exception.dart';
import 'package:dngo/core/services/api_service.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/core/services/local_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApiService extends Mock implements ApiService {}

class MockDio extends Mock implements Dio {}

class MockLocalStorageService extends Mock implements LocalStorageService {}

void main() {
  late MockApiService mockApiService;
  late MockDio mockDio;
  late MockLocalStorageService mockStorage;
  late AuthService authService;

  setUp(() {
    mockApiService = MockApiService();
    mockDio = MockDio();
    mockStorage = MockLocalStorageService();
    when(() => mockApiService.dio).thenReturn(mockDio);

    when(() => mockStorage.saveToken(any())).thenAnswer((_) async => true);
    when(() => mockStorage.saveUserData(any())).thenAnswer((_) async => true);
    when(() => mockStorage.setBool(any(), any())).thenAnswer((_) async => true);
    when(() => mockStorage.setString(any(), any())).thenAnswer((_) async => true);
    when(() => mockStorage.removeToken()).thenAnswer((_) async => true);
    when(() => mockStorage.removeRefreshToken()).thenAnswer((_) async => true);
    when(() => mockStorage.removeUserData()).thenAnswer((_) async => true);
    when(() => mockStorage.remove(any())).thenAnswer((_) async => true);

    authService = AuthService(
      apiService: mockApiService,
      localStorage: mockStorage,
    );
  });

  tearDown(() {
    authService.dispose();
  });

  group('AuthService', () {
    test('login saves token and user data, and emits authenticated', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
          )).thenAnswer((_) async => Response(
            requestOptions: RequestOptions(path: '/auth/login'),
            statusCode: 200,
            data: {
              'token': 'jwt-token-123',
              'data': {
                'ma_nguoi_dung': 'U01',
                'ten_dang_nhap': 'buyer1',
                'ten_nguoi_dung': 'Buyer One',
                'vai_tro': 'nguoi_mua',
              },
            },
          ));

      when(() => mockDio.get('/auth/me')).thenAnswer((_) async => Response(
            requestOptions: RequestOptions(path: '/auth/me'),
            statusCode: 200,
            data: {
              'data': {'buyer_id': 'B01'},
            },
          ));

      expectLater(
        authService.authStatusStream,
        emits(AuthStatus.authenticated),
      );

      final result = await authService.login(
        username: 'buyer1',
        password: 'secret',
      );

      expect(result.token, 'jwt-token-123');
      verify(() => mockStorage.saveToken('jwt-token-123')).called(1);
      verify(() => mockStorage.saveUserData(any())).called(1);
      verify(() => mockStorage.setString('buyer_id', 'B01')).called(1);
    });

    test('login throws UnauthorizedException on 401 DioException', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
          )).thenThrow(DioException(
        requestOptions: RequestOptions(path: '/auth/login'),
        response: Response(
          requestOptions: RequestOptions(path: '/auth/login'),
          statusCode: 401,
        ),
        type: DioExceptionType.badResponse,
      ));

      expect(
        () => authService.login(username: 'buyer1', password: 'wrong'),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test('logout calls /auth/logout and clears all auth keys', () async {
      when(() => mockStorage.getToken()).thenAnswer((_) async => 'jwt-token-123');
      when(() => mockDio.post('/auth/logout')).thenAnswer((_) async => Response(
            requestOptions: RequestOptions(path: '/auth/logout'),
            statusCode: 200,
          ));

      await authService.logout();

      verify(() => mockDio.post('/auth/logout')).called(1);
      verify(() => mockStorage.removeToken()).called(1);
      verify(() => mockStorage.removeRefreshToken()).called(1);
      verify(() => mockStorage.removeUserData()).called(1);
      verify(() => mockStorage.remove('is_logged_in')).called(1);
      verify(() => mockStorage.remove('login_time')).called(1);
      verify(() => mockStorage.remove('buyer_id')).called(1);
    });

    test('handleUnauthorized clears session and emits unauthenticated', () async {
      when(() => mockStorage.getToken()).thenAnswer((_) async => null);

      expectLater(
        authService.authStatusStream,
        emits(AuthStatus.unauthenticated),
      );

      await authService.handleUnauthorized();

      verify(() => mockStorage.removeToken()).called(1);
    });

    test('getUserRole normalizes seller, buyer, and admin roles', () async {
      when(() => mockStorage.getUserData()).thenAnswer((_) async => {'vai_tro': 'seller'});
      expect(await authService.getUserRole(), 'nguoi_ban');

      when(() => mockStorage.getUserData()).thenAnswer((_) async => {'role': 'buyer'});
      expect(await authService.getUserRole(), 'nguoi_mua');

      when(() => mockStorage.getUserData()).thenAnswer((_) async => {'user_type': 'admin'});
      expect(await authService.getUserRole(), 'quan_ly_cho');
    });
  });
}
