import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_constant.dart';
import '../../../../core/dependency/injection.dart';
import '../../../../core/services/auth/auth_service.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/usecases/check_auth_session_usecase.dart';

part 'splash_state.dart';

/// Kết quả kiểm tra authentication
class AuthCheckResult {
  final bool isAuthenticated;
  final String? role; // nguoi_mua, nguoi_ban, shipper hoặc quan_ly_cho
  final bool isApproved;

  AuthCheckResult({
    required this.isAuthenticated,
    this.role,
    this.isApproved = true,
  });
}

/// Splash Cubit quản lý logic nghiệp vụ của màn hình Splash
class SplashCubit extends Cubit<SplashState> {
  final CheckAuthSessionUseCase? _checkAuthSessionUseCase;
  final AuthService? _authService;
  final LocalStorageService? _localStorage;
  final Duration splashDelay;

  SplashCubit({
    CheckAuthSessionUseCase? checkAuthSessionUseCase,
    AuthService? authService,
    LocalStorageService? localStorage,
    this.splashDelay = const Duration(seconds: 2),
  })  : _checkAuthSessionUseCase = checkAuthSessionUseCase ??
            (isDependencyRegistered<CheckAuthSessionUseCase>()
                ? getIt<CheckAuthSessionUseCase>()
                : null),
        _authService = authService ??
            (isDependencyRegistered<AuthService>() ? getIt<AuthService>() : null),
        _localStorage = localStorage ??
            (isDependencyRegistered<LocalStorageService>()
                ? getIt<LocalStorageService>()
                : null),
        super(SplashInitial());

  /// Khởi tạo ứng dụng
  Future<void> initialize() async {
    try {
      emit(SplashLoading());

      if (splashDelay > Duration.zero) {
        await Future.delayed(splashDelay);
      }

      if (isClosed) return;

      await _loadAppConfiguration();
      await _checkAppVersion();
      final authResult = await _checkAuthenticationAndRole();

      if (!isClosed) {
        if (authResult.isAuthenticated && authResult.role != null) {
          debugPrint('[SPLASH] 🚀 Emitting SplashAuthenticated with role: ${authResult.role}');
          emit(SplashAuthenticated(
            role: authResult.role!,
            isApproved: authResult.isApproved,
          ));
        } else {
          debugPrint('[SPLASH] 🚀 Emitting SplashUnauthenticated');
          emit(SplashUnauthenticated());
        }
      }
    } catch (e) {
      if (!isClosed) {
        emit(SplashError(message: e.toString()));
      }
    }
  }

  /// Kiểm tra trạng thái đăng nhập và vai trò người dùng (bao gồm quan_ly_cho)
  Future<AuthCheckResult> _checkAuthenticationAndRole() async {
    try {
      if (_checkAuthSessionUseCase != null) {
        final session = await _checkAuthSessionUseCase(const NoParams());
        return AuthCheckResult(
          isAuthenticated: session.isAuthenticated,
          role: session.role,
          isApproved: session.isApproved,
        );
      }

      final authService = _authService ?? getIt<AuthService>();
      final loggedIn = await authService.isLoggedIn();
      if (!loggedIn) {
        return AuthCheckResult(isAuthenticated: false);
      }

      final isTokenExpired = await authService.isTokenExpired();
      if (isTokenExpired) {
        await authService.logout();
        return AuthCheckResult(isAuthenticated: false);
      }

      final vaiTro = await authService.getUserRole();
      const allowedRoles = {'nguoi_mua', 'nguoi_ban', 'quan_ly_cho', 'shipper'};
      if (vaiTro == null || !allowedRoles.contains(vaiTro)) {
        await authService.logout();
        return AuthCheckResult(isAuthenticated: false);
      }

      bool isApproved = true;
      if (vaiTro == 'nguoi_ban' || vaiTro == 'shipper') {
        try {
          isApproved = await authService.isUserApproved();
        } catch (_) {
          isApproved = true;
        }
      }
      return AuthCheckResult(
        isAuthenticated: true,
        role: vaiTro,
        isApproved: isApproved,
      );
    } catch (e) {
      return AuthCheckResult(isAuthenticated: false);
    }
  }

  /// Tải cấu hình ứng dụng từ LocalStorageService
  Future<void> _loadAppConfiguration() async {
    try {
      final storage = _localStorage;
      if (storage == null) return;
      final savedLang = storage.getString(AppConstant.languageKey);
      if (savedLang == null) {
        await storage.setString(AppConstant.languageKey, AppConstant.defaultLanguage);
      }
    } catch (_) {
      // Không chặn khởi động nếu đọc cấu hình cục bộ lỗi
    }
  }

  /// Ghi nhận phiên bản ứng dụng hiện tại
  Future<void> _checkAppVersion() async {
    try {
      final storage = _localStorage;
      if (storage == null) return;
      await storage.setString('app_version', AppConfig.appVersion);
    } catch (_) {
      // Bỏ qua nếu chưa có storage
    }
  }
}
