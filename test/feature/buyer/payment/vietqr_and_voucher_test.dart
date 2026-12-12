import 'package:dngo/core/services/cart_api_service.dart';
import 'package:dngo/core/services/geocoding_service.dart';
import 'package:dngo/core/services/user_profile_service.dart';
import 'package:dngo/core/services/vnpay_service.dart';
import 'package:dngo/core/services/voucher_service.dart';
import 'package:dngo/feature/buyer/payment/presentation/cubit/payment_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGeocodingService extends Mock implements GeocodingService {}

class _MockVNPayService extends Mock implements VNPayService {}

class _MockCartApiService extends Mock implements CartApiService {}

class _MockUserProfileService extends Mock implements UserProfileService {}

void main() {
  late _MockGeocodingService mockGeo;
  late _MockVNPayService mockVnpay;
  late _MockCartApiService mockCartApi;
  late _MockUserProfileService mockProfile;
  late VoucherService voucherService;
  late PaymentCubit cubit;

  setUp(() {
    mockGeo = _MockGeocodingService();
    mockVnpay = _MockVNPayService();
    mockCartApi = _MockCartApiService();
    mockProfile = _MockUserProfileService();
    voucherService = VoucherService();
    when(() => mockProfile.getProfile()).thenThrow(Exception('skip profile'));
    cubit = PaymentCubit(
      geocodingService: mockGeo,
      vnpayService: mockVnpay,
      cartApiService: mockCartApi,
      userProfileService: mockProfile,
      voucherService: voucherService,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('applies voucher discount, sets map location fee, and toggles marketPickup to 0đ',
      () async {
    await cubit.loadOrderSummary(
      isBuyNow: true,
      orderData: {
        'maNguyenLieu': 'NL01',
        'tenNguyenLieu': 'Thịt ba chỉ bò',
        'maGianHang': 'GH01',
        'tenGianHang': 'Sạp Cô Ba',
        'gia': '120000',
        'soLuong': 1,
      },
    );

    final initial = cubit.state as PaymentLoaded;
    expect(initial.orderSummary.subtotal, 120000);
    expect(initial.orderSummary.deliveryFee, 12000);
    expect(initial.orderSummary.total, 132000);
    expect(initial.availableVouchers, isNotEmpty);

    // Áp mã DNGO15K (-15.000đ cho đơn >= 100k)
    await cubit.applyVoucherCode('DNGO15K');
    final withVoucher = cubit.state as PaymentLoaded;
    expect(withVoucher.appliedVoucher?.code, 'DNGO15K');
    expect(withVoucher.orderSummary.discountAmount, 15000);
    expect(withVoucher.orderSummary.total, 117000);

    // Ghim vị trí xa 4.0 km (phí ship = 20.000đ)
    cubit.setMapDeliveryLocation(
      address: 'Quận 3, TP.HCM',
      lat: 10.785,
      lng: 106.685,
      distanceKm: 4.0,
      shippingFee: 20000,
    );
    final withMap = cubit.state as PaymentLoaded;
    expect(withMap.orderSummary.deliveryFee, 20000);
    expect(withMap.orderSummary.distanceKm, 4.0);
    expect(withMap.orderSummary.total, 125000);

    // Đổi sang Ghé chợ lấy -> phí ship = 0đ, tổng = 120000 - 15000 = 105000
    cubit.selectDeliveryMode(DeliveryMode.marketPickup);
    final pickup = cubit.state as PaymentLoaded;
    expect(pickup.orderSummary.deliveryFee, 0);
    expect(pickup.orderSummary.total, 105000);

    // Chọn phương thức VietQR
    cubit.selectPaymentMethod(PaymentMethod.vietqr);
    final vietQrState = cubit.state as PaymentLoaded;
    expect(vietQrState.selectedPaymentMethod, PaymentMethod.vietqr);
    expect(cubit.getPaymentMethodName(PaymentMethod.vietqr),
        'Chuyển khoản VietQR');
  });
}
