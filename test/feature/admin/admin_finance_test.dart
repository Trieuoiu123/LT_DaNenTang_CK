import 'dart:async';
import 'package:dngo/core/offline/connectivity_service.dart';
import 'package:dngo/core/offline/local_database_service.dart';
import 'package:dngo/feature/admin/tax_ledger/data/repositories/market_finance_repository_impl.dart';
import 'package:dngo/feature/admin/tax_ledger/domain/entities/market_finance_entities.dart';
import 'package:dngo/feature/admin/tax_ledger/domain/usecases/market_finance_usecases.dart';
import 'package:dngo/feature/admin/tax_ledger/presentation/cubit/admin_finance_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeConnectivity implements ConnectivityService {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  @override
  bool get currentOnline => true;
  @override
  Future<bool> get isOnline async => true;
  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;
  @override
  Future<void> dispose() => _controller.close();
}

void main() {
  late LocalDatabaseService localDb;
  late MarketFinanceRepositoryImpl repository;
  late AdminFinanceCubit cubit;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    localDb = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await localDb.database;
    repository = MarketFinanceRepositoryImpl(
      firebaseDataSource: null,
      localDb: localDb,
      connectivityService: _FakeConnectivity(),
      isFirebaseReady: () => false,
    );
    cubit = AdminFinanceCubit(
      getTaxOverview: GetTaxOverviewUseCase(repository),
      collectTax: CollectStallTaxUseCase(repository),
      getLedger: GetMarketLedgerUseCase(repository),
      addLedgerEntry: AddMarketLedgerEntryUseCase(repository),
      generateTaxCsv: const GenerateTaxCsvUseCase(),
    );
  });

  tearDown(() async {
    await cubit.close();
    await localDb.close();
  });

  test('GenerateTaxCsvUseCase tạo UTF-8 BOM và escape đúng dấu phẩy / ngoặc kép',
      () {
    final summary = TaxOverviewSummaryEntity(
      month: '2026-12',
      stalls: const [],
      receipts: [
        TaxReceiptEntity(
          receiptId: 'HD-001',
          stallId: 'GH01',
          stallCode: 'A-12',
          stallName: 'Sạp "Cô Ba", Khu A',
          ownerName: 'Trần Thị Người Bán',
          month: '2026-12',
          amount: 600000,
          paymentMethod: 'Tiền mặt',
          collectorName: 'BQL Chợ',
          note: 'Ghi chú, có dấu phẩy',
          createdAt: DateTime.utc(2026, 12, 10, 8, 0),
        ),
      ],
      totalExpected: 600000,
      totalCollected: 600000,
      paidCount: 1,
      unpaidCount: 0,
    );

    final csv = const GenerateTaxCsvUseCase().generateSync(summary);
    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv, contains('Mã hóa đơn,Mã sạp,Tên gian hàng'));
    expect(csv, contains('"Sạp ""Cô Ba"", Khu A"'));
    expect(csv, contains('"Ghi chú, có dấu phẩy"'));
  });

  test('AdminFinanceCubit thu thuế tự động tạo hóa đơn và ghi vào sổ chợ',
      () async {
    await cubit.loadTaxOverview(month: '2026-12');
    final overview = cubit.state.taxOverview!;
    expect(overview.paidCount, 1);
    expect(overview.unpaidCount, 2);

    final unpaidStall = overview.stalls.firstWhere((s) => !s.isPaid);
    await cubit.collectTax(
      stall: unpaidStall,
      paymentMethod: 'Tiền mặt',
      note: 'Thu trực tiếp tại sạp',
    );

    expect(cubit.state.taxOverview?.paidCount, 2);
    expect(cubit.state.taxOverview?.unpaidCount, 1);
    expect(
      cubit.state.ledgerEntries.any(
        (e) => e.isIncome && e.title.contains(unpaidStall.stallName),
      ),
      isTrue,
    );
  });

  test('AdminFinanceCubit thêm bút toán thu chi và lọc sổ chợ chính xác',
      () async {
    await cubit.loadLedger();
    final initialCount = cubit.state.ledgerEntries.length;

    await cubit.addLedgerEntry(
      title: 'Sửa đèn chiếu sáng khu C',
      category: 'Bảo trì',
      amount: 250000,
      isIncome: false,
      note: 'Thay 2 bóng LED',
    );

    expect(cubit.state.ledgerEntries.length, initialCount + 1);
    cubit.setLedgerFilter('expense');
    expect(cubit.state.filteredLedger.every((e) => !e.isIncome), isTrue);
    expect(
      cubit.state.filteredLedger.any((e) => e.title.contains('Sửa đèn')),
      isTrue,
    );
  });
}
