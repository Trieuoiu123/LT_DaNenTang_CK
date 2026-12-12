import '../entities/auth_user_entity.dart';

/// Repository trừu tượng cho xác thực (tầng Domain).
abstract interface class AuthRepository {
  Future<AuthUserEntity> login({
    required String username,
    required String password,
  });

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
  });

  Future<void> logout();

  Future<AuthUserEntity?> getCurrentUser();

  Future<AuthSessionStatusEntity> checkSession();

  Future<String?> getUserRole();

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  });

  Future<void> sendPasswordResetEmail(String email);
}
