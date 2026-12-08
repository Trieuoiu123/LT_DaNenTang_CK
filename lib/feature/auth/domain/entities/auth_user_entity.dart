/// Thực thể người dùng đã xác thực trong tầng Domain (thuần Dart).
class AuthUserEntity {
  final String uid;
  final String username;
  final String fullName;
  final String role;
  final String phone;
  final String address;
  final String gender;
  final String? token;

  const AuthUserEntity({
    required this.uid,
    required this.username,
    required this.fullName,
    required this.role,
    this.phone = '',
    this.address = '',
    this.gender = 'M',
    this.token,
  });
}

class AuthSessionStatusEntity {
  final bool isAuthenticated;
  final String? role;

  const AuthSessionStatusEntity({
    required this.isAuthenticated,
    this.role,
  });
}
