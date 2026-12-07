import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../dependency/injection.dart';
import 'api_service.dart';

/// Service for address suggestions using OpenStreetMap Nominatim
class GeocodingService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org/search';
  final ApiService _apiService;

  GeocodingService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  /// Search for address suggestions based on a query string
  Future<List<MapSuggestion>> searchAddress(String query) async {
    if (query.length < 3) return [];

    try {
      final response = await _apiService.dio.get(
        _baseUrl,
        queryParameters: {
          'q': query,
          'format': 'json',
          'limit': 5,
          'addressdetails': 1,
          'accept-language': 'vi',
        },
        options: Options(
          headers: {
            'User-Agent': 'DNGO-Mobile-App/1.0',
          },
        ),
      );

      final List<dynamic> data = response.data as List<dynamic>;
      return data
          .map((item) => MapSuggestion.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('❌ [GEOCODING] Error: $e');
      return [];
    }
  }
}

class MapSuggestion {
  final String displayName;
  final double lat;
  final double lon;

  MapSuggestion({
    required this.displayName,
    required this.lat,
    required this.lon,
  });

  factory MapSuggestion.fromJson(Map<String, dynamic> json) {
    return MapSuggestion(
      displayName: json['display_name'] ?? '',
      lat: double.tryParse(json['lat']?.toString() ?? '0') ?? 0,
      lon: double.tryParse(json['lon']?.toString() ?? '0') ?? 0,
    );
  }

  @override
  String toString() => 'MapSuggestion($displayName, $lat, $lon)';
}
