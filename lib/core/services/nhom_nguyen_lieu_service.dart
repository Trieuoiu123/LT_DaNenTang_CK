import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../models/nhom_nguyen_lieu_model.dart';
import 'api_service.dart';
import 'cloud_image_upload_service.dart';

class NhomNguyenLieuService {
  final ApiService _apiService;

  NhomNguyenLieuService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  static Dio get _dio => getIt<ApiService>().dio;

  static bool get _useFirestore =>
      FirebaseBootstrap.isInitialized &&
      FirebaseAuth.instance.currentUser != null;

  /// Instance methods cho Dependency Injection & Unit Testing
  Future<NhomNguyenLieuResponse> fetchNhomNguyenLieu() => getNhomNguyenLieu();

  Future<NguyenLieuTheoNhomResponse> fetchNguyenLieuTheoNhom(
          String maNhomNguyenLieu) =>
      getNguyenLieuTheoNhom(maNhomNguyenLieu);

  Future<SellerProductsResponse> fetchSellerProducts({
    int page = 1,
    int limit = 12,
    String sort = 'ngay_cap_nhat',
    String order = 'desc',
  }) =>
      getSellerProducts(page: page, limit: limit, sort: sort, order: order);

  Future<DeleteProductResponse> removeProduct(String maNguyenLieu) =>
      deleteProduct(maNguyenLieu);

  Dio get client => _apiService.dio;

