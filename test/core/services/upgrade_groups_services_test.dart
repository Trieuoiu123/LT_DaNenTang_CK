import 'package:dngo/core/models/market_map_model.dart';
import 'package:dngo/core/services/dispute_service.dart';
import 'package:dngo/core/services/geocoding_service.dart';
import 'package:dngo/core/services/market_manager_service.dart';
import 'package:dngo/core/services/search_service.dart';
import 'package:dngo/core/services/voucher_service.dart';
import 'package:dngo/feature/admin/dispute/presentation/screen/admin_dispute_screen.dart';
import 'package:dngo/feature/buyer/home/domain/entities/market_deal_entity.dart';
import 'package:dngo/feature/buyer/market_map/presentation/screen/buyer_market_map_screen.dart';
import 'package:dngo/feature/chat/domain/entities/chat_entities.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockMarketManagerService extends Mock implements MarketManagerService {}

class _MockDisputeService extends Mock implements DisputeService {}

void main() {
  group('GeocodingService distance & shipping fee calculation', () {
    test('returns 0đ when market pickup is selected regardless of distance', () {
      expect(
        GeocodingService.calculateShippingFee(
          distanceKm: 6.5,
          isMarketPickup: true,
        ),
        0,
      );
    });

    test('computes tiered shipping fee by distance with 45k cap', () {
      expect(
        GeocodingService.calculateShippingFee(
          distanceKm: 1.8,
          isMarketPickup: false,
        ),
        12000,
      );
      expect(
        GeocodingService.calculateShippingFee(
          distanceKm: 3.4,
          isMarketPickup: false,
        ),
        20000,
      );
      expect(
        GeocodingService.calculateShippingFee(
          distanceKm: 25,
          isMarketPickup: false,
        ),
        45000,
      );
    });

    test('calculateDistanceKm computes distance between DNGO markets', () {
      final c01 = kMarketCoordinates['C01']!;
      final dn01 = kMarketCoordinates['DN01']!;
      final sameKm = GeocodingService.calculateDistanceKm(
        c01.lat,
        c01.lng,
        c01.lat,
        c01.lng,
      );
      final crossKm = GeocodingService.calculateDistanceKm(
        c01.lat,
        c01.lng,
        dn01.lat,
        dn01.lng,
      );
      expect(sameKm, 0);
      expect(crossKm, greaterThan(500));
    });
  });

  group('VoucherService discount & SearchService normalization', () {
    test('calculates fixed, percent with cap, freeship and minOrder guard', () {
      const fixedVoucher = VoucherEntity(
        code: 'DNGO15K',
        title: 'Giảm 15k',
        description: '',
        discountType: 'fixed',
        discountValue: 15000,
        minOrderAmount: 100000,
      );
      const percentVoucher = VoucherEntity(
        code: 'CHOSOM10',
        title: 'Giảm 10%',
        description: '',
        discountType: 'percent',
        discountValue: 10,
        maxDiscount: 30000,
        minOrderAmount: 80000,
      );
      const freeshipVoucher = VoucherEntity(
        code: 'FREESHIP150',
        title: 'Freeship',
        description: '',
        discountType: 'freeship',
        discountValue: 25000,
        maxDiscount: 25000,
        minOrderAmount: 150000,
      );

      expect(
        VoucherService.calculateDiscount(
          fixedVoucher,
          subtotal: 90000,
          deliveryFee: 12000,
        ),
        0,
      );
      expect(
        VoucherService.calculateDiscount(
          fixedVoucher,
          subtotal: 120000,
          deliveryFee: 12000,
        ),
        15000,
      );
      expect(
        VoucherService.calculateDiscount(
          percentVoucher,
          subtotal: 500000,
          deliveryFee: 12000,
        ),
        30000,
      );
      expect(
        VoucherService.calculateDiscount(
          freeshipVoucher,
          subtotal: 180000,
          deliveryFee: 16000,
        ),
        16000,
      );
    });

    test('SearchService.normalizeForSearch strips Vietnamese accents', () {
      expect(
        SearchService.normalizeForSearch('Thịt Ba Chỉ Bò Úc'),
        'thit ba chi bo uc',
      );
    });
  });

  group('Entities & Screens for Groups 1-3', () {
    test('ChatMessageEntity & FlashSaleItem & DisputeEntity hold upgraded fields',
        () {
      final endsAt = DateTime(2026, 12, 12, 18, 0);
      final deal = FlashSaleItem(
        dealId: 'DEAL1',
        ingredientId: 'NL01',
        stallId: 'GH01',
        name: 'Thịt ba chỉ bò',
        stallName: 'Sạp Cô Ba',
        imageUrl: 'assets/img/catalog/grocery-ba-bo.jpg',
        originalPrice: 200000,
        salePrice: 140000,
        discountPercent: 30,
        unit: 'Kg',
        remainingStock: 5,
        endsAt: endsAt,
      );
      expect(deal.dealId, 'DEAL1');
      expect(deal.endsAt, endsAt);

      const msg = ChatMessageEntity(
        id: 'm1',
        roomId: 'u1_GH01',
        senderId: 'u1',
        text: 'Hỏi sạp',
        imageUrl: 'https://example.com/a.jpg',
        productCard: {'name': 'Cá thu', 'price': '120.000đ'},
      );
      expect(msg.imageUrl, isNotNull);
      expect(msg.productCard?['name'], 'Cá thu');

      final dispute = DisputeEntity.fromJson('D01', {
        'orderId': 'ORD1',
        'buyerId': 'B1',
        'buyerName': 'Lan',
        'reason': 'Thiếu số lượng',
        'status': 'da_hoan_tien',
      });
      expect(dispute.statusLabel, 'Đã duyệt hoàn tiền');
    });

    testWidgets('BuyerMarketMapScreen renders stalls and shows banner on tap',
        (tester) async {
      final mockService = _MockMarketManagerService();
      when(() => mockService.getMapData(marketId: any(named: 'marketId')))
          .thenAnswer(
        (_) async => MarketMapResponse(
          success: true,
          market: MapMarketInfo(
            maCho: 'C01',
            tenCho: 'Chợ Bến Thành',
            diaChi: 'Q1',
            gridRows: 4,
            gridColumns: 4,
          ),
          grid: MapGridInfo(
            cellWidth: 100,
            cellHeight: 100,
            rows: 4,
            columns: 4,
          ),
          stores: [
            MapStoreInfo(
              maGianHang: 'GH01',
              tenGianHang: 'Sạp Thịt Cô Ba',
              viTri: 'Khu A - 12',
              gridRow: 1,
              gridCol: 1,
              tinhTrang: 'dang_mo_cua',
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BuyerMarketMapScreen(marketManagerService: mockService),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sơ đồ chợ trực quan'), findsOneWidget);
      expect(find.text('Sạp Thịt Cô Ba'), findsOneWidget);

      await tester.tap(find.text('Sạp Thịt Cô Ba'));
      await tester.pump();
      expect(find.text('Vào sạp'), findsOneWidget);
    });

    testWidgets('AdminDisputeScreen renders pending dispute and action buttons',
        (tester) async {
      final mockDispute = _MockDisputeService();
      when(() => mockDispute.getAllDisputes()).thenAnswer(
        (_) async => const [
          DisputeEntity(
            id: 'DSP_1',
            orderId: 'ORD_99',
            buyerId: 'B1',
            buyerName: 'Nguyễn Thị Hoa',
            reason: 'Thực phẩm không tươi',
            description: 'Cá giao bị mềm',
            status: 'cho_xu_ly',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AdminDisputeScreen(disputeService: mockDispute),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đơn #ORD_99'), findsOneWidget);
      expect(find.text('Duyệt hoàn tiền'), findsOneWidget);
      expect(find.text('Từ chối'), findsOneWidget);
    });
  });
}
