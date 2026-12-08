import 'package:dngo/core/models/cart_response.dart' as api;
import 'package:dngo/core/offline/connectivity_service.dart';
import 'package:dngo/core/offline/local_database_service.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/core/services/cart_api_service.dart';
import 'package:dngo/feature/buyer/cart/data/datasources/local_cart_datasource.dart';
import 'package:dngo/feature/buyer/cart/data/repositories/cart_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class MockCartApiService extends Mock implements CartApiService {}

class MockConnectivityService extends Mock implements ConnectivityService {}

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockCartApiService mockApi;
  late MockConnectivityService mockConnectivity;
  late MockAuthService mockAuth;
  late LocalDatabaseService localDb;
  late LocalCartDataSource localCartDataSource;
  late CartRepositoryImpl repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    mockApi = MockCartApiService();
    mockConnectivity = MockConnectivityService();
    mockAuth = MockAuthService();
    when(() => mockAuth.getBuyerId()).thenAnswer((_) async => 'BUYER_01');

    localDb = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await localDb.database;
    localCartDataSource = LocalCartDataSource(localDb);

    repository = CartRepositoryImpl(
      restCartApiService: mockApi,
      localCartDataSource: localCartDataSource,
      connectivityService: mockConnectivity,
      authService: mockAuth,
      isFirebaseReady: () => false,
    );
  });

  tearDown(() async {
    await localDb.close();
  });

  group('CartRepositoryImpl (Online + Offline)', () {
    test('getCart caches remote items to SQLite when online and reads cache when offline',
        () async {
      when(() => mockConnectivity.isOnline).thenAnswer((_) async => true);
      when(() => mockApi.getCart()).thenAnswer(
        (_) async => api.CartResponse.fromJson({
          'success': true,
          'cart': {
            'ma_don_hang': 'CART_1',
            'tong_tien': 50000,
            'tong_tien_goc': 50000,
            'tiet_kiem': 0,
            'so_mat_hang': 1,
          },
          'items': [
            {
              'ma_nguyen_lieu': 'NL01',
              'ma_gian_hang': 'GH01',
              'ten_gian_hang': 'Sạp Cô Ba',
              'ten_nguyen_lieu': 'Thịt bò',
              'hinh_anh': '',
              'gia_cuoi': 50000,
              'so_luong': 1,
            }
          ],
        }),
      );

      final onlineSnap = await repository.getCart();
      expect(onlineSnap.isFromOfflineCache, isFalse);
      expect(onlineSnap.items, hasLength(1));

      // Switch offline: must serve from SQLite cache without calling remote API again
      when(() => mockConnectivity.isOnline).thenAnswer((_) async => false);
      final offlineSnap = await repository.getCart();
      expect(offlineSnap.isFromOfflineCache, isTrue);
      expect(offlineSnap.items, hasLength(1));
      expect(offlineSnap.items.first.ingredientName, 'Thịt bò');
      verify(() => mockApi.getCart()).called(1);
    });

    test('addToCart while offline saves to local cart and enqueues sync_queue',
        () async {
      when(() => mockConnectivity.isOnline).thenAnswer((_) async => false);

      await repository.addToCart(
        ingredientId: 'NL02',
        stallId: 'GH02',
        quantity: 3,
        ingredientName: 'Rau muống',
        stallName: 'Vựa Rau',
        price: 15000,
      );

      final localItems = await localCartDataSource.getLocalCart('BUYER_01');
      expect(localItems, hasLength(1));
      expect(localItems.first.quantity, 3);
      expect(await localDb.getPendingSyncCount(), 1);
      verifyNever(() => mockApi.addToCart(
            maNguyenLieu: any(named: 'maNguyenLieu'),
            maGianHang: any(named: 'maGianHang'),
            soLuong: any(named: 'soLuong'),
          ));
    });
  });
}
