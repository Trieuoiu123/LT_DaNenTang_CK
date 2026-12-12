import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/core/services/realtime_notification_service.dart';
import 'package:dngo/feature/buyer/cart/domain/usecases/cart_usecases.dart';
import 'package:dngo/feature/buyer/home/domain/entities/market_deal_entity.dart';
import 'package:dngo/feature/buyer/home/domain/usecases/send_ai_message_usecase.dart';
import 'package:dngo/feature/buyer/home/presentation/cubit/home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSendAiMessageUseCase extends Mock implements SendAiMessageUseCase {}

class MockAuthService extends Mock implements AuthService {}

class MockAddToCartUseCase extends Mock implements AddToCartUseCase {}

void main() {
  late MockSendAiMessageUseCase mockAiUseCase;
  late MockAuthService mockAuthService;
  late MockAddToCartUseCase mockAddToCartUseCase;
  late RealtimeNotificationService notificationService;
  late HomeCubit cubit;

  setUpAll(() {
    registerFallbackValue(
      const AddToCartParams(
        ingredientId: 'NL01',
        stallId: 'GH01',
        quantity: 1,
      ),
    );
  });

  setUp(() {
    mockAiUseCase = MockSendAiMessageUseCase();
    mockAuthService = MockAuthService();
    mockAddToCartUseCase = MockAddToCartUseCase();
    notificationService = RealtimeNotificationService();
    when(() => mockAuthService.getUserData()).thenAnswer((_) async => null);
    when(() => mockAddToCartUseCase(any())).thenAnswer((_) async {});

    cubit = HomeCubit(
      sendAiMessageUseCase: mockAiUseCase,
      authService: mockAuthService,
      addToCartUseCase: mockAddToCartUseCase,
      notificationService: notificationService,
    );
  });

  tearDown(() async {
    await cubit.close();
    notificationService.dispose();
  });

  group('HomeCubit Flash Sale & Budget Meal Combos', () {
    test('initializeHome populates flashSales and budgetCombos', () async {
      await cubit.initializeHome();

      expect(cubit.state.flashSales, isNotEmpty);
      expect(cubit.state.budgetCombos, isNotEmpty);
      expect(cubit.state.chatMessages, hasLength(1));
    });

    test('addFlashSaleToCart calls AddToCartUseCase with sale price and logs deal notification',
        () async {
      await cubit.initializeHome();
      final item = cubit.state.flashSales.first;

      final ok = await cubit.addFlashSaleToCart(item);

      expect(ok, isTrue);
      final captured =
          verify(() => mockAddToCartUseCase(captureAny())).captured;
      expect(captured, hasLength(1));
      final params = captured.single as AddToCartParams;
      expect(params.ingredientId, item.ingredientId);
      expect(params.stallId, item.stallId);
      expect(params.price, item.salePrice);
      expect(notificationService.unreadCount.value, 1);
    });

    test('addMealComboToCart adds every ingredient of combo in 1 tap', () async {
      await cubit.initializeHome();
      final combo = DefaultMarketDeals.defaultBudgetCombos.first;

      final added = await cubit.addMealComboToCart(combo);

      expect(added, combo.ingredients.length);
      verify(() => mockAddToCartUseCase(any()))
          .called(combo.ingredients.length);
      expect(cubit.state.cartItemCount, combo.ingredients.length);
    });
  });
}