  /// Lấy danh sách nhóm nguyên liệu (ưu tiên Cloud Firestore khi đã đăng nhập Firebase)
  static Future<NhomNguyenLieuResponse> getNhomNguyenLieu() async {
    if (_useFirestore) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('categories')
            .limit(50)
            .get();
        if (snap.docs.isNotEmpty) {
          final items = snap.docs.map((doc) {
            final d = doc.data();
            return NhomNguyenLieu(
              maNhomNguyenLieu:
                  (d['ma_nhom_nguyen_lieu'] ?? d['category_id'] ?? doc.id)
                      .toString(),
              tenNhomNguyenLieu:
                  (d['ten_nhom_nguyen_lieu'] ?? d['category_name'] ?? '')
                      .toString(),
              loaiNhomNguyenLieu:
                  (d['loai_nhom_nguyen_lieu'] ?? '').toString().trim(),
              soNguyenLieu: (d['so_nguyen_lieu'] as num?)?.toInt() ?? 0,
            );
          }).toList();
          return NhomNguyenLieuResponse(success: true, data: items);
        }
      } catch (e) {
        debugPrint('NhomNguyenLieuService Firestore getNhomNguyenLieu error: $e');
      }
    }

    try {
      final response = await _dio.get('/seller/nhom-nguyen-lieu');
      return NhomNguyenLieuResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('NhomNguyenLieuService: Exception - $e');
      return NhomNguyenLieuResponse(success: false, data: []);
    }
  }

  /// Lấy danh sách nguyên liệu theo nhóm (ưu tiên Cloud Firestore)
  static Future<NguyenLieuTheoNhomResponse> getNguyenLieuTheoNhom(
      String maNhomNguyenLieu) async {
    if (_useFirestore) {
      try {
        final col = FirebaseFirestore.instance.collection('ingredients');
        var snap = await col
            .where('categoryId', isEqualTo: maNhomNguyenLieu)
            .limit(100)
            .get();
        if (snap.docs.isEmpty) {
          snap = await col
              .where('ma_nhom_nguyen_lieu', isEqualTo: maNhomNguyenLieu)
              .limit(100)
              .get();
        }
        if (snap.docs.isNotEmpty) {
          final seenNames = <String>{};
          final items = <NguyenLieuTheoNhom>[];
          for (final doc in snap.docs) {
            final d = doc.data();
            final name = (d['ten_nguyen_lieu'] ?? '').toString();
            if (name.isEmpty || seenNames.contains(name)) continue;
            seenNames.add(name);
            items.add(NguyenLieuTheoNhom(
              maNguyenLieu: (d['ma_nguyen_lieu'] ?? doc.id).toString(),
              tenNguyenLieu: name,
              donVi: (d['don_vi'] ?? d['don_vi_ban'])?.toString(),
              maNhomNguyenLieu:
                  (d['ma_nhom_nguyen_lieu'] ?? d['categoryId'] ?? maNhomNguyenLieu)
                      .toString(),
              tenNhomNguyenLieu: (d['ten_nhom_nguyen_lieu'] ?? '').toString(),
            ));
          }
          return NguyenLieuTheoNhomResponse(
            success: true,
            data: items,
            total: items.length,
            hasNext: false,
          );
        }
      } catch (e) {
        debugPrint('NhomNguyenLieuService Firestore getNguyenLieuTheoNhom error: $e');
      }
    }

    try {
      final response = await _dio.get(
        '/seller/nguyen-lieu',
        queryParameters: {'ma_nhom_nguyen_lieu': maNhomNguyenLieu},
      );
      return NguyenLieuTheoNhomResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('NhomNguyenLieuService: Exception - $e');
      return NguyenLieuTheoNhomResponse(success: false, data: []);
    }
  }

  /// Lấy danh sách sản phẩm của seller (ưu tiên Cloud Firestore, fallback REST)
  static Future<SellerProductsResponse> getSellerProducts({
    int page = 1,
    int limit = 12,
    String sort = 'ngay_cap_nhat',
    String order = 'desc',
  }) async {
    if (_useFirestore) {
      try {
        final uid = FirebaseAuth.instance.currentUser!.uid;
        final snap = await FirebaseFirestore.instance
            .collection('ingredients')
            .where('sellerId', isEqualTo: uid)
            .limit(200)
            .get();

        final allItems = snap.docs.map((doc) {
          final d = Map<String, dynamic>.from(doc.data());
          d['ma_nguyen_lieu'] = (d['ma_nguyen_lieu'] ?? doc.id).toString();
          d['don_vi_ban'] = (d['don_vi_ban'] ?? d['don_vi'] ?? 'Kg').toString();
          d['gia_cuoi'] = d['gia_cuoi'] ?? d['gia_goc'] ?? 0;
          return d;
        }).toList();

        allItems.sort((a, b) {
          int cmp;
          if (sort == 'gia_goc') {
            cmp = ((a['gia_goc'] as num?) ?? 0)
                .compareTo((b['gia_goc'] as num?) ?? 0);
          } else if (sort == 'so_luong_ban') {
            cmp = ((a['so_luong_ban'] as num?) ?? 0)
                .compareTo((b['so_luong_ban'] as num?) ?? 0);
          } else {
            cmp = (a['ngay_cap_nhat'] ?? '')
                .toString()
                .compareTo((b['ngay_cap_nhat'] ?? '').toString());
          }
          return order.toLowerCase() == 'asc' ? cmp : -cmp;
        });

        final safePage = page < 1 ? 1 : page;
        final start = (safePage - 1) * limit;
        final pageItems = start >= allItems.length
            ? <Map<String, dynamic>>[]
            : allItems.sublist(start, math.min(start + limit, allItems.length));

        return SellerProductsResponse(
          data: pageItems,
          meta: SellerProductsMeta(
            page: safePage,
            limit: limit,
            total: allItems.length,
            hasNext: start + limit < allItems.length,
          ),
        );
      } catch (e) {
        debugPrint('[SELLER_PRODUCTS] Firestore Exception - $e');
      }
    }

    try {
      final response = await _dio.get(
        '/seller/products',
        queryParameters: {
          'page': page,
          'limit': limit,
          'sort': sort,
          'order': order,
        },
      );
      return SellerProductsResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('[SELLER_PRODUCTS] Exception - $e');
      return SellerProductsResponse(
        data: [],
        meta: SellerProductsMeta(page: 1, limit: limit, total: 0, hasNext: false),
      );
    }
  }

  /// Thêm sản phẩm mới (ghi thẳng Cloud Firestore nếu đã đăng nhập Firebase)
  static Future<AddProductResponse> addProduct({
    required String maNguyenLieu,
    required int giaGoc,
    required int soLuongBan,
    required String donViBan,
    String? hinhAnh,
    int phanTramGiamGia = 0,
    DateTime? thoiGianBatDauGiam,
    DateTime? thoiGianKetThucGiam,
  }) async {
    if (_useFirestore) {
      try {
        final firestore = FirebaseFirestore.instance;
        final fbUser = FirebaseAuth.instance.currentUser!;
        final uid = fbUser.uid;
        final col = firestore.collection('ingredients');

        final userDoc = await firestore.collection('users').doc(uid).get();
        final userData = userDoc.data() ?? <String, dynamic>{};
        final stallId = (userData['stallId'] ?? 'GH01').toString();
        final marketId = (userData['marketId'] ?? 'C01').toString();
        String stallName =
            (userData['stallName'] ?? 'Gian hàng ${userData['fullName'] ?? 'DNGO'}')
                .toString();
        String stallPos = 'Khu đối tác';

        final stallDoc = await firestore.collection('stalls').doc(stallId).get();
        if (stallDoc.exists && stallDoc.data() != null) {
          final sd = stallDoc.data()!;
          stallName = (sd['ten_gian_hang'] ?? stallName).toString();
          stallPos = (sd['vi_tri'] ?? stallPos).toString();
        }

        final templateDoc = await col.doc(maNguyenLieu).get();
        final templateData = templateDoc.data() ?? <String, dynamic>{};

        String targetId = maNguyenLieu;
        if (templateDoc.exists && templateData['sellerId'] != uid) {
          final shortUid = uid.substring(0, math.min(6, uid.length));
          targetId = '${maNguyenLieu}_$shortUid';
        }

        final giaCuoi = ((giaGoc * (100 - phanTramGiamGia)) / 100).round();
        final nowIso = DateTime.now().toIso8601String();
        final resolvedImage = (hinhAnh != null && hinhAnh.isNotEmpty)
            ? hinhAnh
            : (templateData['hinh_anh']?.toString() ??
                'assets/img/catalog/grocery-ba-bo.jpg');
        final tenNguyenLieu =
            (templateData['ten_nguyen_lieu'] ?? maNguyenLieu).toString();
        final categoryId =
            (templateData['categoryId'] ?? templateData['ma_nhom_nguyen_lieu'] ?? 'CAT01')
                .toString();
        final tenNhom =
            (templateData['ten_nhom_nguyen_lieu'] ?? 'Thực phẩm tươi').toString();

        final docData = <String, dynamic>{
          'id': targetId,
          'ma_nguyen_lieu': targetId,
          'baseIngredientId': maNguyenLieu,
          'ten_nguyen_lieu': tenNguyenLieu,
          'don_vi': donViBan,
          'don_vi_ban': donViBan,
          'ma_gian_hang': stallId,
          'stall_id': stallId,
          'categoryId': categoryId,
          'category_id': categoryId,
          'ma_nhom_nguyen_lieu': categoryId,
          'ten_nhom_nguyen_lieu': tenNhom,
          'sellerId': uid,
          'so_gian_hang': 1,
          'gia_goc': giaGoc,
          'gia_cuoi': giaCuoi,
          'phan_tram_giam_gia': phanTramGiamGia,
          'so_luong_ban': soLuongBan,
          'ngay_cap_nhat': nowIso,
          'hinh_anh': resolvedImage,
          if (thoiGianBatDauGiam != null)
            'thoi_gian_bat_dau_giam': thoiGianBatDauGiam.toIso8601String(),
          if (thoiGianKetThucGiam != null)
            'thoi_gian_ket_thuc_giam': thoiGianKetThucGiam.toIso8601String(),
          'sellers': [
            {
              'ma_gian_hang': stallId,
              'ten_gian_hang': stallName,
              'vi_tri': stallPos,
              'ma_cho': marketId,
              'gia_goc': giaGoc,
              'gia_cuoi': giaCuoi,
              'so_luong_ban': soLuongBan,
              'don_vi_ban': donViBan,
              'tinh_trang': 'dang_mo_cua',
              'hinh_anh': resolvedImage,
            },
          ],
          'updatedAt': FieldValue.serverTimestamp(),
        };

        await col.doc(targetId).set(docData, SetOptions(merge: true));
        return AddProductResponse(
          success: true,
          message: 'Đã lưu sản phẩm lên Cloud Firestore',
          data: {'ma_nguyen_lieu': targetId},
        );
      } on FirebaseException catch (e) {
        return AddProductResponse(
          success: false,
          message: 'Không thể lưu sản phẩm lên Firestore (${e.code}): ${e.message ?? ''}',
        );
      } catch (e) {
        return AddProductResponse(success: false, message: 'Lỗi lưu Firestore: $e');
      }
    }

    try {
      final Map<String, dynamic> body = {
        'ma_nguyen_lieu': maNguyenLieu,
        'gia_goc': giaGoc,
        'so_luong_ban': soLuongBan,
        'don_vi_ban': donViBan,
        'phan_tram_giam_gia': phanTramGiamGia,
        if (hinhAnh != null && hinhAnh.isNotEmpty) 'hinh_anh': hinhAnh,
        if (thoiGianBatDauGiam != null)
          'thoi_gian_bat_dau_giam': thoiGianBatDauGiam.toIso8601String(),
        if (thoiGianKetThucGiam != null)
          'thoi_gian_ket_thuc_giam': thoiGianKetThucGiam.toIso8601String(),
      };

      final response = await _dio.post('/seller/products', data: body);
      return AddProductResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map ? (data['message'] ?? 'Không thể thêm sản phẩm') : 'Không thể thêm sản phẩm';
      return AddProductResponse(success: false, message: message.toString());
    } catch (e) {
      return AddProductResponse(success: false, message: 'Lỗi kết nối: $e');
    }
  }

  /// Cập nhật sản phẩm (ưu tiên Cloud Firestore)
  static Future<AddProductResponse> updateProduct({
    required String maNguyenLieu,
    required int giaGoc,
    required int soLuongBan,
    required String donViBan,
    String? hinhAnh,
    int phanTramGiamGia = 0,
    DateTime? thoiGianBatDauGiam,
    DateTime? thoiGianKetThucGiam,
  }) async {
    if (_useFirestore) {
      try {
        final docRef =
            FirebaseFirestore.instance.collection('ingredients').doc(maNguyenLieu);
        final giaCuoi = ((giaGoc * (100 - phanTramGiamGia)) / 100).round();
        final updates = <String, dynamic>{
          'gia_goc': giaGoc,
          'gia_cuoi': giaCuoi,
          'so_luong_ban': soLuongBan,
          'don_vi': donViBan,
          'don_vi_ban': donViBan,
          'phan_tram_giam_gia': phanTramGiamGia,
          'ngay_cap_nhat': DateTime.now().toIso8601String(),
          if (hinhAnh != null && hinhAnh.isNotEmpty) 'hinh_anh': hinhAnh,
          if (thoiGianBatDauGiam != null)
            'thoi_gian_bat_dau_giam': thoiGianBatDauGiam.toIso8601String(),
          if (thoiGianKetThucGiam != null)
            'thoi_gian_ket_thuc_giam': thoiGianKetThucGiam.toIso8601String(),
          'updatedAt': FieldValue.serverTimestamp(),
        };
        await docRef.update(updates);
        return AddProductResponse(
          success: true,
          message: 'Đã cập nhật sản phẩm trên Cloud Firestore',
          data: {'ma_nguyen_lieu': maNguyenLieu},
        );
      } on FirebaseException catch (e) {
        return AddProductResponse(
          success: false,
          message: 'Không thể cập nhật trên Firestore (${e.code}): ${e.message ?? ''}',
        );
      } catch (e) {
        return AddProductResponse(success: false, message: 'Lỗi cập nhật Firestore: $e');
      }
    }

    try {
      final Map<String, dynamic> body = {
        'gia_goc': giaGoc,
        'so_luong_ban': soLuongBan,
        'don_vi_ban': donViBan,
        'phan_tram_giam_gia': phanTramGiamGia,
        if (hinhAnh != null && hinhAnh.isNotEmpty) 'hinh_anh': hinhAnh,
        if (thoiGianBatDauGiam != null)
          'thoi_gian_bat_dau_giam': thoiGianBatDauGiam.toIso8601String(),
        if (thoiGianKetThucGiam != null)
          'thoi_gian_ket_thuc_giam': thoiGianKetThucGiam.toIso8601String(),
      };

      final response = await _dio.patch(
        '/seller/products/$maNguyenLieu',
        data: body,
      );
      return AddProductResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map ? (data['message'] ?? 'Không thể cập nhật sản phẩm') : 'Không thể cập nhật sản phẩm';
      return AddProductResponse(success: false, message: message.toString());
    } catch (e) {
      return AddProductResponse(success: false, message: 'Lỗi kết nối: $e');
    }
  }

  /// Xóa sản phẩm (ưu tiên Cloud Firestore)
  static Future<DeleteProductResponse> deleteProduct(String maNguyenLieu) async {
    if (_useFirestore) {
      try {
        await FirebaseFirestore.instance
            .collection('ingredients')
            .doc(maNguyenLieu)
            .delete();
        return DeleteProductResponse(
          success: true,
          message: 'Đã xóa sản phẩm khỏi Cloud Firestore',
        );
      } on FirebaseException catch (e) {
        return DeleteProductResponse(
          success: false,
          message: 'Không thể xóa trên Firestore (${e.code}): ${e.message ?? ''}',
        );
      } catch (e) {
        return DeleteProductResponse(success: false, message: 'Lỗi xóa Firestore: $e');
      }
    }

    try {
      final response = await _dio.delete('/seller/products/$maNguyenLieu');
      if (response.data is Map) {
        return DeleteProductResponse.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
      }
      return DeleteProductResponse(success: true, message: 'Xóa sản phẩm thành công');
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map ? (data['message'] ?? 'Không thể xóa sản phẩm') : 'Không thể xóa sản phẩm';
      return DeleteProductResponse(success: false, message: message.toString());
    } catch (e) {
      return DeleteProductResponse(success: false, message: 'Lỗi kết nối: $e');
    }
  }

  /// Upload nhiều ảnh (POST /api/upload/multiple) — hỗ trợ cả Mobile, Desktop và Web
  static Future<UploadResponse> uploadImages({
    required List<XFile> files,
    String folder = 'uploads',
  }) async {
    if (files.isEmpty) {
      return UploadResponse(success: false, message: 'Không có ảnh để upload', urls: []);
    }
    if (files.length > 10) {
      return UploadResponse(success: false, message: 'Tối đa 10 ảnh', urls: []);
    }

    if (_useFirestore) {
      try {
        final uploader = isDependencyRegistered<CloudImageUploadService>()
            ? getIt<CloudImageUploadService>()
            : CloudImageUploadService();
        final urls = await uploader.uploadImages(files, folder: folder);
        if (urls.isNotEmpty) {
          return UploadResponse(
            success: true,
            message: 'Upload ảnh thành công',
            urls: urls,
          );
        }
      } catch (e) {
        debugPrint('[UPLOAD] CloudImageUploadService fallback to REST: $e');
      }
    }

    try {
      final multipartFiles = <MultipartFile>[];
      for (final file in files) {
        final bytes = await file.readAsBytes();
        final fileName = file.name.isNotEmpty
            ? file.name
            : file.path.split('/').last.split('\\').last;
        multipartFiles.add(
          MultipartFile.fromBytes(bytes, filename: fileName),
        );
      }

      final formData = FormData.fromMap({
        'folder': folder,
        'files': multipartFiles,
      });

      final response = await _dio.post('/upload/multiple', data: formData);
      return UploadResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map ? (data['message'] ?? 'Không thể upload ảnh') : 'Không thể upload ảnh';
      return UploadResponse(success: false, message: message.toString(), urls: []);
    } catch (e) {
      return UploadResponse(success: false, message: 'Lỗi upload: $e', urls: []);
    }
  }
}

