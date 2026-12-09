import 'package:dngo/core/usecase/usecase.dart';
import 'package:dngo/feature/buyer/ai_scanner/domain/entities/ai_scan_result_entity.dart';
import 'package:dngo/feature/buyer/ai_scanner/domain/repositories/on_device_ai_repository.dart';
import 'package:dngo/feature/buyer/ai_scanner/domain/usecases/ai_scanner_usecases.dart';
import 'package:dngo/feature/buyer/ai_scanner/presentation/cubit/ai_scanner_cubit.dart';
import 'package:dngo/feature/buyer/cart/domain/repositories/cart_repository.dart';
import 'package:dngo/feature/buyer/cart/domain/usecases/cart_usecases.dart';
import 'package:dngo/feature/buyer/ingredient/domain/entities/ingredient_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockOnDeviceAiRepository extends Mock implements OnDeviceAiRepository {}

class MockCartRepository extends Mock implements CartRepository {}

void main() {
  late MockOnDeviceAiRepository mockAiRepo;
  late MockCartRepository mockCartRepo;
  late AiScannerCubit cubit;

  final matchedTomato = const MatchedIngredientEntity(
    ingredient: IngredientEntity(
      id: 'NL02',
      name: 'Cà chua Đà Lạt',
      categoryId: 'DM02',
      categoryName: 'Rau củ quả',
      finalPrice: 25000,
      sellers: [
        StallSellerEntity(
          stallId: 'GH02',
          stallName: 'Vựa Rau Chú Bảy',
          position: 'B5',
          originalPrice: 25000,
          finalPrice: 25000,
        ),
      ],
    ),
    matchScore: 0.94,
    matchedBy: 'Tomato (cà chua)',
    suggestedQuantity: 2,
  );

  setUp(() {
    mockAiRepo = MockOnDeviceAiRepository();
    mockCartRepo = MockCartRepository();

    when(() => mockAiRepo.getScanHistory()).thenAnswer((_) async => const []);
    when(() => mockCartRepo.addToCart(
          ingredientId: any(named: 'ingredientId'),
          stallId: any(named: 'stallId'),
          quantity: any(named: 'quantity'),
          stallName: any(named: 'stallName'),
          ingredientName: any(named: 'ingredientName'),
          imageUrl: any(named: 'imageUrl'),
          price: any(named: 'price'),
        )).thenAnswer((_) async {});

    cubit = AiScannerCubit(
      analyzeImageUseCase: AnalyzeIngredientImageUseCase(mockAiRepo),
      scanListImageUseCase: ScanShoppingListImageUseCase(mockAiRepo),
      parseListTextUseCase: ParseShoppingListTextUseCase(mockAiRepo),
      getHistoryUseCase: GetAiScanHistoryUseCase(mockAiRepo),
      addToCartUseCase: AddToCartUseCase(mockCartRepo),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('AiScannerCubit', () {
    test('scanImage updates result and history in imageLabeling mode', () async {
      when(() => mockAiRepo.analyzeIngredientImage(
            imagePath: 'sample_tomato.jpg',
            hintName: 'tomato',
          )).thenAnswer(
        (_) async => AiScanResultEntity(
          id: 'scan_1',
          mode: AiScanMode.imageLabeling,
          sourceLabel: 'tomato',
          detectedLabels: const [
            DetectedLabelEntity(
              label: 'Tomato',
              vietnameseName: 'cà chua',
              confidence: 0.94,
            ),
          ],
          matchedIngredients: [matchedTomato],
          createdAt: DateTime(2026),
        ),
      );

      await cubit.scanImage('sample_tomato.jpg', hintName: 'tomato');

      expect(cubit.state.isScanning, isFalse);
      expect(cubit.state.result?.matchedIngredients, hasLength(1));
      expect(cubit.state.errorMessage, isNull);
    });

    test('analyzeShoppingText switches to OCR mode and shows error on empty input', () async {
      await cubit.analyzeShoppingText('   ');
      expect(cubit.state.errorMessage, isNotNull);

      when(() => mockAiRepo.parseShoppingListText(rawText: '2kg cà chua'))
          .thenAnswer(
        (_) async => AiScanResultEntity(
          id: 'scan_2',
          mode: AiScanMode.receiptOcr,
          sourceLabel: 'Ghi chú',
          matchedIngredients: [matchedTomato],
          createdAt: DateTime(2026),
        ),
      );

      await cubit.analyzeShoppingText('2kg cà chua');

      expect(cubit.state.mode, AiScanMode.receiptOcr);
      expect(cubit.state.result?.matchedIngredients.single.ingredient.id, 'NL02');
      expect(cubit.state.errorMessage, isNull);
    });

    test('addMatchedToCart delegates to AddToCartUseCase and emits successMessage', () async {
      await cubit.addMatchedToCart(matchedTomato);

      verify(() => mockCartRepo.addToCart(
            ingredientId: 'NL02',
            stallId: 'GH02',
            quantity: 2,
            stallName: 'Vựa Rau Chú Bảy',
            ingredientName: 'Cà chua Đà Lạt',
            imageUrl: '',
            price: 25000,
          )).called(1);
      expect(cubit.state.isAddingToCart, isFalse);
      expect(cubit.state.successMessage, contains('Cà chua Đà Lạt'));
    });

    test('loadHistory populates scan history via UseCase', () async {
      when(() => mockAiRepo.getScanHistory()).thenAnswer(
        (_) async => [
          AiScanHistoryEntryEntity(
            id: 'h1',
            mode: AiScanMode.imageLabeling,
            summary: 'cà chua (94%)',
            matchedCount: 1,
            createdAt: DateTime(2026),
          ),
        ],
      );

      final uc = GetAiScanHistoryUseCase(mockAiRepo);
      expect(await uc(const NoParams()), hasLength(1));

      await cubit.loadHistory();
      expect(cubit.state.history, hasLength(1));
    });
  });
}
