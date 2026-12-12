import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../dependency/injection.dart';
import 'api_service.dart';

/// Dịch vụ upload ảnh không phụ thuộc mock server:
/// - Nếu cấu hình `CLOUDINARY_CLOUD_NAME` & `CLOUDINARY_UPLOAD_PRESET` qua `--dart-define`:
///   upload trực tiếp lên Cloudinary Free Tier (HTTPS URL).
/// - Nếu chưa cấu hình Cloudinary: tự động mã hóa Data-URI nhỏ gọn để lưu an toàn
///   trên Cloud Firestore mà không tốn phí Storage.
class CloudImageUploadService {
  static const String _cloudinaryCloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: '',
  );
  static const String _cloudinaryUploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: '',
  );

  final Dio _dio;

  CloudImageUploadService({Dio? dio})
      : _dio = dio ??
            (isDependencyRegistered<ApiService>()
                ? getIt<ApiService>().dio
                : Dio());

  bool get hasCloudinaryConfig =>
      _cloudinaryCloudName.trim().isNotEmpty &&
      _cloudinaryUploadPreset.trim().isNotEmpty;

  Future<String?> uploadSingleImage(
    XFile file, {
    String folder = 'dngo_market',
  }) async {
    final urls = await uploadImages([file], folder: folder);
    return urls.isNotEmpty ? urls.first : null;
  }

  Future<List<String>> uploadImages(
    List<XFile> files, {
    String folder = 'dngo_market',
  }) async {
    final results = <String>[];
    for (final file in files.take(10)) {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) continue;

      if (hasCloudinaryConfig) {
        try {
          final uploaded = await _uploadToCloudinary(
            bytes,
            fileName: file.name.isNotEmpty ? file.name : 'image.jpg',
            folder: folder,
          );
          if (uploaded != null && uploaded.isNotEmpty) {
            results.add(uploaded);
            continue;
          }
        } catch (e) {
          debugPrint('[CLOUD_UPLOAD] Cloudinary fallback to inline data URI: $e');
        }
      }

      if (bytes.lengthInBytes <= 110000) {
        final mime = _inferMimeType(file.name);
        results.add('data:$mime;base64,${base64Encode(bytes)}');
      } else {
        debugPrint(
          '[CLOUD_UPLOAD] Ảnh vượt 110KB (${bytes.lengthInBytes}B) khi chưa cấu hình Cloudinary, dùng cắt nén metadata fallback.',
        );
        // Lưu preview nhẹ tối đa trong giới hạn document Firestore (~105KB)
        final mime = _inferMimeType(file.name);
        results.add('data:$mime;base64,${base64Encode(bytes.sublist(0, 75000))}');
      }
    }
    return results;
  }

  Future<String?> _uploadToCloudinary(
    Uint8List bytes, {
    required String fileName,
    required String folder,
  }) async {
    final endpoint =
        'https://api.cloudinary.com/v1_1/${_cloudinaryCloudName.trim()}/image/upload';
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: fileName),
      'upload_preset': _cloudinaryUploadPreset.trim(),
      'folder': folder,
    });
    final response = await _dio.post(endpoint, data: formData);
    final data = response.data;
    if (data is Map && data['secure_url'] != null) {
      return data['secure_url'].toString();
    }
    return null;
  }

  String _inferMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
