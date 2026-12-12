import 'package:equatable/equatable.dart';

/// Món nguyên liệu giảm giá cuối chợ (Flash Sale).
class FlashSaleItem extends Equatable {
  final String? dealId;
  final String ingredientId;
  final String stallId;
  final String name;
  final String stallName;
  final String imageUrl;
  final double originalPrice;
  final double salePrice;
  final int discountPercent;
  final String unit;
  final int remainingStock;
  final DateTime? endsAt;

  const FlashSaleItem({
    this.dealId,
    required this.ingredientId,
    required this.stallId,
    required this.name,
    required this.stallName,
    required this.imageUrl,
    required this.originalPrice,
    required this.salePrice,
    required this.discountPercent,
    required this.unit,
    required this.remainingStock,
    this.endsAt,
  });

  @override
  List<Object?> get props => [
        dealId,
        ingredientId,
        stallId,
        name,
        stallName,
        imageUrl,
        originalPrice,
        salePrice,
        discountPercent,
        unit,
        remainingStock,
        endsAt,
      ];
}

/// Thành phần nguyên liệu nằm trong một mâm cơm gợi ý.
class MealComboIngredient extends Equatable {
  final String ingredientId;
  final String stallId;
  final String stallName;
  final String name;
  final String imageUrl;
  final double price;
  final int quantity;
  final String unit;

  const MealComboIngredient({
    required this.ingredientId,
    required this.stallId,
    required this.stallName,
    required this.name,
    required this.imageUrl,
    required this.price,
    this.quantity = 1,
    this.unit = 'Phần',
  });

  double get subtotal => price * quantity;

  @override
  List<Object?> get props => [
        ingredientId,
        stallId,
        stallName,
        name,
        imageUrl,
        price,
        quantity,
        unit,
      ];
}

/// Mâm cơm theo ngân sách - 1 chạm bỏ tất cả nguyên liệu vào giỏ.
class BudgetMealCombo extends Equatable {
  final String id;
  final String title;
  final String subtitle;
  final int servings;
  final String budgetLabel;
  final double totalPrice;
  final List<String> dishes;
  final String aiPrompt;
  final List<MealComboIngredient> ingredients;
  final String tag;

  const BudgetMealCombo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.servings,
    required this.budgetLabel,
    required this.totalPrice,
    required this.dishes,
    required this.aiPrompt,
    required this.ingredients,
    this.tag = 'Tiết kiệm',
  });

  @override
  List<Object?> get props => [
        id,
        title,
        subtitle,
        servings,
        budgetLabel,
        totalPrice,
        dishes,
        aiPrompt,
        ingredients,
        tag,
      ];
}

/// Dữ liệu mặc định khớp 100% với catalog DNGO (`scripts/catalog_data.js`).
class DefaultMarketDeals {
  DefaultMarketDeals._();

  static const List<FlashSaleItem> defaultFlashSales = [
    FlashSaleItem(
      ingredientId: 'NL02',
      stallId: 'GH01',
      name: 'Thịt heo ba rọi rút sườn',
      stallName: 'Sạp Thịt Cô Ba',
      imageUrl: 'assets/img/catalog/grocery-heo-bung.jpg',
      originalPrice: 145000,
      salePrice: 109000,
      discountPercent: 25,
      unit: 'Kg',
      remainingStock: 6,
    ),
    FlashSaleItem(
      ingredientId: 'NL55',
      stallId: 'GH03',
      name: 'Cá lóc đồng làm sạch',
      stallName: 'Hải Sản Đại Dương',
      imageUrl: 'assets/img/catalog/pantry-13.jpg',
      originalPrice: 115000,
      salePrice: 82000,
      discountPercent: 29,
      unit: 'Kg',
      remainingStock: 4,
    ),
    FlashSaleItem(
      ingredientId: 'NL03',
      stallId: 'GH02',
      name: 'Rau muống hạt sạch',
      stallName: 'Vựa Rau Chú Bảy',
      imageUrl: 'assets/img/catalog/ingredient-05.webp',
      originalPrice: 18000,
      salePrice: 12000,
      discountPercent: 33,
      unit: 'Bó',
      remainingStock: 12,
    ),
    FlashSaleItem(
      ingredientId: 'NL07',
      stallId: 'GH06',
      name: 'Xoài cát Hòa Lộc',
      stallName: 'Vựa Trái Cây Nhiệt Đới',
      imageUrl: 'assets/img/catalog/ingredient-13.webp',
      originalPrice: 80000,
      salePrice: 58000,
      discountPercent: 28,
      unit: 'Kg',
      remainingStock: 8,
    ),
  ];

