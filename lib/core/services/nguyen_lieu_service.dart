import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/nguyen_lieu_detail_model.dart';
import '../models/nguyen_lieu_model.dart';
import 'api_service.dart';

/// Service để fetch danh sách và chi tiết nguyên liệu (ưu tiên Cloud Firestore, fallback REST).
class NguyenLieuService {
  final ApiService? _apiService;
  final FirebaseFirestore? _injectedFirestore;

  NguyenLieuService({
    ApiService? apiService,
    FirebaseFirestore? firestore,
  })  : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null),
        _injectedFirestore = firestore;

  bool get _useFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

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
    if (_useFirestore) {
      try {
        final snap =
            await _firestore.collection('ingredients').limit(200).get();
        var docs = snap.docs.map((doc) {
          final raw = Map<String, dynamic>.from(doc.data());
          raw['id'] = raw['id'] ?? doc.id;
          raw['ma_nguyen_lieu'] = raw['ma_nguyen_lieu'] ?? doc.id;
          return raw;
        }).toList();

        if (maCho != null && maCho.isNotEmpty) {
          docs = docs.where((d) {
            final topCho = d['ma_cho']?.toString();
            if (topCho != null && topCho.isNotEmpty) {
              return topCho == maCho;
            }
            final sellers = d['sellers'];
            if (sellers is List && sellers.isNotEmpty) {
              return sellers.any((s) =>
                  s is Map && (s['ma_cho']?.toString() ?? 'C01') == maCho);
            }
            return true;
          }).toList();
        }

        if (maNhomNguyenLieu != null && maNhomNguyenLieu.isNotEmpty) {
          docs = docs.where((d) {
            final cat = (d['ma_nhom_nguyen_lieu'] ??
                    d['categoryId'] ??
                    d['category_id'] ??
                    '')
                .toString();
            return cat == maNhomNguyenLieu;
          }).toList();
        }

        if (search != null && search.trim().isNotEmpty) {
          final q = search.trim().toLowerCase();
          docs = docs.where((d) {
            final name = (d['ten_nguyen_lieu'] ?? d['name'] ?? '')
                .toString()
                .toLowerCase();
            return name.contains(q);
          }).toList();
        }

        final asc = order.toLowerCase() != 'desc';
        docs.sort((a, b) {
          final an = (a['ten_nguyen_lieu'] ?? a['name'] ?? '').toString();
          final bn = (b['ten_nguyen_lieu'] ?? b['name'] ?? '').toString();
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

        final items = pageDocs.map(NguyenLieuModel.fromJson).toList();
        debugPrint(
            '✅ [NguyenLieuService] Firestore fetched ${items.length}/${docs.length} nguyen lieu');
        return NguyenLieuResponse(
          data: items,
          meta: NguyenLieuMeta(
            page: safePage,
            limit: safeLimit,
            total: docs.length,
            hasNext: end < docs.length,
          ),
        );
      } catch (e) {
        debugPrint('⚠️ [NguyenLieuService] Firestore fallback: $e');
        if (_apiService == null && !isDependencyRegistered<ApiService>()) {
          throw ServerException('Không thể tải nguyên liệu: $e');
        }
      }
    }

    try {
      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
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

      final response = await dio.get(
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
    if (_useFirestore) {
      try {
        final doc = await _firestore
            .collection('ingredients')
            .doc(maNguyenLieu)
            .get();
        if (doc.exists && doc.data() != null) {
          final d = Map<String, dynamic>.from(doc.data()!)
            ..putIfAbsent('id', () => doc.id)
            ..putIfAbsent('ma_nguyen_lieu', () => doc.id);

          final stallId =
              (d['ma_gian_hang'] ?? d['stall_id'] ?? d['stallId'] ?? 'GH01')
                  .toString();
          Map<String, dynamic>? stallData;
          try {
            final stallDoc =
                await _firestore.collection('stalls').doc(stallId).get();
            if (stallDoc.exists && stallDoc.data() != null) {
              stallData = stallDoc.data();
            }
          } catch (_) {}

          final sellerList = <SellerModel>[];
          if (d['sellers'] is List && (d['sellers'] as List).isNotEmpty) {
            for (final rawSeller in d['sellers'] as List) {
              if (rawSeller is Map) {
                final m = Map<String, dynamic>.from(rawSeller);
                if (stallData != null &&
                    (m['ma_gian_hang']?.toString() ?? stallId) == stallId) {
                  m['tinh_trang'] =
                      stallData['tinh_trang'] ?? m['tinh_trang'] ?? 'dang_mo_cua';
                }
                sellerList.add(SellerModel.fromJson(m));
              }
            }
          } else {
            sellerList.add(
              SellerModel(
                maGianHang: stallId,
                tenGianHang:
                    (stallData?['ten_gian_hang'] ?? d['ten_gian_hang'] ?? 'Gian hàng DNGO')
                        .toString(),
                viTri: (stallData?['vi_tri'] ?? d['vi_tri'] ?? 'Khu A').toString(),
                maCho: (stallData?['ma_cho'] ?? d['ma_cho'] ?? 'C01').toString(),
                giaGoc: (d['gia_goc'] as num?)?.toDouble(),
                giaCuoi: d['gia_cuoi']?.toString(),
                hinhAnh: (stallData?['hinh_anh'] ?? d['hinh_anh'])?.toString(),
                ngayCapNhat: d['ngay_cap_nhat']?.toString(),
                soLuongBan: (d['so_luong_ban'] as num?)?.toInt() ?? 20,
                donViBan: d['don_vi']?.toString(),
                tinhTrang:
                    (stallData?['tinh_trang'] ?? 'dang_mo_cua').toString(),
              ),
            );
          }

          return NguyenLieuDetailResponse(
            success: true,
            data: NguyenLieuDetailModel.fromJson(d),
            sellers: SellersData(
              data: sellerList,
              meta: SellersMeta(
                page: 1,
                limit: sellerList.length.clamp(1, 50),
                total: sellerList.length,
                hasNext: false,
              ),
            ),
          );
        }
      } catch (e) {
        debugPrint('⚠️ [NguyenLieuService] Firestore detail fallback: $e');
      }
    }

    try {
      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get('/buyer/nguyen-lieu/$maNguyenLieu');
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
