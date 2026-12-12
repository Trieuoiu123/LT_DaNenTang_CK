import 'package:dngo/feature/admin/tax_ledger/domain/entities/market_finance_entities.dart';
import 'package:dngo/feature/admin/tax_ledger/domain/repositories/market_finance_repository.dart';
import 'package:dngo/feature/admin/tax_ledger/domain/usecases/market_finance_usecases.dart';
import 'package:dngo/feature/admin/tax_ledger/presentation/cubit/admin_finance_cubit.dart';
import 'package:dngo/feature/admin/tax_ledger/presentation/screen/admin_ledger_screen.dart';
import 'package:dngo/feature/admin/tax_ledger/presentation/screen/admin_tax_screen.dart';
import 'package:dngo/feature/shipper/domain/entities/shipper_entities.dart';
import 'package:dngo/feature/shipper/domain/repositories/shipper_repository.dart';
import 'package:dngo/feature/shipper/domain/usecases/shipper_usecases.dart';
import 'package:dngo/feature/shipper/presentation/cubit/shipper_cubit.dart';
import 'package:dngo/feature/shipper/presentation/screen/shipper_main_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeShipperRepository implements ShipperRepository {
  final List<ShipperOrderEntity> _available = [
    const ShipperOrderEntity(
      orderId: 'DH-SHIP-101',
      marketId: 'C01',
      marketName: 'Chợ Bến Thành',
      buyerName: 'Nguyễn Văn Người Mua',
      buyerPhone: '0912345678',
      deliveryAddress: '123 Hai Bà Trưng, Q.1',
      status: 'da_xac_nhan',
      totalAmount: 285000,
      isCod: true,
      stallIds: ['GH01'],
    ),
  ];

  @override
  Future<List<ShipperOrderEntity>> getAvailableOrders({String? marketId}) async =>
      _available;

  @override
  Future<List<ShipperOrderEntity>> getMyActiveOrders() async => const [];

  @override
  Future<List<ShipperOrderEntity>> getDeliveryHistory() async => const [];

  @override
  Future<ShipperOrderEntity> acceptOrder(String orderId) async =>
      _available.first.copyWith(status: 'shipper_da_nhan');

  @override
  Future<ShipperOrderEntity> markStallPickedUp({
    required String orderId,
    required String stallId,
  }) async =>
      _available.first.copyWith(pickedUpStallIds: [stallId]);

  @override
  Future<ShipperOrderEntity> startShipping(String orderId) async =>
      _available.first.copyWith(status: 'dang_giao');

  @override
  Future<ShipperOrderEntity> completeDelivery({
    required String orderId,
    required bool codCollected,
    String note = '',
    String? proofImageUrl,
  }) async =>
      _available.first.copyWith(
        status: 'da_giao',
        codCollected: codCollected,
        proofImageUrl: proofImageUrl,
      );

  @override
  Future<void> updateShipperLocation({
    required String orderId,
    required double lat,
    required double lng,
  }) async {}

  @override
  Future<ShipperOrderEntity> reportDeliveryIssue({
    required String orderId,
    required String reason,
  }) async =>
      _available.first.copyWith(status: 'giao_that_bai', deliveryNote: reason);

  @override
  Future<ShipperWalletSummaryEntity> getWalletSummary() async =>
      const ShipperWalletSummaryEntity(
        deliveredCount: 1,
        totalEarnings: 15000,
        pendingCodAmount: 195000,
        settledCodAmount: 0,
        pendingCodOrderIds: ['DH-SHIP-099'],
      );

  @override
  Future<CodSettlementEntity> submitCodSettlement({
    required double amount,
    required List<String> orderIds,
    String note = '',
  }) async =>
      CodSettlementEntity(
        id: 'STL-01',
        shipperId: 'SHIPPER_001',
        amount: amount,
        orderIds: orderIds,
        note: note,
        createdAt: DateTime(2026, 12, 10),
      );
}

class _FakeMarketFinanceRepository implements MarketFinanceRepository {
  @override
  Future<TaxOverviewSummaryEntity> getTaxOverview(String month) async {
    final now = DateTime(2026, 12, 10);
    return TaxOverviewSummaryEntity(
      month: month,
      stalls: [
        StallTaxStatusEntity(
          stallId: 'GH01',
          stallCode: 'A-12',
          stallName: 'Sạp Thịt Cô Ba',
          ownerName: 'Trần Thị Người Bán',
          category: 'Thịt tươi sống',
          monthlyTax: 600000,
          month: month,
          isPaid: true,
          latestReceiptId: 'HD-001',
          paidAt: now,
        ),
        StallTaxStatusEntity(
          stallId: 'GH02',
          stallCode: 'B-05',
          stallName: 'Vựa Rau Sạch Chú Bảy',
          ownerName: 'Nguyễn Văn Bảy',
          category: 'Rau củ',
          monthlyTax: 450000,
          month: month,
          isPaid: false,
        ),
      ],
      receipts: [
        TaxReceiptEntity(
          receiptId: 'HD-001',
          stallId: 'GH01',
          stallCode: 'A-12',
          stallName: 'Sạp Thịt Cô Ba',
          ownerName: 'Trần Thị Người Bán',
          month: month,
          amount: 600000,
          paymentMethod: 'Chuyển khoản',
          collectorName: 'BQL Chợ',
          createdAt: now,
        ),
      ],
      totalExpected: 1050000,
      totalCollected: 600000,
      paidCount: 1,
      unpaidCount: 1,
    );
  }

