import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/services/auth/auth_service.dart';
import '../../../../core/dependency/injection.dart';

part 'splash_state.dart';

/// Kết quả kiểm tra authentication
class AuthCheckResult {
  final bool isAuthenticated;
  final String? role; // nguoi_mua hoặc nguoi_ban

  AuthCheckResult({required this.isAuthenticated, this.role});
}

/// Splash Cubit quản lý logic nghiệp vụ của màn hình Splash
/// 
/// Chức năng chính:
/// - Kiểm tra trạng thái đăng nhập
/// - Kiểm tra phiên bản ứng dụng
/// - Tải dữ liệu cấu hình ban đầu
/// - Điều hướng đến màn hình phù hợp sau khi hoàn tất
class SplashCubit extends Cubit<SplashState> {
  SplashCubit() : super(SplashInitial());

  /// Khởi tạo ứng dụng
  /// 
  /// Quy trình:
  /// 1. Hiển thị logo và animation (2-3 giây)
  /// 2. Kiểm tra trạng thái đăng nhập
  /// 3. Tải cấu hình và dữ liệu cơ bản
  /// 4. Chuyển đến màn hình phù hợp
  Future<void> initialize() async {
    try {
      emit(SplashLoading());

      // Simulate loading time (minimum 2 seconds for better UX)
      await Future.delayed(const Duration(seconds: 2));

      // Check if cubit is still open before continuing
      if (isClosed) return;

      // TODO: Implement actual initialization logic
      // - Check authentication status
      // - Load user preferences
      // - Initialize services
      // - Check app version
      // - Load initial data

      // Check authentication and role
      final authResult = await _checkAuthenticationAndRole();

      // Check again if cubit is still open before emitting final state
      if (!isClosed) {
        if (authResult.isAuthenticated && authResult.role != null) {
          // Đã đăng nhập với vai trò hợp lệ (nguoi_mua hoặc nguoi_ban)
          debugPrint('[SPLASH] 🚀 Emitting SplashAuthenticated with role: ${authResult.role}');
          emit(SplashAuthenticated(role: authResult.role!));
        } else {
          // Chưa đăng nhập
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

  /// Kiểm tra trạng thái đăng nhập và vai trò người dùng
  Future<AuthCheckResult> _checkAuthenticationAndRole() async {
    try {
      final authService = getIt<AuthService>();
      final loggedIn = await authService.isLoggedIn();

      if (!loggedIn) {
        await _loadAppConfiguration();
        await _checkAppVersion();
        return AuthCheckResult(isAuthenticated: false);
      }

      final isTokenExpired = await authService.isTokenExpired();
      if (isTokenExpired) {
        await authService.logout();
        await _loadAppConfiguration();
        await _checkAppVersion();
        return AuthCheckResult(isAuthenticated: false);
      }

      final vaiTro = await authService.getUserRole();
      if (vaiTro != 'nguoi_mua' && vaiTro != 'nguoi_ban') {
        await authService.logout();
        return AuthCheckResult(isAuthenticated: false);
      }

      await _loadAppConfiguration();
      await _checkAppVersion();
      return AuthCheckResult(isAuthenticated: true, role: vaiTro);
    } catch (e) {
      return AuthCheckResult(isAuthenticated: false);
    }
  }

  /// Tải cấu hình ứng dụng
  Future<void> _loadAppConfiguration() async {
    // TODO: Implement configuration loading
    // - Load from local storage
    // - Fetch from remote config if needed
    // - Apply theme settings
    // - Set language preferences
  }

  /// Kiểm tra phiên bản ứng dụng
  Future<void> _checkAppVersion() async {
    // TODO: Implement version checking
    // - Compare local version with server version
    // - Show update dialog if needed
    // - Handle force update scenario
  }
}
