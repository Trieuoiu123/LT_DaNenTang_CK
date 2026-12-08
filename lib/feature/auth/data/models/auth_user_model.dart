import '../../../../core/services/auth/auth_response.dart';
import '../../domain/entities/auth_user_entity.dart';

class AuthUserModel extends AuthUserEntity {
  const AuthUserModel({
    required super.uid,
    required super.username,
    required super.fullName,
    required super.role,
    super.phone,
    super.address,
    super.gender,
    super.token,
  });

  factory AuthUserModel.fromFirestore(
    String uid,
    Map<String, dynamic> data, {
    String? token,
  }) {
    return AuthUserModel(
      uid: uid,
      username: (data['username'] ?? data['ten_dang_nhap'] ?? '').toString(),
      fullName: (data['fullName'] ?? data['ten_nguoi_dung'] ?? '').toString(),
      role: _normalizeRole((data['role'] ?? data['vai_tro'] ?? 'nguoi_mua').toString()),
      phone: (data['phone'] ?? data['sdt'] ?? '').toString(),
      address: (data['address'] ?? data['dia_chi'] ?? '').toString(),
      gender: (data['gender'] ?? data['gioi_tinh'] ?? 'M').toString(),
      token: token,
    );
  }

  factory AuthUserModel.fromAuthResponse(AuthResponse response) {
    final user = response.data;
    return AuthUserModel(
      uid: user.maNguoiDung,
      username: user.tenDangNhap,
      fullName: user.tenNguoiDung ?? user.tenDangNhap,
      role: _normalizeRole(user.vaiTro),
      token: response.token,
    );
  }

  Map<String, dynamic> toUserJson() {
    return {
      'sub': uid,
      'ma_nguoi_dung': uid,
      'buyer_id': uid,
      'ten_dang_nhap': username,
      'ten_nguoi_dung': fullName,
      'vai_tro': role,
      'role': role,
      'sdt': phone,
      'dia_chi': address,
      'gioi_tinh': gender,
    };
  }

  static String _normalizeRole(String raw) {
    final normalized = raw.toLowerCase().trim();
    if (normalized == 'seller' || normalized == 'seller_role') return 'nguoi_ban';
    if (normalized == 'buyer' ||
        normalized == 'buyer_role' ||
        normalized == 'khach_hang') {
      return 'nguoi_mua';
    }
    if (normalized == 'admin' || normalized == 'manager') return 'quan_ly_cho';
    return normalized.isEmpty ? 'nguoi_mua' : normalized;
  }
}
