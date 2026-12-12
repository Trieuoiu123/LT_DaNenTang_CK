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
  final bool isApproved;
  final String? stallId;
  final String? stallName;
  final String? marketId;

  const AuthUserEntity({
    required this.uid,
    required this.username,
    required this.fullName,
    required this.role,
    this.phone = '',
    this.address = '',
    this.gender = 'M',
    this.token,
    this.isApproved = true,
    this.stallId,
    this.stallName,
    this.marketId,
  });
}

class AuthSessionStatusEntity {
  final bool isAuthenticated;
  final String? role;
  final bool isApproved;

  const AuthSessionStatusEntity({
    required this.isAuthenticated,
    this.role,
    this.isApproved = true,
  });
}
