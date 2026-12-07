import 'package:dio/dio.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/mon_an_detail_model.dart';
import '../models/mon_an_model.dart';
import '../models/mon_an_response.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

/// Service để gọi API món ăn
class MonAnService {
  static const String _endpointList = '/buyer/mon-an';
  final ApiService _apiService;

  MonAnService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  /// Lấy danh sách món ăn từ API (trả về response với metadata)
  Future<MonAnResponse> getMonAnListWithMeta({
    int page = 1,
    int limit = 12,
    String? maDanhMuc,
    String? search,
    String? sort,
    String? order,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page.toString(),
        'limit': limit.toString(),
        if (maDanhMuc != null && maDanhMuc.isNotEmpty) 'ma_danh_muc_mon_an': maDanhMuc,
        if (search != null && search.isNotEmpty) 'search': search,
        if (sort != null && sort.isNotEmpty) 'sort': sort,
        if (order != null && order.isNotEmpty) 'order': order,
      };

      final response = await _apiService.dio.get(
        _endpointList,
        queryParameters: queryParams,
      );

      final monAnResponse = MonAnResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      AppLogger.info(
        'API trả về ${monAnResponse.data.length} món ăn (trang ${monAnResponse.meta.page}/${(monAnResponse.meta.total / monAnResponse.meta.limit).ceil()})',
      );
      return monAnResponse;
    } on DioException catch (e) {
      throw _mapDioError(e);
    } catch (e) {
      if (e is UnauthorizedException ||
          e is NetworkException ||
          e is ServerException) {
        rethrow;
      }
      AppLogger.error('Lỗi không xác định: $e');
      throw ServerException('Có lỗi xảy ra, vui lòng thử lại');
    }
  }

  /// Lấy danh sách món ăn từ API (chỉ trả về danh sách, không có metadata)
  Future<List<MonAnModel>> getMonAnList({
    int page = 1,
    int limit = 12,
    String? maDanhMuc,
    String? search,
    String? sort,
    String? order,
  }) async {
    final result = await getMonAnListWithMeta(
      page: page,
      limit: limit,
      maDanhMuc: maDanhMuc,
      search: search,
      sort: sort,
      order: order,
    );
    return result.data;
  }

  /// Lấy chi tiết món ăn từ API (có ảnh)
  Future<MonAnDetailModel> getMonAnDetail(String maMonAn, {int? khauPhan}) async {
    try {
      final queryParams = <String, dynamic>{
        if (khauPhan != null) 'khau_phan': khauPhan.toString(),
      };

      final response = await _apiService.dio.get(
        '$_endpointList/$maMonAn',
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      return MonAnDetailModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw ServerException('Không tìm thấy món ăn');
      }
      throw _mapDioError(e);
    } catch (e) {
      if (e is UnauthorizedException ||
          e is NetworkException ||
          e is ServerException) {
        rethrow;
      }
      AppLogger.error('Lỗi không xác định: $e');
      throw ServerException('Có lỗi xảy ra, vui lòng thử lại');
    }
  }

  Exception _mapDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return NetworkException('Kết nối bị timeout, vui lòng thử lại');
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.unknown) {
      return NetworkException('Lỗi kết nối mạng, vui lòng kiểm tra kết nối');
    }
    if (e.response?.statusCode == 401) {
      return UnauthorizedException('Token không hợp lệ, vui lòng đăng nhập lại');
    }
    return ServerException('Lỗi server: ${e.response?.statusCode ?? e.message}');
  }
}
