import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/app_config.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../error/exceptions.dart';
import '../models/gian_hang_model.dart';
import '../models/shop_detail_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

/// Service để fetch và cập nhật danh sách/trạng thái gian hàng (ưu tiên Cloud Firestore).
class GianHangService {
  final ApiService? _apiService;

  GianHangService({ApiService? apiService})
      : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null);

  bool get _useFirestore => FirebaseBootstrap.isInitialized;

  /// Lấy danh sách gian hàng
  Future<GianHangResponse> getGianHangList({
    int page = 1,
    int limit = 30,
    String sort = 'ten_gian_hang',
    String order = 'asc',
  }) async {
    if (_useFirestore) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('stalls')
            .limit(120)
            .get();
        if (snap.docs.isNotEmpty) {
          final items = snap.docs.map((doc) {
            final d = doc.data();
            return GianHangModel(
              maGianHang: (d['ma_gian_hang'] ?? doc.id).toString(),
              tenGianHang: (d['ten_gian_hang'] ?? 'Gian hàng DNGO').toString(),
              viTri: (d['vi_tri'] ?? '').toString(),
              hinhAnh: d['hinh_anh']?.toString(),
              danhGiaTb: (d['danh_gia'] ?? d['rating'] as num?)?.toDouble() ?? 5.0,
              maCho: (d['ma_cho'] ?? 'C01').toString(),
            );
          }).toList();

          items.sort((a, b) {
            final cmp = a.tenGianHang.compareTo(b.tenGianHang);
            return order.toLowerCase() == 'desc' ? -cmp : cmp;
          });

          final safePage = page < 1 ? 1 : page;
          final start = (safePage - 1) * limit;
          final end = (start + limit > items.length) ? items.length : start + limit;
          final sliced =
              start >= items.length ? <GianHangModel>[] : items.sublist(start, end);
          return GianHangResponse(
            data: sliced,
            meta: GianHangMeta(
              page: safePage,
              limit: limit,
              total: items.length,
              hasNext: end < items.length,
            ),
          );
        }
      } catch (e) {
        AppLogger.warning('🏪 [GIAN HANG] Firestore getGianHangList fallback: $e');
      }
    }

    try {
      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get(
        '/buyer/gian-hang',
        queryParameters: {
          'page': page,
          'limit': limit,
          'sort': sort,
          'order': order,
        },
      );

      return GianHangResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Phiên đăng nhập hết hạn');
      }
      if (e.response != null) {
        throw ServerException('Lỗi server: ${e.response?.statusCode}');
      }
      throw NetworkException('Lỗi kết nối: ${e.message}');
    }
  }

  /// Lấy chi tiết gian hàng theo mã
  /// API: GET /api/buyer/gian-hang/{ma_gian_hang}
  Future<ShopDetailResponse> getShopDetail(String maGianHang) async {
    if (_useFirestore) {
      try {
        final firestore = FirebaseFirestore.instance;
        final stallDoc = await firestore.collection('stalls').doc(maGianHang).get();
        if (stallDoc.exists && stallDoc.data() != null) {
          final sd = stallDoc.data()!;
          var ingSnap = await firestore
              .collection('ingredients')
              .where('ma_gian_hang', isEqualTo: maGianHang)
              .limit(80)
              .get();
          if (ingSnap.docs.isEmpty) {
            ingSnap = await firestore
                .collection('ingredients')
                .where('stall_id', isEqualTo: maGianHang)
                .limit(80)
                .get();
          }

          final products = ingSnap.docs.map((doc) {
            final d = doc.data();
            final giaGoc = (d['gia_goc'] as num?)?.toDouble() ?? 0;
            final giaCuoi = (d['gia_cuoi'] as num?)?.toDouble() ?? giaGoc;
            final discount = (d['phan_tram_giam_gia'] as num?)?.toDouble() ??
                (giaGoc > giaCuoi && giaGoc > 0
                    ? (((giaGoc - giaCuoi) * 100) / giaGoc).roundToDouble()
                    : 0);
            return ShopProductItem(
              maNguyenLieu: (d['ma_nguyen_lieu'] ?? doc.id).toString(),
              tenNguyenLieu: (d['ten_nguyen_lieu'] ?? '').toString(),
              donVi: (d['don_vi_ban'] ?? d['don_vi'] ?? 'Kg').toString(),
              maNhomNguyenLieu:
                  (d['ma_nhom_nguyen_lieu'] ?? d['categoryId'] ?? '').toString(),
              tenNhomNguyenLieu: (d['ten_nhom_nguyen_lieu'] ?? '').toString(),
              hinhAnh: d['hinh_anh']?.toString(),
              giaGoc: giaGoc,
              giaCuoi: giaCuoi,
              soLuongBan: (d['so_luong_ban'] as num?)?.toDouble() ?? 0,
              phanTramGiamGia: discount,
            );
          }).toList();

          final rawStatus = (sd['tinh_trang'] ?? 'dang_mo_cua').toString();
          final normalizedStatus =
              (rawStatus == 'mo_cua' || rawStatus == 'dang_mo_cua')
                  ? 'dang_mo_cua'
                  : 'tam_nghi';
          final choMap = sd['cho'] as Map<String, dynamic>?;

          return ShopDetailResponse(
            success: true,
            detail: ShopDetail(
              maGianHang: (sd['ma_gian_hang'] ?? stallDoc.id).toString(),
              tenGianHang: (sd['ten_gian_hang'] ?? 'Gian hàng DNGO').toString(),
              viTri: (sd['vi_tri'] ?? '').toString(),
              hinhAnh: sd['hinh_anh']?.toString(),
              danhGiaTb: (sd['danh_gia'] ?? sd['rating'] as num?)?.toDouble() ?? 5.0,
              soSanPham: products.isNotEmpty
                  ? products.length
                  : ((sd['so_san_pham'] as num?)?.toInt() ?? 0),
              soDanhGia: (sd['so_danh_gia'] as num?)?.toInt() ?? 0,
              tinhTrang: normalizedStatus,
              cho: choMap != null
                  ? ShopCho.fromJson(choMap)
                  : ShopCho(
                      maCho: (sd['ma_cho'] ?? 'C01').toString(),
                      tenCho: 'Chợ Bến Thành',
                      diaChi: (sd['dia_chi'] ?? '').toString(),
                    ),
            ),
            sanPham: ShopProductList(
              data: products,
              meta: ShopProductMeta(
                page: 1,
                limit: products.length < 12 ? 12 : products.length,
                total: products.length,
                hasNext: false,
              ),
            ),
          );
        }
      } catch (e) {
        AppLogger.warning('🏪 [GIAN HANG] Firestore getShopDetail fallback: $e');
      }
    }

    if (AppConfig.enableApiLogging) {
      AppLogger.info('🏪 [GIAN HANG] Fetching shop detail: $maGianHang');
    }

    try {
      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get('/buyer/gian-hang/$maGianHang');
      if (AppConfig.enableApiLogging) {
        AppLogger.info('✅ [GIAN HANG] Shop detail loaded successfully');
      }
      return ShopDetailResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [GIAN HANG] Error: ${e.message}');
      }
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Phiên đăng nhập hết hạn');
      }
      if (e.response?.statusCode == 404) {
        throw ServerException('Không tìm thấy gian hàng');
      }
      if (e.response != null) {
        throw ServerException('Lỗi server: ${e.response?.statusCode}');
      }
      throw NetworkException('Lỗi kết nối: ${e.message}');
    }
  }

  /// Cập nhật trạng thái gian hàng (mo_cua / dong_cua)
  /// Ưu tiên cập nhật trực tiếp lên Firestore `stalls/{stallId}.tinh_trang`.
  Future<bool> updateShopStatus(String status, {String? stallId}) async {
    final normalizedFirestoreStatus =
        (status == 'mo_cua' || status == 'dang_mo_cua')
            ? 'dang_mo_cua'
            : 'tam_nghi';

    if (_useFirestore && FirebaseAuth.instance.currentUser != null) {
      try {
        final firestore = FirebaseFirestore.instance;
        final uid = FirebaseAuth.instance.currentUser!.uid;
        String? targetStallId = stallId;
        if (targetStallId == null || targetStallId.isEmpty) {
          final userDoc = await firestore.collection('users').doc(uid).get();
          targetStallId = userDoc.data()?['stallId']?.toString();
        }
        if (targetStallId != null && targetStallId.isNotEmpty) {
          await firestore.collection('stalls').doc(targetStallId).update({
            'tinh_trang': normalizedFirestoreStatus,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          return true;
        }
        final ownedStalls = await firestore
            .collection('stalls')
            .where('ownerId', isEqualTo: uid)
            .limit(10)
            .get();
        if (ownedStalls.docs.isNotEmpty) {
          final batch = firestore.batch();
          for (final doc in ownedStalls.docs) {
            batch.update(doc.reference, {
              'tinh_trang': normalizedFirestoreStatus,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
          await batch.commit();
          return true;
        }
      } catch (e) {
        AppLogger.warning('🏪 [GIAN HANG] Firestore updateShopStatus fallback: $e');
      }
    }

    if (AppConfig.enableApiLogging) {
      AppLogger.info('🏪 [GIAN HANG] Updating stall status to: $status');
    }

    try {
      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      await dio.patch(
        '/seller/stall/status',
        data: {'status': status},
      );
      return true;
    } on DioException catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('❌ [GIAN HANG] Error updating status: ${e.message}');
      }
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException('Phiên đăng nhập hết hạn');
      }
      throw ServerException('Lỗi server: ${e.response?.statusCode ?? e.message}');
    }
  }
}
