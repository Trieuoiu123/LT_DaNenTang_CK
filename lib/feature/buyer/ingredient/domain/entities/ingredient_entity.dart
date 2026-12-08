class CategoryEntity {
  final String id;
  final String name;
  final String? imageUrl;
  final int ingredientCount;

  const CategoryEntity({
    required this.id,
    required this.name,
    this.imageUrl,
    this.ingredientCount = 0,
  });
}

class StallSellerEntity {
  final String stallId;
  final String stallName;
  final String position;
  final double originalPrice;
  final double finalPrice;
  final String? imageUrl;
  final int stockQuantity;
  final String? unit;
  final String status;

  const StallSellerEntity({
    required this.stallId,
    required this.stallName,
    required this.position,
    required this.originalPrice,
    required this.finalPrice,
    this.imageUrl,
    this.stockQuantity = 0,
    this.unit,
    this.status = 'dang_mo_cua',
  });

  bool get isInStock => stockQuantity > 0;
  bool get isOpen => status == 'mo_cua' || status == 'dang_mo_cua';
}

class IngredientEntity {
  final String id;
  final String name;
  final String categoryId;
  final String categoryName;
  final String? unit;
  final String? imageUrl;
  final double? originalPrice;
  final double? finalPrice;
  final int stallCount;
  final List<StallSellerEntity> sellers;

  const IngredientEntity({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    this.unit,
    this.imageUrl,
    this.originalPrice,
    this.finalPrice,
    this.stallCount = 0,
    this.sellers = const [],
  });
}
