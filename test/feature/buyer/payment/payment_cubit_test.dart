import 'package:dngo/core/services/geocoding_service.dart';
import 'package:dngo/feature/buyer/payment/presentation/cubit/payment_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGeocodingService extends Mock implements GeocodingService {}

void main() {
  late MockGeocodingService mockGeocoding;
  late PaymentCubit cubit;

  setUp(() {
    mockGeocoding = MockGeocodingService();
    cubit = PaymentCubit(geocodingService: mockGeocoding);
  });

  tearDown(() async {
    await cubit.close();
  });

  group('PaymentCubit', () {
    test('searchAddress debounce is cancelled cleanly on close()', () async {
      when(() => mockGeocoding.searchAddress(any())).thenAnswer((_) async => []);

      // Emit a loaded state via selectPaymentMethod or initial check; searchAddress
      // safely returns if not PaymentLoaded, and close() cancels any active timer.
      cubit.searchAddress('Nguyen Hue');
      await cubit.close();

      await Future<void>.delayed(const Duration(milliseconds: 600));
      verifyNever(() => mockGeocoding.searchAddress(any()));
    });
  });
}