/// Response model cho API upload ảnh
class UploadResponse {
  final bool success;
  final String? message;
  final List<String> urls;

  UploadResponse({
    required this.success,
    this.message,
    required this.urls,
  });

  factory UploadResponse.fromJson(Map<String, dynamic> json) {
    // Parse URLs từ response
    // Response format: { "success": true, "data": { "url": "...", "originalName": "...", ... } }
    List<String> parsedUrls = [];
    
    if (json['data'] != null) {
      final data = json['data'];
      if (data is Map) {
        // Single file upload: data.url
        if (data['url'] != null) {
          parsedUrls.add(data['url'].toString());
        }
        // Multiple files: data.urls (array)
        else if (data['urls'] != null && data['urls'] is List) {
          parsedUrls = (data['urls'] as List).map((e) => e.toString()).toList();
        }
      } else if (data is List) {
        // Array of URLs or objects with url field
        for (final item in data) {
          if (item is String) {
            parsedUrls.add(item);
          } else if (item is Map && item['url'] != null) {
            parsedUrls.add(item['url'].toString());
          }
        }
      }
    }

    debugPrint('[UPLOAD] Parsed ${parsedUrls.length} URLs: $parsedUrls');

    return UploadResponse(
      success: json['success'] ?? false,
      message: json['message'],
      urls: parsedUrls,
    );
  }
}

