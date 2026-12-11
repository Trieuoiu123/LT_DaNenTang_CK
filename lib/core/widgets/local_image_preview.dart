import 'package:flutter/widgets.dart';
import 'local_image_preview_web.dart'
    if (dart.library.io) 'local_image_preview_io.dart' as impl;

/// Widget hiển thị ảnh được chọn cục bộ (File path trên Mobile/Desktop, blob URL trên Web).
class LocalImagePreview extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final ImageErrorWidgetBuilder? errorBuilder;

  const LocalImagePreview({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return impl.buildLocalImagePreview(
      path: path,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: errorBuilder,
    );
  }
}
