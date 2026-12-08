import 'package:dngo/core/models/cart_response.dart' as api;
import 'package:dngo/core/services/cart_api_service.dart';
import 'package:dngo/core/services/nguyen_lieu_service.dart';
import 'package:dngo/feature/buyer/cart/presentation/cubit/cart_cubit.dart';
import 'package:dngo/feature/buyer/cart/presentation/screen/cart_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockCartApiService extends Mock implements CartApiService {}

class MockNguyenLieuService extends Mock implements NguyenLieuService {}

void main() {
  late MockCartApiService mockCartApi;
  late MockNguyenLieuService mockNguyenLieu;

  setUp(() {
    mockCartApi = MockCartApiService();
    mockNguyenLieu = MockNguyenLieuService();
  });

  group('CartPage Widget Test', () {
    testWidgets('renders empty cart state when no items returned',
        (tester) async {
      when(() => mockCartApi.getCart()).thenAnswer(
        (_) async => api.CartResponse.fromJson({
          'success': true,
          'cart': {
            'ma_don_hang': 'ORD1',
            'tong_tien': 0,
            'tong_tien_goc': 0,
            'tiet_kiem': 0,
            'so_mat_hang': 0,
          },
          'items': const [],
        }),
      );

      final cubit = CartCubit(
        cartApiService: mockCartApi,
        nguyenLieuService: mockNguyenLieu,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit..loadCart(),
            child: const CartView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Giỏ hàng trống'), findsOneWidget);
      await cubit.close();
    });

    testWidgets('renders cart items and updates selected total amount',
        (tester) async {
      when(() => mockCartApi.getCart()).thenAnswer(
        (_) async => api.CartResponse.fromJson({
          'success': true,
          'cart': {
            'ma_don_hang': 'ORD1',
            'tong_tien': 40000,
            'tong_tien_goc': 40000,
            'tiet_kiem': 0,
            'so_mat_hang': 1,
          },
          'items': [
            {
              'ma_nguyen_lieu': 'NL01',
              'ma_gian_hang': 'GH01',
              'ten_gian_hang': 'Sạp Cô Ba',
              'ten_nguyen_lieu': 'Cà chua bi',
              'hinh_anh': '',
              'gia_cuoi': 40000,
              'so_luong': 1,
            },
          ],
        }),
      );

      final cubit = CartCubit(
        cartApiService: mockCartApi,
        nguyenLieuService: mockNguyenLieu,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit..loadCart(),
            child: const CartView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cà chua bi'), findsOneWidget);
      cubit.toggleSelectAll();
      await tester.pump();
      expect((cubit.state as CartLoaded).totalAmount, 40000);
      await cubit.close();
    });
  });
}
