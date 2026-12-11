import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:image_picker/image_picker.dart';

/// Trên Desktop (Windows/macOS/Linux), `image_picker` chưa hỗ trợ camera trực tiếp
/// nên tự động chuyển sang chọn ảnh từ thư viện để tránh `UnimplementedError`.
ImageSource resolveSupportedImageSource(ImageSource requested) {
  if (requested == ImageSource.camera &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux)) {
    return ImageSource.gallery;
  }
  return requested;
}
