import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../dependency/injection.dart';
import '../models/nhom_nguyen_lieu_model.dart';
import 'api_service.dart';

class NhomNguyenLieuService {
  final ApiService _apiService;

  NhomNguyenLieuService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  static Dio get _dio => getIt<ApiService>().dio;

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

  /// Lấy danh sách nhóm nguyên liệu
  static Future<NhomNguyenLieuResponse> getNhomNguyenLieu() async {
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

  /// Lấy danh sách nguyên liệu theo nhóm
  static Future<NguyenLieuTheoNhomResponse> getNguyenLieuTheoNhom(
      String maNhomNguyenLieu) async {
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

  /// Lấy danh sách sản phẩm của seller (GET /api/seller/products)
  static Future<SellerProductsResponse> getSellerProducts({
    int page = 1,
    int limit = 12,
    String sort = 'ngay_cap_nhat',
    String order = 'desc',
  }) async {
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

  /// Thêm sản phẩm mới (POST /api/seller/products)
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

  /// Cập nhật sản phẩm (PATCH /api/seller/products/:ma_nguyen_lieu)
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

  /// Xóa sản phẩm (DELETE /api/seller/products/:ma_nguyen_lieu)
  static Future<DeleteProductResponse> deleteProduct(String maNguyenLieu) async {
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
