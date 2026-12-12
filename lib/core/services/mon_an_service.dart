import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/mon_an_detail_model.dart';
import '../models/mon_an_model.dart';
import '../models/mon_an_response.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

/// Service để lấy danh sách và chi tiết món ăn (ưu tiên Cloud Firestore, fallback REST).
class MonAnService {
  static const String _endpointList = '/buyer/mon-an';
  final ApiService? _apiService;
  final FirebaseFirestore? _injectedFirestore;

  List<Map<String, dynamic>>? _cachedDishDocs;
  DateTime? _cachedAt;

  MonAnService({
    ApiService? apiService,
    FirebaseFirestore? firestore,
  })  : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null),
        _injectedFirestore = firestore;

  bool get _useFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  Future<List<Map<String, dynamic>>> _loadFirestoreDishes() async {
    final now = DateTime.now();
    if (_cachedDishDocs != null &&
        _cachedAt != null &&
        now.difference(_cachedAt!).inSeconds < 60) {
      return _cachedDishDocs!;
    }
    final snap = await _firestore.collection('dishes').limit(150).get();
    final docs = snap.docs.map((doc) {
      final raw = Map<String, dynamic>.from(doc.data());
      raw['id'] = raw['id'] ?? doc.id;
      raw['ma_mon_an'] = raw['ma_mon_an'] ?? doc.id;
      return raw;
    }).toList();
    _cachedDishDocs = docs;
    _cachedAt = now;
    return docs;
  }

  /// Lấy danh sách món ăn (trả về response với metadata)
  Future<MonAnResponse> getMonAnListWithMeta({
    int page = 1,
    int limit = 12,
    String? maDanhMuc,
    String? search,
    String? sort,
    String? order,
  }) async {
    if (_useFirestore) {
      try {
        var docs = List<Map<String, dynamic>>.from(await _loadFirestoreDishes());

        if (maDanhMuc != null && maDanhMuc.isNotEmpty) {
          docs = docs.where((d) {
            final cats = d['danh_muc'];
            if (cats is List) {
              return cats.any((c) =>
                  c is Map &&
                  (c['ma_danh_muc_mon_an']?.toString() == maDanhMuc ||
                      c['ma_danh_muc']?.toString() == maDanhMuc));
            }
            return d['ma_danh_muc_mon_an']?.toString() == maDanhMuc ||
                d['categoryId']?.toString() == maDanhMuc;
          }).toList();
        }

        if (search != null && search.trim().isNotEmpty) {
          final q = search.trim().toLowerCase();
          docs = docs.where((d) {
            final name = (d['ten_mon_an'] ?? d['name'] ?? '')
                .toString()
                .toLowerCase();
            return name.contains(q);
          }).toList();
        }

        final asc = (order ?? 'asc').toLowerCase() != 'desc';
        docs.sort((a, b) {
          final an = (a['ten_mon_an'] ?? a['name'] ?? '').toString();
          final bn = (b['ten_mon_an'] ?? b['name'] ?? '').toString();
          final cmp = an.toLowerCase().compareTo(bn.toLowerCase());
          return asc ? cmp : -cmp;
        });

        final safePage = page < 1 ? 1 : page;
        final safeLimit = limit < 1 ? 12 : limit;
        final start = (safePage - 1) * safeLimit;
        final end =
            (start + safeLimit > docs.length) ? docs.length : start + safeLimit;
        final pageDocs =
            start >= docs.length ? <Map<String, dynamic>>[] : docs.sublist(start, end);

        final items = pageDocs.map(MonAnModel.fromJson).toList();
        return MonAnResponse(
          data: items,
          meta: MonAnMeta(
            page: safePage,
            limit: safeLimit,
            total: docs.length,
            hasNext: end < docs.length,
          ),
        );
      } catch (e) {
        AppLogger.warning('⚠️ [MonAnService] Firestore getMonAnList fallback: $e');
        if (_apiService == null && !isDependencyRegistered<ApiService>()) {
          throw ServerException('Không thể tải danh sách món ăn: $e');
        }
      }
    }

    try {
      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final queryParams = <String, dynamic>{
        'page': page.toString(),
        'limit': limit.toString(),
        if (maDanhMuc != null && maDanhMuc.isNotEmpty) 'ma_danh_muc_mon_an': maDanhMuc,
        if (search != null && search.isNotEmpty) 'search': search,
        if (sort != null && sort.isNotEmpty) 'sort': sort,
        if (order != null && order.isNotEmpty) 'order': order,
      };

      final response = await dio.get(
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

  /// Lấy danh sách món ăn (chỉ trả về danh sách, không có metadata)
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

  /// Lấy chi tiết món ăn (ưu tiên cache/Firestore, có hỗ trợ scale theo khẩu phần)
  Future<MonAnDetailModel> getMonAnDetail(String maMonAn, {int? khauPhan}) async {
    if (_useFirestore) {
      try {
        Map<String, dynamic>? raw;
        if (_cachedDishDocs != null) {
          for (final item in _cachedDishDocs!) {
            if (item['ma_mon_an']?.toString() == maMonAn ||
                item['id']?.toString() == maMonAn) {
              raw = Map<String, dynamic>.from(item);
              break;
            }
          }
        }
        if (raw == null) {
          final doc = await _firestore.collection('dishes').doc(maMonAn).get();
          if (doc.exists && doc.data() != null) {
            raw = Map<String, dynamic>.from(doc.data()!)
              ..putIfAbsent('id', () => doc.id)
              ..putIfAbsent('ma_mon_an', () => doc.id);
          }
        }
        if (raw != null) {
          final detail = _applyServingsScaling(raw, khauPhan);
          return MonAnDetailModel.fromJson({'success': true, 'detail': detail});
        }
      } catch (e) {
        AppLogger.warning('⚠️ [MonAnService] Firestore getMonAnDetail fallback: $e');
      }
    }

    try {
      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final queryParams = <String, dynamic>{
        if (khauPhan != null) 'khau_phan': khauPhan.toString(),
      };

      final response = await dio.get(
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

  Map<String, dynamic> _applyServingsScaling(
    Map<String, dynamic> source,
    int? khauPhan,
  ) {
    final baseServings =
        (source['khau_phan_tieu_chuan'] as num?)?.toInt() ?? 2;
    final targetServings =
        (khauPhan != null && khauPhan > 0) ? khauPhan : baseServings;
    final factor = baseServings > 0 ? targetServings / baseServings : 1.0;

    final copy = Map<String, dynamic>.from(source);
    final baseCalories = (source['calories'] as num?)?.toInt();
    copy['khau_phan_hien_tai'] = targetServings;
    if (baseCalories != null) {
      copy['calories_goc'] = baseCalories;
      copy['calories_moi_khau_phan'] =
          baseServings > 0 ? (baseCalories / baseServings).round() : baseCalories;
      copy['calories_tong_theo_khau_phan'] = (baseCalories * factor).round();
    }

    if ((factor - 1.0).abs() > 0.001 && source['nguyen_lieu'] is List) {
      copy['nguyen_lieu'] = (source['nguyen_lieu'] as List).map((item) {
        if (item is! Map) return item;
        final m = Map<String, dynamic>.from(item);
        final rawAmt =
            double.tryParse((m['dinh_luong'] ?? m['so_luong'] ?? '').toString());
        if (rawAmt != null && rawAmt > 0) {
          final scaled = rawAmt * factor;
          m['dinh_luong'] = scaled == scaled.roundToDouble()
              ? scaled.round().toString()
              : scaled.toStringAsFixed(1);
          m['so_luong'] = scaled;
        }
        return m;
      }).toList();
    }
    return copy;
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
