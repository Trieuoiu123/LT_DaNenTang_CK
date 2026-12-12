import 'dart:convert';
import 'package:flutter/material.dart';

/// Hiển thị ảnh đa nguồn đồng nhất: Network (`http/https`), Data URI Base64 (`data:image/...`),
/// hoặc Asset nội bộ (`assets/...`).
class SmartImage extends StatelessWidget {
  final String? source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;

  const SmartImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackIcon = Icons.image_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final raw = (source ?? '').trim();
    Widget child;

    if (raw.isEmpty) {
      child = _buildFallback();
    } else if (raw.startsWith('data:image/')) {
      final commaIdx = raw.indexOf(',');
      if (commaIdx > 0 && commaIdx + 1 < raw.length) {
        try {
          final bytes = base64Decode(raw.substring(commaIdx + 1));
          child = Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => _buildFallback(),
          );
        } catch (_) {
          child = _buildFallback();
        }
      } else {
        child = _buildFallback();
      }
    } else if (raw.startsWith('http://') || raw.startsWith('https://')) {
      child = Image.network(
        raw,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _buildFallback(),
      );
    } else {
      child = Image.asset(
        raw,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _buildFallback(),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  Widget _buildFallback() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFECFDF5),
      alignment: Alignment.center,
      child: Icon(
        fallbackIcon,
        color: const Color(0xFF059669),
        size: (width != null && width! < 48) ? 20 : 28,
      ),
    );
  }
}
