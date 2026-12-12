import '../../../../core/config/firebase_bootstrap.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/services/auth/auth_service.dart';
import '../../domain/entities/auth_user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/firebase_auth_datasource.dart';
import '../models/auth_user_model.dart';

/// Triển khai `AuthRepository`: ưu tiên Firebase Auth khi đã cấu hình,
/// tự động fallback sang REST `AuthService` khi chưa gắn Firebase config.
class AuthRepositoryImpl implements AuthRepository {
  final AuthService _restAuthService;
  final FirebaseAuthDataSource? _firebaseAuthDataSource;
  final bool Function()? _isFirebaseReady;

  AuthRepositoryImpl({
    required AuthService restAuthService,
    FirebaseAuthDataSource? firebaseAuthDataSource,
    bool Function()? isFirebaseReady,
  })  : _restAuthService = restAuthService,
        _firebaseAuthDataSource = firebaseAuthDataSource,
        _isFirebaseReady = isFirebaseReady;

  bool get _useFirebase =>
      (_isFirebaseReady?.call() ?? FirebaseBootstrap.isInitialized) &&
      _firebaseAuthDataSource != null;

  @override
  Future<AuthUserEntity> login({
    required String username,
    required String password,
  }) async {
    if (_useFirebase) {
      return _firebaseAuthDataSource!.login(
        username: username,
        password: password,
      );
    }
    final response = await _restAuthService.login(
      username: username,
      password: password,
    );
    return AuthUserModel.fromAuthResponse(response);
  }

  @override
  Future<AuthUserEntity> register({
    required String username,
    required String password,
    required String fullName,
    String role = 'nguoi_mua',
    String gender = 'M',
    String phone = '0123456789',
    String address = 'Chưa cập nhật',
    String? stallName,
    String? marketId,
  }) async {
    if (_useFirebase) {
      return _firebaseAuthDataSource!.register(
        username: username,
        password: password,
        fullName: fullName,
        role: role,
        gender: gender,
        phone: phone,
        address: address,
        stallName: stallName,
        marketId: marketId,
      );
    }
    final response = await _restAuthService.register(
      username: username,
      password: password,
      fullName: fullName,
      role: role,
      gioiTinh: gender,
      sdt: phone,
      diaChi: address,
    );
    return AuthUserModel.fromAuthResponse(response);
  }

  @override
  Future<void> logout() async {
    if (_useFirebase) {
      await _firebaseAuthDataSource!.logout();
    }
    await _restAuthService.logout();
  }

  @override
  Future<AuthUserEntity?> getCurrentUser() async {
    if (_useFirebase) {
      final fbUser = await _firebaseAuthDataSource!.getCurrentUser();
      if (fbUser != null) return fbUser;
    }

    final userData = await _restAuthService.getUserData();
    if (userData == null) return null;
    final token = await _restAuthService.getToken();
    return AuthUserModel(
      uid: userData.maNguoiDung,
      username: userData.tenDangNhap,
      fullName: userData.tenNguoiDung ?? userData.tenDangNhap,
      role: await getUserRole() ?? userData.vaiTro,
      token: token,
    );
  }

  @override
  Future<String?> getUserRole() {
    return _restAuthService.getUserRole();
  }

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (_useFirebase) {
      await _firebaseAuthDataSource!.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (_useFirebase) {
      await _firebaseAuthDataSource!.sendPasswordResetEmail(email);
      return;
    }
    throw ServerException(
      message: 'Đặt lại mật khẩu yêu cầu kết nối Firebase.',
    );
  }

  @override
  Future<AuthSessionStatusEntity> checkSession() async {
    if (_useFirebase) {
      final fbUser = await _firebaseAuthDataSource!.getCurrentUser();
      if (fbUser != null) {
        const supportedRoles = {
          'nguoi_mua',
          'nguoi_ban',
          'quan_ly_cho',
          'shipper',
        };
        if (supportedRoles.contains(fbUser.role)) {
          return AuthSessionStatusEntity(
            isAuthenticated: true,
            role: fbUser.role,
            isApproved: fbUser.isApproved,
          );
        }
        await logout();
        return const AuthSessionStatusEntity(isAuthenticated: false);
      }
      if (await _restAuthService.isLoggedIn()) {
        await _restAuthService.logout();
      }
      return const AuthSessionStatusEntity(isAuthenticated: false);
    }

    final loggedIn = await _restAuthService.isLoggedIn();
    if (!loggedIn) {
      return const AuthSessionStatusEntity(isAuthenticated: false);
    }

    final expired = await _restAuthService.isTokenExpired();
    if (expired) {
      await logout();
      return const AuthSessionStatusEntity(isAuthenticated: false);
    }

    final role = await getUserRole();
    const supportedRoles = {'nguoi_mua', 'nguoi_ban', 'quan_ly_cho', 'shipper'};
    if (role == null || !supportedRoles.contains(role)) {
      await logout();
      return const AuthSessionStatusEntity(isAuthenticated: false);
    }

    return AuthSessionStatusEntity(isAuthenticated: true, role: role);
  }
}
