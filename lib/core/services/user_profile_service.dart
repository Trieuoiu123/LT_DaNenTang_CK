import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';
import 'local_storage_service.dart';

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
      if (FirebaseBootstrap.isInitialized) {
        final fbUser = FirebaseAuth.instance.currentUser;
        if (fbUser != null) {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(fbUser.uid)
              .get();
          final data = doc.data() ?? <String, dynamic>{};
          return UserProfileResponse(
            data: UserProfileData(
              maNguoiDung: fbUser.uid,
              tenDangNhap:
                  (data['username'] ?? fbUser.email ?? fbUser.uid).toString(),
              tenNguoiDung: (data['fullName'] ??
                      fbUser.displayName ??
                      fbUser.email ??
                      'Người dùng')
                  .toString(),
              vaiTro: (data['role'] ?? 'nguoi_mua').toString(),
              gioiTinh: data['gender']?.toString(),
              sdt: data['phone']?.toString(),
              diaChi: data['address']?.toString(),
              soTaiKhoan: data['bankAccount']?.toString(),
              nganHang: data['bankName']?.toString(),
              canNang: UserProfileData._parseDouble(data['weight']),
              chieuCao: UserProfileData._parseDouble(data['height']),
            ),
          );
        }
      }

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
      if (FirebaseBootstrap.isInitialized) {
        final fbUser = FirebaseAuth.instance.currentUser;
        if (fbUser != null) {
          final trimmedName = tenNguoiDung.trim();
          final updates = <String, dynamic>{
            if (trimmedName.isNotEmpty) 'fullName': trimmedName,
            if (gioiTinh != null) 'gender': gioiTinh.trim(),
            if (sdt != null) 'phone': sdt.trim(),
            if (diaChi != null) 'address': diaChi.trim(),
            if (soTaiKhoan != null) 'bankAccount': soTaiKhoan.trim(),
            if (nganHang != null) 'bankName': nganHang.trim(),
            if (canNang != null) 'weight': canNang,
            if (chieuCao != null) 'height': chieuCao,
            'updatedAt': FieldValue.serverTimestamp(),
          };
          final userRef =
              FirebaseFirestore.instance.collection('users').doc(fbUser.uid);
          await userRef.set(updates, SetOptions(merge: true));
          if (trimmedName.isNotEmpty) {
            await fbUser.updateDisplayName(trimmedName);
          }
          final snap = await userRef.get();
          final data = snap.data() ?? <String, dynamic>{};
          final profileData = UserProfileData(
            maNguoiDung: fbUser.uid,
            tenDangNhap:
                (data['username'] ?? fbUser.email ?? fbUser.uid).toString(),
            tenNguoiDung: (data['fullName'] ?? trimmedName).toString(),
            vaiTro: (data['role'] ?? 'nguoi_mua').toString(),
            gioiTinh: data['gender']?.toString(),
            sdt: data['phone']?.toString(),
            diaChi: data['address']?.toString(),
            soTaiKhoan: data['bankAccount']?.toString(),
            nganHang: data['bankName']?.toString(),
            canNang: UserProfileData._parseDouble(data['weight']),
            chieuCao: UserProfileData._parseDouble(data['height']),
          );
          if (isDependencyRegistered<LocalStorageService>()) {
            await getIt<LocalStorageService>().saveUserData({
              'sub': profileData.maNguoiDung,
              'ma_nguoi_dung': profileData.maNguoiDung,
              'buyer_id': profileData.maNguoiDung,
              'ten_dang_nhap': profileData.tenDangNhap,
              'ten_nguoi_dung': profileData.tenNguoiDung,
              'vai_tro': profileData.vaiTro,
              'role': profileData.vaiTro,
              if (profileData.gioiTinh != null)
                'gioi_tinh': profileData.gioiTinh,
              if (profileData.sdt != null) 'sdt': profileData.sdt,
              if (profileData.diaChi != null) 'dia_chi': profileData.diaChi,
            });
          }
          return UserProfileResponse(data: profileData);
        }
      }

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
