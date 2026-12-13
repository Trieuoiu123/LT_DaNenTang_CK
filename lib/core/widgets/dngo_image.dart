import 'dart:convert';
import 'package:flutter/material.dart';
import '../utils/catalog_image_resolver.dart';

/// Widget hiển thị ảnh thống nhất hỗ trợ cả asset local (`assets/...`) và URL mạng (`http(s)://`).
class DngoImage extends StatelessWidget {
  final String? imagePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String fallbackAsset;
  final Widget? fallbackWidget;
  final BorderRadius? borderRadius;

  const DngoImage({
    super.key,
    required this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackAsset = 'assets/img/order_dish_image.png',
    this.fallbackWidget,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = CatalogImageResolver.resolveImagePath(imagePath);
    Widget child;

    if (resolved.isEmpty) {
      child = _buildFallback();
    } else if (resolved.startsWith('data:image/')) {
      final commaIdx = resolved.indexOf(',');
      if (commaIdx > 0 && commaIdx + 1 < resolved.length) {
        try {
          final bytes = base64Decode(resolved.substring(commaIdx + 1));
          child = Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (context, error, stackTrace) => _buildFallback(),
          );
        } catch (_) {
          child = _buildFallback();
        }
      } else {
        child = _buildFallback();
      }
    } else if (resolved.startsWith('http://') ||
        resolved.startsWith('https://')) {
      child = Image.network(
        resolved,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildFallback(),
        loadingBuilder: (context, childWidget, loadingProgress) {
          if (loadingProgress == null) return childWidget;
          return Container(
            width: width,
            height: height,
            color: const Color(0xFFF3F4F6),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      );
    } else {
      child = Image.asset(
        resolved,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildFallback(),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  Widget _buildFallback() {
    if (fallbackWidget != null) return fallbackWidget!;
    return Image.asset(
      fallbackAsset,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => Container(
        width: width,
        height: height,
        color: const Color(0xFFE5E7EB),
        child: const Icon(Icons.restaurant, color: Color(0xFF9CA3AF)),
      ),
    );
  }
}
