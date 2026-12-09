import 'package:dngo/feature/buyer/ai_scanner/data/datasources/ingredient_semantic_matcher.dart';
import 'package:dngo/feature/buyer/ai_scanner/data/datasources/mlkit_vision_engine.dart';
import 'package:dngo/feature/buyer/ingredient/domain/entities/ingredient_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const matcher = IngredientSemanticMatcher();

  final sampleCatalog = [
    const IngredientEntity(
      id: 'NL01',
      name: 'Thịt ba chỉ bò Úc',
      categoryId: 'DM01',
      categoryName: 'Thịt tươi sống',
      finalPrice: 220000,
    ),
    const IngredientEntity(
      id: 'NL02',
      name: 'Cà chua Đà Lạt',
      categoryId: 'DM02',
      categoryName: 'Rau củ quả',
      finalPrice: 25000,
    ),
    const IngredientEntity(
      id: 'NL03',
      name: 'Rau muống sạch',
      categoryId: 'DM02',
      categoryName: 'Rau củ quả',
      finalPrice: 15000,
    ),
    const IngredientEntity(
      id: 'NL04',
      name: 'Tôm sú tươi sống',
      categoryId: 'DM03',
      categoryName: 'Hải sản tươi sống',
      finalPrice: 185000,
    ),
  ];

  group('IngredientSemanticMatcher', () {
    test('normalizes Vietnamese text accurately by removing diacritics', () {
      expect(
        matcher.normalizeVietnamese('Thịt ba chỉ bò Úc'),
        'thit ba chi bo uc',
      );
      expect(
        matcher.normalizeVietnamese('  Đậu hũ   chính hiệu  '),
        'dau hu chinh hieu',
      );
    });

    test('maps ML Kit English labels to Vietnamese and ranks matched catalog items', () {
      final labels = matcher.mapRawLabels(const [
        RawMlLabel(label: 'Tomato', confidence: 0.94),
        RawMlLabel(label: 'Vegetable', confidence: 0.85),
      ]);

      expect(labels.first.vietnameseName, 'cà chua');

      final matched = matcher.matchByDetectedLabels(labels, sampleCatalog);
      expect(matched, isNotEmpty);
      expect(matched.first.ingredient.id, 'NL02');
      expect(matched.first.matchScore, greaterThan(0.8));
    });

    test('parses OCR shopping list lines with quantities and units and matches catalog', () {
      final extracted = matcher.parseShoppingListLines(
        '500g thịt ba chỉ bò\n2 bó rau muống\n1kg tôm sú',
      );

      expect(extracted.length, 3);
      expect(extracted[0].quantity, 500);
      expect(extracted[0].unit, 'g');
      expect(extracted[0].normalizedKeyword, 'thit ba chi bo');
      expect(extracted[1].quantity, 2);
      expect(extracted[1].unit, 'bó');

      final matched = matcher.matchByShoppingItems(extracted, sampleCatalog);
      final ids = matched.map((m) => m.ingredient.id).toSet();
      expect(ids, containsAll(['NL01', 'NL03', 'NL04']));

      final spinach = matched.firstWhere((m) => m.ingredient.id == 'NL03');
      expect(spinach.suggestedQuantity, 2);
    });
  });
}
