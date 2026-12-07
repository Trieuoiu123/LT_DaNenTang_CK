import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/nguyen_lieu_detail_model.dart';
import '../models/nguyen_lieu_model.dart';
import 'api_service.dart';

/// Service để fetch danh sách nguyên liệu
class NguyenLieuService {
  final ApiService _apiService;

  NguyenLieuService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  /// Lấy danh sách nguyên liệu
  Future<NguyenLieuResponse> getNguyenLieuList({
    int page = 1,
    int limit = 12,
    String sort = 'ten_nguyen_lieu',
    String order = 'asc',
    String? maCho,
    String? maNhomNguyenLieu,
    String? search,
    bool hinhAnh = true,
  }) async {
    try {
      final queryParams = {
        'page': page.toString(),
        'limit': limit.toString(),
        'sort': sort,
        'order': order,
        'hinh_anh': hinhAnh.toString(),
        if (maCho != null && maCho.isNotEmpty) 'ma_cho': maCho,
        if (maNhomNguyenLieu != null && maNhomNguyenLieu.isNotEmpty)
          'ma_nhom_nguyen_lieu': maNhomNguyenLieu,
        if (search != null && search.isNotEmpty) 'search': search,
      };

      final response = await _apiService.dio.get(
        '/buyer/nguyen-lieu',
        queryParameters: queryParams,
      );

      final result = NguyenLieuResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      debugPrint('✅ [NguyenLieuService] Fetched ${result.data.length} nguyen lieu');
      return result;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Token hết hạn hoặc không hợp lệ');
      }
      if (e.response != null) {
        throw ServerException('Lỗi server: ${e.response?.statusCode}');
      }
      throw NetworkException('Lỗi kết nối: ${e.message}');
    }
  }

  /// Lấy chi tiết nguyên liệu theo mã
  Future<NguyenLieuDetailResponse> getNguyenLieuDetail(String maNguyenLieu) async {
    try {
      final response = await _apiService.dio.get('/buyer/nguyen-lieu/$maNguyenLieu');
      return NguyenLieuDetailResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Token hết hạn hoặc không hợp lệ');
      }
      if (e.response?.statusCode == 404) {
        throw ServerException('Không tìm thấy nguyên liệu');
      }
      if (e.response != null) {
        throw ServerException('Lỗi server: ${e.response?.statusCode}');
      }
      throw NetworkException('Lỗi kết nối: ${e.message}');
    }
  }
}
