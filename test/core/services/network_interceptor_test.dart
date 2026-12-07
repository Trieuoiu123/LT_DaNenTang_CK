import 'package:dio/dio.dart';
import 'package:dngo/core/services/local_storage_service.dart';
import 'package:dngo/core/services/network_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLocalStorageService extends Mock implements LocalStorageService {}

class MockDio extends Mock implements Dio {}

class _FakeRequestHandler extends Fake implements RequestInterceptorHandler {
  RequestOptions? passedOptions;

  @override
  void next(RequestOptions requestOptions) {
    passedOptions = requestOptions;
  }
}

class _FakeErrorHandler extends Fake implements ErrorInterceptorHandler {
  DioException? passedError;

  @override
  void next(DioException err) {
    passedError = err;
  }
}

void main() {
  late MockLocalStorageService mockStorage;
  late MockDio mockDio;
  late bool unauthorizedCalled;
  late NetworkInterceptor interceptor;

  setUp(() {
    mockStorage = MockLocalStorageService();
    mockDio = MockDio();
    unauthorizedCalled = false;
    interceptor = NetworkInterceptor(
      mockStorage,
      mockDio,
      onUnauthorized: () async {
        unauthorizedCalled = true;
      },
    );
  });

  group('NetworkInterceptor', () {
    test('onRequest attaches Bearer token and JSON Content-Type', () async {
      when(() => mockStorage.getToken()).thenAnswer((_) async => 'abc-token');
      final options = RequestOptions(path: '/buyer/cart/');
      final handler = _FakeRequestHandler();

      interceptor.onRequest(options, handler);
      await Future<void>.delayed(Duration.zero);

      expect(handler.passedOptions?.headers['Authorization'], 'Bearer abc-token');
      expect(handler.passedOptions?.headers['Content-Type'], 'application/json');
    });

    test('onRequest preserves FormData without forcing application/json', () async {
      when(() => mockStorage.getToken()).thenAnswer((_) async => 'abc-token');
      final options = RequestOptions(
        path: '/upload/multiple',
        data: FormData.fromMap({'folder': 'uploads'}),
      );
      final handler = _FakeRequestHandler();

      interceptor.onRequest(options, handler);
      await Future<void>.delayed(Duration.zero);

      expect(handler.passedOptions?.headers['Authorization'], 'Bearer abc-token');
      expect(handler.passedOptions?.headers.containsKey('Content-Type'), isFalse);
    });

    test('onError skips refresh & onUnauthorized for /auth/login 401', () async {
      final req = RequestOptions(path: '/auth/login');
      final err = DioException(
        requestOptions: req,
        response: Response(requestOptions: req, statusCode: 401),
        type: DioExceptionType.badResponse,
      );
      final handler = _FakeErrorHandler();

      interceptor.onError(err, handler);
      await Future<void>.delayed(Duration.zero);

      expect(unauthorizedCalled, isFalse);
      expect(handler.passedError, err);
    });

    test('onError triggers onUnauthorized when 401 has no refresh token', () async {
      when(() => mockStorage.getRefreshToken()).thenAnswer((_) async => null);
      final req = RequestOptions(path: '/buyer/cart/');
      final err = DioException(
        requestOptions: req,
        response: Response(requestOptions: req, statusCode: 401),
        type: DioExceptionType.badResponse,
      );
      final handler = _FakeErrorHandler();

      interceptor.onError(err, handler);
      await Future<void>.delayed(Duration.zero);

      expect(unauthorizedCalled, isTrue);
      expect(handler.passedError, err);
    });
  });
}
