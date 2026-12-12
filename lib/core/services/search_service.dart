import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/search_response.dart';
import 'api_service.dart';

/// Service để tìm kiếm gian hàng, món ăn, nguyên liệu (ưu tiên Cloud Firestore).
class SearchService {
  final ApiService? _apiService;

  SearchService({ApiService? apiService})
      : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null);

  /// Bỏ dấu tiếng Việt để tìm kiếm gần đúng mượt mà.
  static String normalizeForSearch(String input) {
    const withDiacritics =
        'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
    const without =
        'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';
    var lower = input.toLowerCase().trim();
    for (int i = 0; i < withDiacritics.length; i++) {
      lower = lower.replaceAll(withDiacritics[i], without[i]);
    }
    return lower;
  }

  /// Tìm kiếm với query
  Future<SearchResponse> search(String query) async {
    final normalizedQuery = normalizeForSearch(query);
    if (normalizedQuery.isEmpty) {
      return SearchResponse(
        success: true,
        data: SearchData(stalls: [], dishes: [], ingredients: []),
      );
    }

    if (FirebaseBootstrap.isInitialized) {
      try {
        final firestore = FirebaseFirestore.instance;
        final results = await Future.wait([
          firestore.collection('stalls').limit(80).get(),
          firestore.collection('dishes').limit(100).get(),
          firestore.collection('ingredients').limit(150).get(),
        ]);

        final stalls = <SearchStall>[];
        for (final doc in results[0].docs) {
          final d = doc.data();
          final name = (d['ten_gian_hang'] ?? d['name'] ?? '').toString();
          final category = (d['category'] ?? '').toString();
          if (normalizeForSearch('$name $category').contains(normalizedQuery)) {
            stalls.add(SearchStall.fromJson({
              ...d,
              'id': (d['ma_gian_hang'] ?? doc.id).toString(),
              'name': name,
              'type': 'stall',
            }));
          }
        }

        final dishes = <SearchDish>[];
        for (final doc in results[1].docs) {
          final d = doc.data();
          final name = (d['ten_mon_an'] ?? d['name'] ?? '').toString();
          if (normalizeForSearch(name).contains(normalizedQuery)) {
            dishes.add(SearchDish.fromJson({
              ...d,
              'id': (d['ma_mon_an'] ?? doc.id).toString(),
              'name': name,
              'type': 'dish',
            }));
          }
        }

        final ingredients = <SearchIngredient>[];
        for (final doc in results[2].docs) {
          final d = doc.data();
          final name = (d['ten_nguyen_lieu'] ?? d['name'] ?? '').toString();
          final cat = (d['ten_nhom_nguyen_lieu'] ?? '').toString();
          if (normalizeForSearch('$name $cat').contains(normalizedQuery)) {
            ingredients.add(SearchIngredient.fromJson({
              ...d,
              'id': (d['ma_nguyen_lieu'] ?? doc.id).toString(),
              'name': name,
              'type': 'ingredient',
            }));
          }
        }

        return SearchResponse(
          success: true,
          data: SearchData(
            stalls: stalls,
            dishes: dishes,
            ingredients: ingredients,
          ),
        );
      } catch (_) {
        // Fallback sang REST nếu Firestore gặp sự cố
      }
    }

    try {
      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get(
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
