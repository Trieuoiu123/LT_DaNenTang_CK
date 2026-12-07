import '../dependency/injection.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

/// Service để quản lý thông tin user profile
class UserProfileService {
  final ApiService _apiService;
  final AuthService _authService;

  UserProfileService({ApiService? apiService, AuthService? authService})
      : _apiService = apiService ?? getIt<ApiService>(),
        _authService = authService ?? getIt<AuthService>();

  /// Lấy thông tin user hiện tại
  Future<UserProfileResponse> getProfile() async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final response = await _apiService.dio.get('/auth/me');
      return UserProfileResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      AppLogger.error('❌ [PROFILE SERVICE] Error', e);
      rethrow;
    }
  }

  /// Cập nhật thông tin user
  Future<UserProfileResponse> updateProfile({
    required String tenNguoiDung,
    String? gioiTinh,
    String? sdt,
    String? diaChi,
    String? soTaiKhoan,
    String? nganHang,
    double? canNang,
    double? chieuCao,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final response = await _apiService.dio.put(
        '/auth/profile',
        data: {
          'user_name': tenNguoiDung,
          'gender': gioiTinh,
          'phone': sdt,
          'address': diaChi,
          'bank_account': soTaiKhoan,
          'bank_name': nganHang,
          'weight': canNang,
          'height': chieuCao,
        },
      );

      return UserProfileResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      AppLogger.error('❌ [PROFILE SERVICE] Error', e);
      rethrow;
    }
  }
}

/// Model cho response profile
class UserProfileResponse {
  final UserProfileData data;

  UserProfileResponse({required this.data});

  factory UserProfileResponse.fromJson(Map<String, dynamic> json) {
    return UserProfileResponse(
      data: UserProfileData.fromJson(json['data'] ?? {}),
    );
  }
}

/// Model cho data profile
class UserProfileData {
  final String maNguoiDung;
  final String tenDangNhap;
  final String tenNguoiDung;
  final String vaiTro;
  final String? gioiTinh;
  final String? sdt;
  final String? diaChi;
  final String? soTaiKhoan;
  final String? nganHang;
  final double? canNang;
  final double? chieuCao;

  UserProfileData({
    required this.maNguoiDung,
    required this.tenDangNhap,
    required this.tenNguoiDung,
    required this.vaiTro,
    this.gioiTinh,
    this.sdt,
    this.diaChi,
    this.soTaiKhoan,
    this.nganHang,
    this.canNang,
    this.chieuCao,
  });

  factory UserProfileData.fromJson(Map<String, dynamic> json) {
    return UserProfileData(
      maNguoiDung: (json['ma_nguoi_dung'] ?? json['user_id']) as String? ?? '',
      tenDangNhap: (json['ten_dang_nhap'] ?? json['login_name']) as String? ?? '',
      tenNguoiDung: (json['ten_nguoi_dung'] ?? json['user_name']) as String? ?? '',
      vaiTro: (json['vai_tro'] ?? json['role']) as String? ?? '',
      gioiTinh: json['gioi_tinh'] ?? json['gender'],
      sdt: json['sdt'] ?? json['phone'],
      diaChi: json['dia_chi'] ?? json['address'],
      soTaiKhoan: json['so_tai_khoan'] ?? json['bank_account'],
      nganHang: json['ngan_hang'] ?? json['bank_name'],
      canNang: _parseDouble(json['can_nang'] ?? json['weight']),
      chieuCao: _parseDouble(json['chieu_cao'] ?? json['height']),
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// Hiển thị giới tính
  String get gioiTinhDisplay {
    switch (gioiTinh) {
      case 'M':
        return 'Nam';
      case 'F':
        return 'Nữ';
      default:
        return 'Khác';
    }
  }
}
