import 'package:dngo/core/models/cart_response.dart' as api;
import 'package:dngo/core/models/nguyen_lieu_detail_model.dart';
import 'package:dngo/core/services/cart_api_service.dart';
import 'package:dngo/core/services/nguyen_lieu_service.dart';
import 'package:dngo/feature/buyer/cart/presentation/cubit/cart_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockCartApiService extends Mock implements CartApiService {}

class MockNguyenLieuService extends Mock implements NguyenLieuService {}

void main() {
  late MockCartApiService mockCartApi;
  late MockNguyenLieuService mockNguyenLieu;
  late CartCubit cubit;

  setUp(() {
    mockCartApi = MockCartApiService();
    mockNguyenLieu = MockNguyenLieuService();
    cubit = CartCubit(
      cartApiService: mockCartApi,
      nguyenLieuService: mockNguyenLieu,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('CartCubit', () {
    test('loadCart deduplicates missing-image detail requests for same productId', () async {
      when(() => mockCartApi.getCart()).thenAnswer(
        (_) async => api.CartResponse.fromJson({
          'success': true,
          'cart': {
            'ma_don_hang': 'ORD1',
            'tong_tien': 50000,
            'tong_tien_goc': 50000,
            'tiet_kiem': 0,
            'so_mat_hang': 2,
          },
          'items': [
            {
              'ma_nguyen_lieu': 'NL1',
              'ma_gian_hang': 'GH1',
              'ten_gian_hang': 'Shop 1',
              'ten_nguyen_lieu': 'Thit heo',
              'hinh_anh': '',
              'gia_cuoi': 25000,
              'so_luong': 1,
            },
            {
              'ma_nguyen_lieu': 'NL1',
              'ma_gian_hang': 'GH2',
              'ten_gian_hang': 'Shop 2',
              'ten_nguyen_lieu': 'Thit heo',
              'hinh_anh': '',
              'gia_cuoi': 25000,
              'so_luong': 1,
            },
          ],
        }),
      );

      when(() => mockNguyenLieu.getNguyenLieuDetail('NL1')).thenAnswer(
        (_) async => NguyenLieuDetailResponse.fromJson({
          'success': true,
          'data': {
            'ma_nguyen_lieu': 'NL1',
            'ten_nguyen_lieu': 'Thit heo',
            'ma_nhom_nguyen_lieu': 'NNL1',
            'ten_nhom_nguyen_lieu': 'Thit',
            'so_gian_hang': 2,
            'hinh_anh': 'https://example.com/nl1.png',
          },
          'sellers': {
            'data': [],
            'meta': {'page': 1, 'limit': 10, 'total': 0, 'hasNext': false},
          },
        }),
      );

      await cubit.loadCart();

      verify(() => mockNguyenLieu.getNguyenLieuDetail('NL1')).called(1);
      expect(cubit.state, isA<CartLoaded>());
      final loaded = cubit.state as CartLoaded;
      expect(loaded.items, hasLength(2));
      expect(loaded.items[0].productImage, 'https://example.com/nl1.png');
      expect(loaded.items[1].productImage, 'https://example.com/nl1.png');
    });

    test('toggleItemSelection and toggleSelectAll update totalAmount', () async {
      when(() => mockCartApi.getCart()).thenAnswer(
        (_) async => api.CartResponse.fromJson({
          'success': true,
          'cart': {
            'ma_don_hang': 'ORD1',
            'tong_tien': 30000,
            'tong_tien_goc': 30000,
            'tiet_kiem': 0,
            'so_mat_hang': 2,
          },
          'items': [
            {
              'ma_nguyen_lieu': 'NL1',
              'ma_gian_hang': 'GH1',
              'ten_gian_hang': 'Shop 1',
              'ten_nguyen_lieu': 'Rau',
              'hinh_anh': 'https://example.com/1.png',
              'gia_cuoi': 10000,
              'so_luong': 1,
            },
            {
              'ma_nguyen_lieu': 'NL2',
              'ma_gian_hang': 'GH1',
              'ten_gian_hang': 'Shop 1',
              'ten_nguyen_lieu': 'Ca',
              'hinh_anh': 'https://example.com/2.png',
              'gia_cuoi': 20000,
              'so_luong': 1,
            },
          ],
        }),
      );

      await cubit.loadCart();

      cubit.toggleItemSelection('NL1_GH1');
      expect((cubit.state as CartLoaded).totalAmount, 10000);

      cubit.toggleSelectAll();
      expect((cubit.state as CartLoaded).totalAmount, 30000);

      cubit.toggleSelectAll();
      expect((cubit.state as CartLoaded).totalAmount, 0);
    });
  });
}
