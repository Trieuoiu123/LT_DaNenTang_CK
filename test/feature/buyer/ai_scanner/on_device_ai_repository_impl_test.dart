import 'package:dngo/core/offline/local_database_service.dart';
import 'package:dngo/feature/buyer/ai_scanner/data/datasources/mlkit_vision_engine.dart';
import 'package:dngo/feature/buyer/ai_scanner/data/repositories/on_device_ai_repository_impl.dart';
import 'package:dngo/feature/buyer/ai_scanner/domain/entities/ai_scan_result_entity.dart';
import 'package:dngo/feature/buyer/ingredient/domain/entities/ingredient_entity.dart';
import 'package:dngo/feature/buyer/ingredient/domain/repositories/ingredient_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class MockMlKitVisionEngine extends Mock implements MlKitVisionEngine {}

class MockIngredientRepository extends Mock implements IngredientRepository {}

void main() {
  late MockMlKitVisionEngine mockVisionEngine;
  late MockIngredientRepository mockIngredientRepo;
  late LocalDatabaseService localDb;
  late OnDeviceAiRepositoryImpl repository;

  final catalog = [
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
  ];

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    mockVisionEngine = MockMlKitVisionEngine();
    mockIngredientRepo = MockIngredientRepository();
    localDb = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await localDb.database;

    when(() => mockIngredientRepo.getIngredients(
          page: any(named: 'page'),
          limit: any(named: 'limit'),
          categoryId: any(named: 'categoryId'),
          marketId: any(named: 'marketId'),
        )).thenAnswer((_) async => catalog);

    repository = OnDeviceAiRepositoryImpl(
      visionEngine: mockVisionEngine,
      ingredientRepository: mockIngredientRepo,
      localDb: localDb,
    );
  });

  tearDown(() async {
    await localDb.close();
  });

  group('OnDeviceAiRepositoryImpl', () {
    test('analyzeIngredientImage detects labels, matches catalog, and saves SQLite history', () async {
      when(() => mockVisionEngine.detectImageLabels(
            imagePath: '/tmp/tomato.jpg',
            hintName: 'tomato',
          )).thenAnswer((_) async => const [
            RawMlLabel(label: 'Tomato', confidence: 0.96),
          ]);

      final result = await repository.analyzeIngredientImage(
        imagePath: '/tmp/tomato.jpg',
        hintName: 'tomato',
      );

      expect(result.mode, AiScanMode.imageLabeling);
      expect(result.detectedLabels.single.vietnameseName, 'cà chua');
      expect(result.matchedIngredients.single.ingredient.id, 'NL02');

      final history = await repository.getScanHistory();
      expect(history, hasLength(1));
      expect(history.single.matchedCount, 1);
    });

    test('scanShoppingListImage uses OCR engine and matches ingredients', () async {
      when(() => mockVisionEngine.recognizeTextFromImage(
            imagePath: '/tmp/list.jpg',
          )).thenAnswer((_) async => const RawOcrResult(
            fullText: '500g thịt ba chỉ bò\n2 quả cà chua',
            engineName: 'Google ML Kit Text Recognition (On-Device)',
          ));

      final result = await repository.scanShoppingListImage(
        imagePath: '/tmp/list.jpg',
      );

      expect(result.mode, AiScanMode.receiptOcr);
      expect(result.extractedItems.length, 2);
      expect(
        result.matchedIngredients.map((m) => m.ingredient.id),
        containsAll(['NL01', 'NL02']),
      );
    });

    test('parseShoppingListText works offline without image and supports clearScanHistory', () async {
      final result = await repository.parseShoppingListText(
        rawText: '1kg cà chua',
      );

      expect(result.matchedIngredients.single.ingredient.id, 'NL02');
      expect((await repository.getScanHistory()).length, 1);

      await repository.clearScanHistory();
      expect(await repository.getScanHistory(), isEmpty);
    });
  });
}
