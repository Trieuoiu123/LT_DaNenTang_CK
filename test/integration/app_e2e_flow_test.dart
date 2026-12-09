import 'dart:async';
import 'package:dngo/core/dependency/injection.dart';
import 'package:dngo/core/models/cart_response.dart' as api;
import 'package:dngo/core/offline/conflict_resolver.dart';
import 'package:dngo/core/offline/connectivity_service.dart';
import 'package:dngo/core/offline/local_database_service.dart';
import 'package:dngo/core/offline/sync_manager.dart';
import 'package:dngo/core/services/auth/auth_response.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/core/services/cart_api_service.dart';
import 'package:dngo/core/services/home_state_service.dart';
import 'package:dngo/core/services/nguyen_lieu_service.dart';
import 'package:dngo/core/widgets/offline_status_banner.dart';
import 'package:dngo/feature/buyer/ai_scanner/data/datasources/mlkit_vision_engine.dart';
import 'package:dngo/feature/buyer/ai_scanner/data/datasources/mlkit_vision_engine_stub.dart';
import 'package:dngo/feature/buyer/ai_scanner/data/repositories/on_device_ai_repository_impl.dart';
import 'package:dngo/feature/buyer/ai_scanner/domain/usecases/ai_scanner_usecases.dart';
import 'package:dngo/feature/buyer/ai_scanner/presentation/cubit/ai_scanner_cubit.dart';
import 'package:dngo/feature/buyer/ai_scanner/presentation/screen/ai_scanner_screen.dart';
import 'package:dngo/feature/buyer/cart/data/datasources/local_cart_datasource.dart';
import 'package:dngo/feature/buyer/cart/data/models/cart_item_model.dart';
import 'package:dngo/feature/buyer/cart/data/repositories/cart_repository_impl.dart';
import 'package:dngo/feature/buyer/cart/domain/usecases/cart_usecases.dart';
import 'package:dngo/feature/buyer/cart/presentation/cubit/cart_cubit.dart';
import 'package:dngo/feature/buyer/cart/presentation/screen/cart_page.dart';
import 'package:dngo/feature/buyer/home/domain/entities/ai_chat_entity.dart';
import 'package:dngo/feature/buyer/home/domain/repositories/ai_chat_repository.dart';
import 'package:dngo/feature/buyer/home/domain/usecases/send_ai_message_usecase.dart';
import 'package:dngo/feature/buyer/home/presentation/screen/home_screen.dart';
import 'package:dngo/feature/buyer/ingredient/domain/entities/ingredient_entity.dart';
import 'package:dngo/feature/buyer/ingredient/domain/repositories/ingredient_repository.dart';
import 'package:dngo/feature/login/presentation/cubit/login_cubit.dart';
import 'package:dngo/feature/login/presentation/screen/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class MockAuthService extends Mock implements AuthService {}

class MockCartApiService extends Mock implements CartApiService {}

class MockNguyenLieuService extends Mock implements NguyenLieuService {}

class MockAiChatRepository extends Mock implements AiChatRepository {}

class MockIngredientRepository extends Mock implements IngredientRepository {}

class FakeConnectivityService implements ConnectivityService {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _online;

  FakeConnectivityService({bool initialOnline = true}) : _online = initialOnline;

  void setOnline(bool online) {
    _online = online;
    _controller.add(online);
  }

  @override
  bool get currentOnline => _online;

  @override
  Future<bool> get isOnline async => _online;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  @override
  Future<void> dispose() => _controller.close();
}

