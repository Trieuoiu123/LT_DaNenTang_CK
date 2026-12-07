import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../dependency/injection.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

/// Service để gọi API đánh giá
class ReviewApiService {
  final ApiService _apiService;
  final AuthService _authService;

  ReviewApiService({ApiService? apiService, AuthService? authService})
      : _apiService = apiService ?? getIt<ApiService>(),
        _authService = authService ?? getIt<AuthService>();

  /// Lấy token
  Future<String?> getToken() => _authService.getToken();

  /// Lấy danh sách đánh giá theo gian hàng
  Future<StoreReviewsResponse> getStoreReviews(String maGianHang) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('⭐ [REVIEW API] Getting reviews for store: $maGianHang');
    }

    try {
      final response = await _apiService.dio.get(
        '/review/stores/$maGianHang/reviews',
      );
      return StoreReviewsResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [REVIEW API] Get store reviews error: $e');
      }
      rethrow;
    }
  }

  /// Gửi đánh giá cho sản phẩm
  Future<ReviewResponse> submitReview({
    required String maDonHang,
    required String maNguyenLieu,
    required String maGianHang,
    required int rating,
    required String binhLuan,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final response = await _apiService.dio.post(
        '/review/reviews',
        data: {
          'ma_don_hang': maDonHang,
          'ma_nguyen_lieu': maNguyenLieu,
          'ma_gian_hang': maGianHang,
          'rating': rating,
          'binh_luan': binhLuan,
        },
      );

      return ReviewResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode ?? 0;
      switch (statusCode) {
        case 403:
          throw ReviewException(
            statusCode: 403,
            message: 'Chỉ có thể đánh giá nguyên liệu trong đơn hàng đã giao của bạn',
          );
        case 400:
          throw ReviewException(
            statusCode: 400,
            message: 'Dữ liệu đánh giá không hợp lệ',
          );
        case 401:
          throw ReviewException(
            statusCode: 401,
            message: 'Vui lòng đăng nhập để đánh giá',
          );
        case 404:
          throw ReviewException(
            statusCode: 404,
            message: 'Không tìm thấy đơn hàng hoặc nguyên liệu',
          );
        case 409:
          throw ReviewException(
            statusCode: 409,
            message: 'Bạn đã đánh giá sản phẩm này rồi',
          );
        default:
          throw ReviewException(
            statusCode: statusCode,
            message: statusCode > 0
                ? 'Lỗi gửi đánh giá: $statusCode'
                : 'Lỗi kết nối: ${e.message}',
          );
      }
    } catch (e) {
      if (e is ReviewException) rethrow;
      throw ReviewException(
        statusCode: 0,
        message: 'Lỗi kết nối: $e',
      );
    }
  }
}

/// Exception cho Review API
class ReviewException implements Exception {
  final int statusCode;
  final String message;

  ReviewException({
    required this.statusCode,
    required this.message,
  });

  @override
  String toString() => message;
}

/// Model cho response khi gửi đánh giá
class ReviewResponse {
  final bool success;
  final ReviewData? review;
  final double? danhGiaTb;
  final String? message;

  ReviewResponse({
    required this.success,
    this.review,
    this.danhGiaTb,
    this.message,
  });

  factory ReviewResponse.fromJson(Map<String, dynamic> json) {
    return ReviewResponse(
      success: json['success'] ?? false,
      review: json['review'] != null ? ReviewData.fromJson(json['review']) : null,
      danhGiaTb: _parseToDouble(json['danh_gia_tb']),
      message: json['message'],
    );
  }

  static double? _parseToDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

/// Model cho dữ liệu đánh giá
class ReviewData {
  final String maDanhGia;
  final String maDonHang;
  final String maNguyenLieu;
  final int rating;
  final String binhLuan;
  final DateTime? ngayDanhGia;

  ReviewData({
    required this.maDanhGia,
    required this.maDonHang,
    required this.maNguyenLieu,
    required this.rating,
    required this.binhLuan,
    this.ngayDanhGia,
  });

  factory ReviewData.fromJson(Map<String, dynamic> json) {
    return ReviewData(
      maDanhGia: json['ma_danh_gia'] ?? '',
      maDonHang: json['ma_don_hang'] ?? '',
      maNguyenLieu: json['ma_nguyen_lieu'] ?? '',
      rating: json['rating'] ?? 0,
      binhLuan: json['binh_luan'] ?? '',
      ngayDanhGia: json['ngay_danh_gia'] != null
          ? DateTime.tryParse(json['ngay_danh_gia'])
          : null,
    );
  }
}

/// Model cho response khi lấy danh sách đánh giá của gian hàng
class StoreReviewsResponse {
  final bool success;
  final int total;
  final double avg;
  final List<StoreReviewItem> items;

  StoreReviewsResponse({
    required this.success,
    required this.total,
    required this.avg,
    required this.items,
  });

  factory StoreReviewsResponse.fromJson(Map<String, dynamic> json) {
    return StoreReviewsResponse(
      success: json['success'] ?? false,
      total: json['total'] ?? 0,
      avg: _parseToDouble(json['avg']) ?? 0.0,
      items: (json['items'] as List<dynamic>?)
              ?.map((item) => StoreReviewItem.fromJson(item))
              .toList() ??
          [],
    );
  }

  static double? _parseToDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

/// Model cho từng đánh giá của gian hàng
class StoreReviewItem {
  final String maDanhGia;
  final String? maDonHang;
  final String? maNguyenLieu;
  final int rating;
  final String binhLuan;
  final DateTime? ngayDanhGia;
  final ReviewerInfo? nguoiDanhGia;

  StoreReviewItem({
    required this.maDanhGia,
    this.maDonHang,
    this.maNguyenLieu,
    required this.rating,
    required this.binhLuan,
    this.ngayDanhGia,
    this.nguoiDanhGia,
  });

  factory StoreReviewItem.fromJson(Map<String, dynamic> json) {
    return StoreReviewItem(
      maDanhGia: json['ma_danh_gia'] ?? '',
      maDonHang: json['ma_don_hang'],
      maNguyenLieu: json['ma_nguyen_lieu'],
      rating: json['rating'] ?? 0,
      binhLuan: json['binh_luan'] ?? '',
      ngayDanhGia: json['ngay_danh_gia'] != null
          ? DateTime.tryParse(json['ngay_danh_gia'])
          : null,
      nguoiDanhGia: json['nguoi_danh_gia'] != null
          ? ReviewerInfo.fromJson(json['nguoi_danh_gia'])
          : null,
    );
  }
}

/// Model cho thông tin người đánh giá
class ReviewerInfo {
  final String maNguoiMua;
  final String tenHienThi;

  ReviewerInfo({
    required this.maNguoiMua,
    required this.tenHienThi,
  });

  factory ReviewerInfo.fromJson(Map<String, dynamic> json) {
    return ReviewerInfo(
      maNguoiMua: json['ma_nguoi_mua'] ?? '',
      tenHienThi: json['ten_hien_thi'] ?? 'Người dùng',
    );
  }
}