/// Response model cho API thêm sản phẩm
class AddProductResponse {
  final bool success;
  final String? message;
  final Map<String, dynamic>? data;

  AddProductResponse({
    required this.success,
    this.message,
    this.data,
  });

  factory AddProductResponse.fromJson(Map<String, dynamic> json) {
    // Kiểm tra nếu response có field 'success'
    if (json.containsKey('success')) {
      return AddProductResponse(
        success: json['success'] ?? false,
        message: json['message'],
        data: json['data'],
      );
    }
    
    // Nếu response trả về data trực tiếp (có ma_nguyen_lieu = thành công)
    if (json.containsKey('ma_nguyen_lieu') || json.containsKey('ma_gian_hang')) {
      return AddProductResponse(
        success: true,
        message: 'Thêm sản phẩm thành công',
        data: json,
      );
    }
    
    // Fallback
    return AddProductResponse(
      success: false,
      message: json['message'] ?? 'Không thể thêm sản phẩm',
      data: null,
    );
  }
}

/// Response model cho API lấy danh sách sản phẩm seller
class SellerProductsResponse {
  final List<Map<String, dynamic>> data;
  final SellerProductsMeta meta;

  SellerProductsResponse({
    required this.data,
    required this.meta,
  });

  factory SellerProductsResponse.fromJson(Map<String, dynamic> json) {
    final dataList = (json['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final metaJson = json['meta'] as Map<String, dynamic>? ?? {};
    
    return SellerProductsResponse(
      data: dataList,
      meta: SellerProductsMeta.fromJson(metaJson),
    );
  }
}

/// Meta info cho pagination
class SellerProductsMeta {
  final int page;
  final int limit;
  final int total;
  final bool hasNext;

  SellerProductsMeta({
    required this.page,
    required this.limit,
    required this.total,
    required this.hasNext,
  });

  factory SellerProductsMeta.fromJson(Map<String, dynamic> json) {
    return SellerProductsMeta(
      page: json['page'] ?? 1,
      limit: json['limit'] ?? 12,
      total: json['total'] ?? 0,
      hasNext: json['hasNext'] ?? false,
    );
  }
}

/// Response model cho API xóa sản phẩm
class DeleteProductResponse {
  final bool success;
  final String? message;

  DeleteProductResponse({
    required this.success,
    this.message,
  });

  factory DeleteProductResponse.fromJson(Map<String, dynamic> json) {
    return DeleteProductResponse(
      success: json['success'] ?? true,
      message: json['message'],
    );
  }
}
