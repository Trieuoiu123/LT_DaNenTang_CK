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

  group('PaymentCubit', () {
    test('searchAddress debounce is cancelled cleanly on close()', () async {
      when(() => mockGeocoding.searchAddress(any())).thenAnswer((_) async => []);

      cubit.searchAddress('Nguyen Hue');
      await cubit.close();

      await Future<void>.delayed(const Duration(milliseconds: 600));
      verifyNever(() => mockGeocoding.searchAddress(any()));
    });

    test('loadOrderSummary emits PaymentFailure when orderData is missing',
        () async {
      await cubit.loadOrderSummary(isBuyNow: false, isFromCart: false);
      expect(cubit.state, isA<PaymentFailure>());
    });

    test('loadOrderSummary builds order from cart data and switches payment method',
        () async {
      await cubit.loadOrderSummary(
        isFromCart: true,
        orderData: {
          'selectedItems': [
            {
              'maNguyenLieu': 'NL01',
              'maGianHang': 'GH01',
              'tenGianHang': 'Sạp Cô Ba',
              'tenNguyenLieu': 'Thịt bò',
              'gia': '100000',
              'soLuong': 2,
            }
          ],
          'totalAmount': 200000.0,
          'orderCode': 'ORD_100',
        },
      );

      expect(cubit.state, isA<PaymentLoaded>());
      final loaded = cubit.state as PaymentLoaded;
      expect(loaded.orderSummary.subtotal, 200000);
      expect(loaded.orderSummary.deliveryFee, 12000);
      expect(loaded.orderSummary.total, 212000);

      cubit.selectDeliveryMode(DeliveryMode.marketPickup);
      final pickupState = cubit.state as PaymentLoaded;
      expect(pickupState.orderSummary.deliveryFee, 0);
      expect(pickupState.orderSummary.total, 200000);

      cubit.selectPaymentMethod(PaymentMethod.vnpay);
      expect(
        (cubit.state as PaymentLoaded).selectedPaymentMethod,
        PaymentMethod.vnpay,
      );
    });
  });
}
