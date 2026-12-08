import 'package:dngo/core/offline/connectivity_service.dart';
import 'package:dngo/core/offline/local_database_service.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/core/services/cart_api_service.dart';
import 'package:dngo/feature/buyer/cart/data/datasources/firebase_cart_datasource.dart';
import 'package:dngo/feature/buyer/cart/data/datasources/local_cart_datasource.dart';
import 'package:dngo/feature/buyer/cart/data/models/cart_item_model.dart';
import 'package:dngo/feature/buyer/cart/data/repositories/cart_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class MockFirebaseCartDataSource extends Mock
    implements FirebaseCartDataSource {}

class MockCartApiService extends Mock implements CartApiService {}

class MockConnectivityService extends Mock implements ConnectivityService {}

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockFirebaseCartDataSource mockFirebaseCart;
  late MockCartApiService mockApi;
  late MockConnectivityService mockConnectivity;
  late MockAuthService mockAuth;
  late LocalDatabaseService localDb;
  late LocalCartDataSource localCartDataSource;
  late CartRepositoryImpl repository;

  setUpAll(() {
    sqfliteFfiInit();
    registerFallbackValue(const CartItemModel(
      id: 'fallback',
      ingredientId: 'NL01',
      stallId: 'GH01',
      stallName: 'Sạp mẫu',
      ingredientName: 'Sản phẩm mẫu',
      price: 10000,
      quantity: 1,
    ));
  });

  setUp(() async {
    mockFirebaseCart = MockFirebaseCartDataSource();
    mockApi = MockCartApiService();
    mockConnectivity = MockConnectivityService();
    mockAuth = MockAuthService();

    when(() => mockAuth.getBuyerId()).thenAnswer((_) async => 'BUYER_01');
    when(() => mockConnectivity.isOnline).thenAnswer((_) async => true);

    localDb = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await localDb.database;
    localCartDataSource = LocalCartDataSource(localDb);

    repository = CartRepositoryImpl(
      firebaseDataSource: mockFirebaseCart,
      restCartApiService: mockApi,
      localCartDataSource: localCartDataSource,
      connectivityService: mockConnectivity,
      authService: mockAuth,
      isFirebaseReady: () => true,
    );
  });

  tearDown(() async {
    await localDb.close();
  });

  group('CartRepositoryImpl Firebase Consistency', () {
    test('updateQuantity uses updateQuantityOnly and preserves local metadata',
        () async {
      await localCartDataSource.upsertSyncedItem(
        'BUYER_01',
        const CartItemModel(
          id: 'NL01_GH01',
          ingredientId: 'NL01',
          stallId: 'GH01',
          stallName: 'Sạp Thịt Cô Ba',
          ingredientName: 'Thịt ba chỉ bò Úc',
          imageUrl: 'https://example.com/beef.png',
          price: 220000,
          quantity: 1,
        ),
      );
      when(() => mockFirebaseCart.updateQuantityOnly('NL01_GH01', 4))
          .thenAnswer((_) async {});

      await repository.updateQuantity(
        ingredientId: 'NL01',
        stallId: 'GH01',
        cartId: 'FB_CART_BUYER_01',
        quantity: 4,
      );

      verify(() => mockFirebaseCart.updateQuantityOnly('NL01_GH01', 4))
          .called(1);
      verifyNever(() => mockFirebaseCart.upsertItem(any()));

      final cached = await localCartDataSource.getLocalCart('BUYER_01');
      expect(cached, hasLength(1));
      expect(cached.first.quantity, 4);
      expect(cached.first.ingredientName, 'Thịt ba chỉ bò Úc');
      expect(cached.first.stallName, 'Sạp Thịt Cô Ba');
      expect(cached.first.price, 220000);
    });

    test('addToCart syncs local cache and checkout submits selected items',
        () async {
      when(() => mockFirebaseCart.upsertItem(any())).thenAnswer((_) async {});
      when(() => mockFirebaseCart.checkout(any()))
          .thenAnswer((_) async => 'ORD_FB_001');

      await repository.addToCart(
        ingredientId: 'NL02',
        stallId: 'GH01',
        quantity: 2,
        stallName: 'Sạp Thịt Cô Ba',
        ingredientName: 'Thịt heo ba rọi',
        price: 133000,
      );

      final cachedBeforeCheckout =
          await localCartDataSource.getLocalCart('BUYER_01');
      expect(cachedBeforeCheckout, hasLength(1));

      final orderId = await repository.checkout(
        selectedItems: [
          {'ingredient_id': 'NL02', 'stall_id': 'GH01'},
        ],
      );

      expect(orderId, 'ORD_FB_001');
      final capturedItems = verify(() => mockFirebaseCart.checkout(captureAny()))
          .captured
          .single as List<CartItemModel>;
      expect(capturedItems, hasLength(1));
      expect(capturedItems.first.ingredientId, 'NL02');
      expect(await localCartDataSource.getLocalCart('BUYER_01'), isEmpty);
    });
  });
}
