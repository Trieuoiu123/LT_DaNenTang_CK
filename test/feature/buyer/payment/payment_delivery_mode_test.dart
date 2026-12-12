import 'package:dngo/core/services/cart_api_service.dart';
import 'package:dngo/core/services/geocoding_service.dart';
import 'package:dngo/core/services/user_profile_service.dart';
import 'package:dngo/core/services/vnpay_service.dart';
import 'package:dngo/feature/buyer/payment/presentation/cubit/payment_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGeocodingService extends Mock implements GeocodingService {}

class MockVNPayService extends Mock implements VNPayService {}

class MockCartApiService extends Mock implements CartApiService {}

class MockUserProfileService extends Mock implements UserProfileService {}

void main() {
  late MockGeocodingService mockGeocoding;
  late MockVNPayService mockVnpay;
  late MockCartApiService mockCartApi;
  late MockUserProfileService mockProfile;
  late PaymentCubit cubit;

  setUp(() {
    mockGeocoding = MockGeocodingService();
    mockVnpay = MockVNPayService();
    mockCartApi = MockCartApiService();
    mockProfile = MockUserProfileService();
    when(() => mockProfile.getProfile())
        .thenThrow(Exception('skip profile in unit test'));

    cubit = PaymentCubit(
      geocodingService: mockGeocoding,
      vnpayService: mockVnpay,
      cartApiService: mockCartApi,
      userProfileService: mockProfile,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('PaymentCubit DeliveryMode & Vietnamese Prep Options', () {
    test('switches to marketPickup, selects market, toggles prep options, and builds notes',
        () async {
      await cubit.loadOrderSummary(
        isFromCart: true,
        orderData: {
          'selectedItems': [
            {
              'maNguyenLieu': 'NL55',
              'maGianHang': 'GH03',
              'tenGianHang': 'Hải Sản Đại Dương',
              'tenNguyenLieu': 'Cá lóc đồng làm sạch',
              'gia': '109000',
              'soLuong': 1,
            }
          ],
          'totalAmount': 109000.0,
        },
      );

      cubit.selectDeliveryMode(DeliveryMode.marketPickup);
      cubit.selectPickupMarket('Chợ Hàn — Cổng Trần Phú (Hải Châu, Đà Nẵng)');
      cubit.togglePrepOption('Làm sạch cá, cắt khúc');
      cubit.togglePrepOption('Tặng kèm hành ngò/ớt');
      cubit.updateNotes('Giao trước 17h30');

      final loaded = cubit.state as PaymentLoaded;
      expect(loaded.deliveryMode, DeliveryMode.marketPickup);
      expect(
        loaded.selectedPickupMarket,
        'Chợ Hàn — Cổng Trần Phú (Hải Châu, Đà Nẵng)',
      );
      expect(loaded.selectedPrepOptions, [
        'Làm sạch cá, cắt khúc',
        'Tặng kèm hành ngò/ớt',
      ]);
      expect(
        cubit.buildCombinedNotes(loaded),
        '[Sơ chế: Làm sạch cá, cắt khúc; Tặng kèm hành ngò/ớt] Giao trước 17h30',
      );

      cubit.togglePrepOption('Tặng kèm hành ngò/ớt');
      final updated = cubit.state as PaymentLoaded;
      expect(updated.selectedPrepOptions, ['Làm sạch cá, cắt khúc']);
    });
  });
}