  static const List<BudgetMealCombo> defaultBudgetCombos = [
    BudgetMealCombo(
      id: 'COMBO_65K',
      title: 'Mâm cơm 2 người gọn nhẹ',
      subtitle: 'Trứng chiên thịt băm + Canh rau mồng tơi',
      servings: 2,
      budgetLabel: '~65k • 2 người',
      totalPrice: 61000,
      tag: 'Tiết kiệm',
      dishes: ['Trứng chiên thịt băm', 'Canh mồng tơi', 'Cơm dẻo'],
      aiPrompt: 'Hướng dẫn nấu mâm cơm 2 người gồm trứng chiên thịt băm và canh rau mồng tơi nhanh trong 20 phút',
      ingredients: [
        MealComboIngredient(
          ingredientId: 'NL11',
          stallId: 'GH01',
          stallName: 'Sạp Thịt Cô Ba',
          name: 'Trứng gà ta sạch vỉ 10 quả',
          imageUrl: 'assets/img/catalog/ingredient-04.webp',
          price: 36000,
          quantity: 1,
          unit: 'Vỉ',
        ),
        MealComboIngredient(
          ingredientId: 'NL52',
          stallId: 'GH02',
          stallName: 'Vựa Rau Chú Bảy',
          name: 'Rau mồng tơi hữu cơ',
          imageUrl: 'assets/img/catalog/grocery-mong-toi.jpg',
          price: 14000,
          quantity: 1,
          unit: 'Bó',
        ),
        MealComboIngredient(
          ingredientId: 'NL32',
          stallId: 'GH04',
          stallName: 'Tạp Hóa Bà Tư',
          name: 'Đậu hũ non tươi sạch',
          imageUrl: 'assets/img/catalog/grocery-dau-hu-non.jpg',
          price: 11000,
          quantity: 1,
          unit: 'Hộp',
        ),
      ],
    ),
    BudgetMealCombo(
      id: 'COMBO_120K',
      title: 'Mâm cơm gia đình truyền thống',
      subtitle: 'Thịt nạc kho tiêu + Rau muống xào tỏi',
      servings: 4,
      budgetLabel: '~120k • 4 người',
      totalPrice: 145000,
      tag: 'Bán chạy',
      dishes: ['Thịt nạc vai kho', 'Rau muống xào', 'Hành ngò ăn kèm'],
      aiPrompt: 'Cách nấu mâm cơm 4 người thịt nạc vai kho tiêu và rau muống xào tỏi đậm đà đưa cơm',
      ingredients: [
        MealComboIngredient(
          ingredientId: 'NL39',
          stallId: 'GH01',
          stallName: 'Sạp Thịt Cô Ba',
          name: 'Thịt nạc vai heo',
          imageUrl: 'assets/img/catalog/grocery-heo-nac.jpg',
          price: 119000,
          quantity: 1,
          unit: 'Kg',
        ),
        MealComboIngredient(
          ingredientId: 'NL03',
          stallId: 'GH02',
          stallName: 'Vựa Rau Chú Bảy',
          name: 'Rau muống hạt sạch',
          imageUrl: 'assets/img/catalog/ingredient-05.webp',
          price: 16000,
          quantity: 1,
          unit: 'Bó',
        ),
        MealComboIngredient(
          ingredientId: 'NL53',
          stallId: 'GH02',
          stallName: 'Vựa Rau Chú Bảy',
          name: 'Hành lá & ngò rí tươi',
          imageUrl: 'assets/img/catalog/grocery-hanh-la.jpg',
          price: 10000,
          quantity: 1,
          unit: 'Bó',
        ),
      ],
    ),
    BudgetMealCombo(
      id: 'COMBO_145K',
      title: 'Canh chua cá lóc miền Tây',
      subtitle: 'Cá lóc làm sạch + Me chua + Cà chua bi',
      servings: 4,
      budgetLabel: '~160k • 4 người',
      totalPrice: 159000,
      tag: 'Đủ sạp chợ',
      dishes: ['Canh chua cá lóc', 'Cá kho tộ nhẹ', 'Rau thơm'],
      aiPrompt: 'Cách nấu canh chua cá lóc miền Tây chuẩn vị với me chua và cà chua',
      ingredients: [
        MealComboIngredient(
          ingredientId: 'NL55',
          stallId: 'GH03',
          stallName: 'Hải Sản Đại Dương',
          name: 'Cá lóc đồng làm sạch',
          imageUrl: 'assets/img/catalog/pantry-13.jpg',
          price: 109000,
          quantity: 1,
          unit: 'Kg',
        ),
        MealComboIngredient(
          ingredientId: 'NL04',
          stallId: 'GH02',
          stallName: 'Vựa Rau Chú Bảy',
          name: 'Cà chua bi Đà Lạt',
          imageUrl: 'assets/img/catalog/pantry-10.jpg',
          price: 34000,
          quantity: 1,
          unit: 'Kg',
        ),
        MealComboIngredient(
          ingredientId: 'NL65',
          stallId: 'GH04',
          stallName: 'Tạp Hóa Bà Tư',
          name: 'Me chua chín nấu canh',
          imageUrl: 'assets/img/catalog/grocery-me.jpg',
          price: 16000,
          quantity: 1,
          unit: 'Gói',
        ),
      ],
    ),
    BudgetMealCombo(
      id: 'COMBO_EAT_CLEAN',
      title: 'Thực đơn Eat-Clean 3 ngày',
      subtitle: 'Ức gà phi lê + Bông cải xanh + Dưa leo',
      servings: 2,
      budgetLabel: '~165k • 3 bữa',
      totalPrice: 167000,
      tag: 'Eat-Clean',
      dishes: ['Ức gà áp chảo', 'Bông cải luộc', 'Salad dưa leo'],
      aiPrompt: 'Gợi ý thực đơn eat-clean 3 bữa từ ức gà phi lê, bông cải xanh và dưa leo',
      ingredients: [
        MealComboIngredient(
          ingredientId: 'NL09',
          stallId: 'GH01',
          stallName: 'Sạp Thịt Cô Ba',
          name: 'Ức gà phi lê tươi',
          imageUrl: 'assets/img/catalog/pantry-06.jpg',
          price: 98000,
          quantity: 1,
          unit: 'Kg',
        ),
        MealComboIngredient(
          ingredientId: 'NL15',
          stallId: 'GH02',
          stallName: 'Vựa Rau Chú Bảy',
          name: 'Bông cải xanh Súp lơ',
          imageUrl: 'assets/img/catalog/pantry-17.jpg',
          price: 45000,
          quantity: 1,
          unit: 'Kg',
        ),
        MealComboIngredient(
          ingredientId: 'NL18',
          stallId: 'GH02',
          stallName: 'Vựa Rau Chú Bảy',
          name: 'Dưa leo baby sạch',
          imageUrl: 'assets/img/catalog/ingredient-08.webp',
          price: 24000,
          quantity: 1,
          unit: 'Kg',
        ),
      ],
    ),
  ];
}