  @override
  Future<TaxReceiptEntity> collectTax({
    required StallTaxStatusEntity stall,
    required String paymentMethod,
    String note = '',
  }) async =>
      TaxReceiptEntity(
        receiptId: 'HD-NEW',
        stallId: stall.stallId,
        stallCode: stall.stallCode,
        stallName: stall.stallName,
        ownerName: stall.ownerName,
        month: stall.month,
        amount: stall.monthlyTax,
        paymentMethod: paymentMethod,
        collectorName: 'BQL Chợ',
        note: note,
        createdAt: DateTime(2026, 12, 10),
      );

  @override
  Future<List<MarketLedgerEntryEntity>> getLedgerEntries() async => [
        MarketLedgerEntryEntity(
          id: 'LED-001',
          title: 'Thu thuế Sạp Thịt Cô Ba',
          category: 'Thuế mặt bằng',
          amount: 600000,
          isIncome: true,
          createdBy: 'BQL Chợ',
          createdAt: DateTime(2026, 12, 10),
        ),
        MarketLedgerEntryEntity(
          id: 'LED-002',
          title: 'Chi phí vệ sinh chợ',
          category: 'Vận hành',
          amount: 200000,
          isIncome: false,
          createdBy: 'BQL Chợ',
          createdAt: DateTime(2026, 12, 10),
        ),
      ];

  @override
  Future<MarketLedgerEntryEntity> addLedgerEntry({
    required String title,
    required String category,
    required double amount,
    required bool isIncome,
    String note = '',
  }) async =>
      MarketLedgerEntryEntity(
        id: 'LED-NEW',
        title: title,
        category: category,
        amount: amount,
        isIncome: isIncome,
        note: note,
        createdBy: 'BQL Chợ',
        createdAt: DateTime(2026, 12, 10),
      );
}

AdminFinanceCubit _buildFinanceCubit() {
  final repo = _FakeMarketFinanceRepository();
  return AdminFinanceCubit(
    getTaxOverview: GetTaxOverviewUseCase(repo),
    collectTax: CollectStallTaxUseCase(repo),
    getLedger: GetMarketLedgerUseCase(repo),
    addLedgerEntry: AddMarketLedgerEntryUseCase(repo),
    generateTaxCsv: const GenerateTaxCsvUseCase(),
  );
}

void main() {
  testWidgets('ShipperMainScreen hiển thị đủ 3 tab và đơn chờ nhận',
      (tester) async {
    final repo = _FakeShipperRepository();
    final cubit = ShipperCubit(
      getAvailableOrders: GetAvailableShipperOrdersUseCase(repo),
      getActiveOrders: GetMyActiveShipperOrdersUseCase(repo),
      getHistory: GetShipperHistoryUseCase(repo),
      acceptOrder: AcceptShipperOrderUseCase(repo),
      markStallPickedUp: MarkStallPickedUpUseCase(repo),
      startShipping: StartShippingUseCase(repo),
      completeDelivery: CompleteDeliveryUseCase(repo),
      reportIssue: ReportDeliveryIssueUseCase(repo),
      getWallet: GetShipperWalletUseCase(repo),
      submitSettlement: SubmitCodSettlementUseCase(repo),
    );

    await tester.pumpWidget(
      MaterialApp(home: ShipperMainScreen(cubit: cubit)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đơn chờ nhận'), findsOneWidget);
    expect(find.text('Nhận đơn'), findsOneWidget);
    expect(find.text('Đang giao'), findsOneWidget);
    expect(find.text('Ví & COD'), findsOneWidget);
    expect(find.text('DH-SHIP-101'), findsOneWidget);
  });

  testWidgets('AdminTaxScreen hiển thị KPI, danh sách gian hàng và nút xuất CSV',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: AdminTaxScreen(cubit: _buildFinanceCubit())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Thu Thuế Gian Hàng'), findsOneWidget);
    expect(find.text('Phải thu'), findsOneWidget);
    expect(find.text('Đã thu'), findsWidgets);
    expect(find.text('Thu thuế'), findsWidgets);
    expect(find.byIcon(Icons.download_outlined), findsOneWidget);
  });

  testWidgets('AdminLedgerScreen hiển thị Tổng thu, Tổng chi, Số dư ròng và nút Thêm bút toán',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: AdminLedgerScreen(cubit: _buildFinanceCubit())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sổ Chợ & Thu Chi'), findsOneWidget);
    expect(find.text('Tổng thu'), findsOneWidget);
    expect(find.text('Tổng chi'), findsOneWidget);
    expect(find.text('Số dư ròng'), findsOneWidget);
    expect(find.text('Thêm bút toán'), findsOneWidget);
    expect(find.text('Thu thuế Sạp Thịt Cô Ba'), findsOneWidget);
  });
}