void main() {
  late MockAuthService mockAuth;
  late MockCartApiService mockCartApi;
  late MockNguyenLieuService mockNguyenLieu;
  late MockAiChatRepository mockAiRepo;
  late FakeConnectivityService connectivity;
  late LocalDatabaseService localDb;
  late SyncManager syncManager;
  late CartRepositoryImpl cartRepository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    await clearDependencies();
    HomeStateService.reset();

    mockAuth = MockAuthService();
    mockCartApi = MockCartApiService();
    mockNguyenLieu = MockNguyenLieuService();
    mockAiRepo = MockAiChatRepository();
    connectivity = FakeConnectivityService(initialOnline: true);

    localDb = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );

    syncManager = SyncManager(
      connectivityService: connectivity,
      localDatabase: localDb,
      conflictResolver: const ConflictResolver(),
    );
    syncManager.registerHandler('cart', (item, resolver) async {
      final model = CartItemModel.fromJson(item.payload);
      await mockCartApi.addToCart(
        maNguyenLieu: model.ingredientId,
        maGianHang: model.stallId,
        soLuong: model.quantity.toDouble(),
      );
      return null;
    });

    when(() => mockAuth.getBuyerId()).thenAnswer((_) async => 'BUYER_01');
    when(() => mockAuth.getUserData()).thenAnswer((_) async => null);
    when(() => mockAuth.getUserRole()).thenAnswer((_) async => 'nguoi_mua');
    when(() => mockAuth.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
        )).thenAnswer(
      (_) async => AuthResponse(
        token: 'jwt-1',
        data: UserData.fromJson({
          'sub': 'BUYER_01',
          'ma_nguoi_dung': 'BUYER_01',
          'ten_dang_nhap': 'nguoimua',
          'ten_nguoi_dung': 'Người Mua',
          'vai_tro': 'nguoi_mua',
        }),
      ),
    );

    when(() => mockCartApi.addToCart(
          maNguyenLieu: any(named: 'maNguyenLieu'),
          maGianHang: any(named: 'maGianHang'),
          soLuong: any(named: 'soLuong'),
        )).thenAnswer(
      (_) async => api.AddToCartResponse.fromJson({'success': true}),
    );

    when(() => mockAiRepo.sendMessage(
          message: any(named: 'message'),
          sessionId: any(named: 'sessionId'),
          history: any(named: 'history'),
        )).thenAnswer(
      (_) async => const AiReplyEntity(
        reply: 'Gợi ý món Phở bò tái chín',
        sessionId: 'conv_e2e',
      ),
    );

    cartRepository = CartRepositoryImpl(
      restCartApiService: mockCartApi,
      localCartDataSource: LocalCartDataSource(localDb),
      connectivityService: connectivity,
      authService: mockAuth,
      syncManager: syncManager,
      isFirebaseReady: () => false,
    );

    getIt.registerSingleton<AuthService>(mockAuth);
    getIt.registerSingleton<SyncManager>(syncManager);
    getIt.registerSingleton<SendAiMessageUseCase>(
      SendAiMessageUseCase(mockAiRepo),
    );
  });

  tearDown(() async {
    HomeStateService.reset();
    await syncManager.dispose();
    await connectivity.dispose();
    await localDb.close();
    await clearDependencies();
  });

  testWidgets('E2E Core Flow: Login -> AI Chat', (tester) async {
    final loginCubit = LoginCubit(authService: mockAuth);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: loginCubit,
          child: const LoginView(),
        ),
        routes: {
          '/main': (_) => const HomeScreen(),
        },
      ),
    );

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'nguoimua');
    await tester.enterText(fields.at(1), '123456');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Gợi ý nấu phở');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Gợi ý món Phở bò tái chín'), findsOneWidget);
    await loginCubit.close();
  });

  testWidgets('E2E Offline Sync Flow: Offline write -> Banner -> Auto Sync',
      (tester) async {
    await tester.runAsync(() async {
      await localDb.database;
      connectivity.setOnline(false);
      await syncManager.refreshPendingCount(isOnlineOverride: false);

      await cartRepository.addToCart(
        ingredientId: 'NL01',
        stallId: 'GH01',
        quantity: 2,
        ingredientName: 'Thịt ba chỉ bò',
        stallName: 'Sạp Cô Ba',
        price: 220000,
      );
    });

    final cartCubit = CartCubit(
      cartApiService: mockCartApi,
      nguyenLieuService: mockNguyenLieu,
      getCartUseCase: GetCartUseCase(cartRepository),
      updateCartItemUseCase: UpdateCartItemUseCase(cartRepository),
      removeCartItemUseCase: RemoveCartItemUseCase(cartRepository),
      checkoutCartUseCase: CheckoutCartUseCase(cartRepository),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            OfflineStatusBanner(syncManager: syncManager),
            Expanded(
              child: BlocProvider.value(
                value: cartCubit,
                child: const CartView(),
              ),
            ),
          ],
        ),
      ),
    );

    await tester.runAsync(() async {
      await cartCubit.loadCart();
    });
    await tester.pumpAndSettle();

    expect(
      find.text('Đang ngoại tuyến • 1 thay đổi chờ đồng bộ'),
      findsOneWidget,
    );
    expect(find.text('Thịt ba chỉ bò'), findsOneWidget);

    await tester.runAsync(() async {
      expect(await localDb.getPendingSyncCount(), 1);
      connectivity.setOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(await localDb.getPendingSyncCount(), 0);
    });
    await tester.pumpAndSettle();

    expect(syncManager.currentSnapshot.status, SyncStateStatus.synced);
    verify(() => mockCartApi.addToCart(
          maNguyenLieu: 'NL01',
          maGianHang: 'GH01',
          soLuong: 2,
        )).called(1);

    await cartCubit.close();
  });

  testWidgets(
      'E2E On-Device AI -> Offline Cart Add -> Reconnect Auto Sync Flow',
      (tester) async {
    final mockIngredientRepo = MockIngredientRepository();
    when(() => mockIngredientRepo.getIngredients(
          page: any(named: 'page'),
          limit: any(named: 'limit'),
          categoryId: any(named: 'categoryId'),
          marketId: any(named: 'marketId'),
        )).thenAnswer(
      (_) async => const [
        IngredientEntity(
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
      ],
    );

    final MlKitVisionEngine visionEngine = WebFallbackMlKitVisionEngine();
    final aiScannerRepo = OnDeviceAiRepositoryImpl(
      visionEngine: visionEngine,
      ingredientRepository: mockIngredientRepo,
      localDb: localDb,
    );
    final aiScannerCubit = AiScannerCubit(
      analyzeImageUseCase: AnalyzeIngredientImageUseCase(aiScannerRepo),
      scanListImageUseCase: ScanShoppingListImageUseCase(aiScannerRepo),
      parseListTextUseCase: ParseShoppingListTextUseCase(aiScannerRepo),
      getHistoryUseCase: GetAiScanHistoryUseCase(aiScannerRepo),
      addToCartUseCase: AddToCartUseCase(cartRepository),
    );

    await tester.runAsync(() async {
      await localDb.database;
      connectivity.setOnline(false);
      await syncManager.refreshPendingCount(isOnlineOverride: false);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: aiScannerCubit,
          child: const AiScannerView(),
        ),
      ),
    );

    await tester.runAsync(() async {
      await aiScannerCubit.analyzeShoppingText('2 quả cà chua');
    });
    await tester.pumpAndSettle();

    expect(find.text('Cà chua Đà Lạt'), findsOneWidget);
    expect(find.text('Thêm giỏ'), findsOneWidget);

    await tester.runAsync(() async {
      final matched = aiScannerCubit.state.result!.matchedIngredients.single;
      await aiScannerCubit.addMatchedToCart(matched);
      expect(await localDb.getPendingSyncCount(), 1);

      connectivity.setOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(await localDb.getPendingSyncCount(), 0);
    });
    await tester.pumpAndSettle();

    verify(() => mockCartApi.addToCart(
          maNguyenLieu: 'NL02',
          maGianHang: 'GH02',
          soLuong: 2,
        )).called(1);

    await aiScannerCubit.close();
  });
}
