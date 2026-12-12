import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/danh_muc_nguyen_lieu_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

/// Service để fetch danh mục nguyên liệu (ưu tiên Cloud Firestore, fallback REST).
class DanhMucNguyenLieuService {
  final ApiService? _apiService;
  final FirebaseFirestore? _injectedFirestore;

  DanhMucNguyenLieuService({
    ApiService? apiService,
    FirebaseFirestore? firestore,
  })  : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null),
        _injectedFirestore = firestore;

  bool get _useFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  static final List<DanhMucNguyenLieuModel> _fallbackCategories = [
    DanhMucNguyenLieuModel(
      maNhomNguyenLieu: 'CAT01',
      tenNhomNguyenLieu: 'Thịt & Trứng tươi',
      soNguyenLieu: 16,
    ),
    DanhMucNguyenLieuModel(
      maNhomNguyenLieu: 'CAT02',
      tenNhomNguyenLieu: 'Rau củ quả',
      soNguyenLieu: 18,
    ),
    DanhMucNguyenLieuModel(
      maNhomNguyenLieu: 'CAT03',
      tenNhomNguyenLieu: 'Hải sản tươi sống',
      soNguyenLieu: 11,
    ),
    DanhMucNguyenLieuModel(
      maNhomNguyenLieu: 'CAT04',
      tenNhomNguyenLieu: 'Trái cây tươi',
      soNguyenLieu: 7,
    ),
    DanhMucNguyenLieuModel(
      maNhomNguyenLieu: 'CAT05',
      tenNhomNguyenLieu: 'Gia vị & Đồ khô',
      soNguyenLieu: 13,
    ),
  ];

  /// Lấy danh sách danh mục nguyên liệu
  Future<DanhMucNguyenLieuResponse> getDanhMucNguyenLieuList({
    int page = 1,
    int limit = 12,
    String sort = 'ten_nhom_nguyen_lieu',
    String order = 'asc',
  }) async {
    if (_useFirestore) {
      try {
        final snap = await _firestore.collection('categories').limit(100).get();
        final list = snap.docs.map((doc) {
          final d = doc.data();
          return DanhMucNguyenLieuModel(
            maNhomNguyenLieu: (d['ma_nhom_nguyen_lieu'] ??
                    d['category_id'] ??
                    d['id'] ??
                    doc.id)
                .toString(),
            tenNhomNguyenLieu: (d['ten_nhom_nguyen_lieu'] ??
                    d['category_name'] ??
                    d['name'] ??
                    '')
                .toString(),
            soNguyenLieu: (d['so_nguyen_lieu'] as num?)?.toInt() ?? 0,
          );
        }).toList();

        final source = list.isNotEmpty
            ? list
            : List<DanhMucNguyenLieuModel>.from(_fallbackCategories);
        final asc = order.toLowerCase() != 'desc';
        source.sort((a, b) {
          final cmp = a.tenNhomNguyenLieu
              .toLowerCase()
              .compareTo(b.tenNhomNguyenLieu.toLowerCase());
          return asc ? cmp : -cmp;
        });

        final safePage = page < 1 ? 1 : page;
        final safeLimit = limit < 1 ? 12 : limit;
        final start = (safePage - 1) * safeLimit;
        final end =
            (start + safeLimit > source.length) ? source.length : start + safeLimit;
        final sliced = start >= source.length
            ? <DanhMucNguyenLieuModel>[]
            : source.sublist(start, end);

        return DanhMucNguyenLieuResponse(
          data: sliced,
          meta: DanhMucNguyenLieuMeta(
            page: safePage,
            limit: safeLimit,
            total: source.length,
            hasNext: end < source.length,
          ),
        );
      } catch (e) {
        AppLogger.warning(
            '⚠️ [DanhMucNguyenLieuService] Firestore fallback: $e');
        return DanhMucNguyenLieuResponse(
          data: List<DanhMucNguyenLieuModel>.from(_fallbackCategories),
          meta: DanhMucNguyenLieuMeta(
            page: 1,
            limit: limit,
            total: _fallbackCategories.length,
            hasNext: false,
          ),
        );
      }
    }

    try {
      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get(
        '/buyer/danh-muc-nguyen-lieu',
        queryParameters: {
          'page': page,
          'limit': limit,
          'sort': sort,
          'order': order,
        },
      );

      return DanhMucNguyenLieuResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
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
}
