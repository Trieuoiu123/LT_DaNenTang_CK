import '../config/app_config.dart';

/// Chuẩn hóa đường dẫn ảnh cho món ăn và nguyên liệu:
/// - Giữ nguyên URL `http://` / `https://`
/// - Giữ nguyên đường dẫn asset local `assets/...` (không ghép `AppConfig.imageBaseUrl`)
/// - Fallback về ảnh asset phù hợp theo `categoryId` hoặc loại món ăn khi rỗng.
class CatalogImageResolver {
  CatalogImageResolver._();

  static const Map<String, String> _categoryAssets = {
    'CAT01': 'assets/img/ingredient_category_thit.png',
    'CAT02': 'assets/img/ingredient_category_rau_cu.png',
    'CAT03': 'assets/img/ingredient_category_thuy_san-42d575.png',
    'CAT04': 'assets/img/ingredient_category_trai_cay-2bc751.png',
    'CAT05': 'assets/img/ingredient_category_gia_vi-122bd9.png',
  };

  static String fallbackAssetForCategory(
    String? categoryId, {
    bool isDish = false,
  }) {
    if (isDish) return 'assets/img/order_dish_image.png';
    return _categoryAssets[categoryId] ?? 'assets/img/ingredient.png';
  }

  static String resolveImagePath(
    dynamic value, {
    String? categoryId,
    bool isDish = false,
  }) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty || raw == 'null') {
      return isDish || (categoryId != null && categoryId.isNotEmpty)
          ? fallbackAssetForCategory(categoryId, isDish: isDish)
          : '';
    }
    if (raw.startsWith('http://') ||
        raw.startsWith('https://') ||
        raw.startsWith('data:image/') ||
        raw.startsWith('assets/')) {
      return raw;
    }
    final cleanPath = raw.startsWith('/') ? raw : '/$raw';
    return '${AppConfig.imageBaseUrl}$cleanPath';
  }
}
