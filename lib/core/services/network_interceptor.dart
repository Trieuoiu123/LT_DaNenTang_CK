import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../utils/app_logger.dart';
import 'local_storage_service.dart';

/// QueuedInterceptor để xử lý request/response, gắn token và refresh 401 an toàn
class NetworkInterceptor extends QueuedInterceptor {
  final LocalStorageService _localStorageService;
  final Dio _dio;
  final Future<void> Function()? onUnauthorized;
  late final Dio _refreshDio;

  NetworkInterceptor(
    this._localStorageService,
    this._dio, {
    this.onUnauthorized,
  }) {
    _refreshDio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(milliseconds: AppConfig.connectTimeout),
        receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeout),
        sendTimeout: const Duration(milliseconds: AppConfig.sendTimeout),
      ),
    );
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Only attach token if caller did not explicitly provide Authorization
    if (!options.headers.containsKey('Authorization')) {
      final token = await _localStorageService.getToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    // Do not override multipart Content-Type for FormData
    if (options.data is! FormData && !options.headers.containsKey('Content-Type')) {
      options.headers['Content-Type'] = 'application/json';
    }
    options.headers.putIfAbsent('Accept', () => 'application/json');

    if (AppConfig.enableApiLogging) {
      final isAuthEndpoint = options.path.contains('/auth/login') ||
          options.path.contains('/auth/register');
      AppLogger.logRequest(
        options.method,
        options.uri.toString(),
        data: isAuthEndpoint ? null : (options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : null),
      );
    }

    handler.next(options);
  }

  @override
  void onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) {
    if (AppConfig.enableApiLogging) {
      AppLogger.logResponse(
        response.statusCode ?? 0,
        response.requestOptions.uri.toString(),
      );
    }

    handler.next(response);
  }

  @override
  void onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.logApiError(
        err.requestOptions.method,
        err.requestOptions.uri.toString(),
        err.message,
      );
    }

    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;
    final isAuthFlow = path.contains('/auth/login') ||
        path.contains('/auth/register') ||
        path.contains('/auth/refresh');

    if (statusCode == 401 && !isAuthFlow) {
      final refreshed = await _refreshToken(err.requestOptions);
      if (refreshed) {
        try {
          final response = await _dio.fetch(err.requestOptions);
          return handler.resolve(response);
        } on DioException catch (retryErr) {
          return handler.next(retryErr);
        } catch (_) {
          // Fall through to original error
        }
      } else {
        await onUnauthorized?.call();
      }
    }

    handler.next(err);
  }

  /// Refresh token using a dedicated Dio instance without interceptors
  Future<bool> _refreshToken(RequestOptions options) async {
    try {
      final refreshToken = await _localStorageService.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        return false;
      }

      final response = await _refreshDio.post(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
      );

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        final newToken = (data['access_token'] ?? data['token']) as String?;
        final newRefreshToken = data['refresh_token'] as String?;

        if (newToken != null && newToken.isNotEmpty) {
          await _localStorageService.saveToken(newToken);
          if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
            await _localStorageService.saveRefreshToken(newRefreshToken);
          }

          options.headers['Authorization'] = 'Bearer $newToken';
          return true;
        }
      }

      return false;
    } catch (e) {
      AppLogger.error('Failed to refresh token', e);
      return false;
    }
  }
}
