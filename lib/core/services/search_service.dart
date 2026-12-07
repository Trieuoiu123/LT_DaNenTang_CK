import 'package:dio/dio.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/search_response.dart';
import 'api_service.dart';

/// Service để tìm kiếm gian hàng, món ăn, nguyên liệu
class SearchService {
  final ApiService _apiService;

  SearchService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  /// Tìm kiếm với query
  Future<SearchResponse> search(String query) async {
    try {
      final response = await _apiService.dio.get(
        '/search/',
        queryParameters: {'q': query},
      );

      return SearchResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Token hết hạn hoặc không hợp lệ');
      }
      if (e.response?.statusCode == 404) {
        throw ServerException('Không tìm thấy kết quả');
      }
      if (e.response != null) {
        throw ServerException('Lỗi server: ${e.response?.statusCode}');
      }
      throw NetworkException('Lỗi kết nối: ${e.message}');
    }
  }
}
