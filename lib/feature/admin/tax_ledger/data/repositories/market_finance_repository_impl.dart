import '../../../../../core/config/firebase_bootstrap.dart';
import '../../../../../core/offline/connectivity_service.dart';
import '../../../../../core/offline/local_database_service.dart';
import '../../domain/entities/market_finance_entities.dart';
import '../../domain/repositories/market_finance_repository.dart';
import '../datasources/firebase_market_finance_datasource.dart';
import '../models/market_finance_models.dart';

class MarketFinanceRepositoryImpl implements MarketFinanceRepository {
  static const String _ledgerCacheKey = 'admin_market_ledger';

  final FirebaseMarketFinanceDataSource? _firebaseDataSource;
  final LocalDatabaseService _localDb;
  final ConnectivityService _connectivityService;
  final bool Function()? _isFirebaseReady;

  MarketFinanceRepositoryImpl({
    FirebaseMarketFinanceDataSource? firebaseDataSource,
    required LocalDatabaseService localDb,
    required ConnectivityService connectivityService,
    bool Function()? isFirebaseReady,
  })  : _firebaseDataSource = firebaseDataSource,
        _localDb = localDb,
        _connectivityService = connectivityService,
        _isFirebaseReady = isFirebaseReady;

  bool get _useFirebase =>
      (_isFirebaseReady?.call() ?? FirebaseBootstrap.isInitialized) &&
      _firebaseDataSource != null;

  @override
  Future<TaxOverviewSummaryEntity> getTaxOverview(String month) async {
    final online = await _connectivityService.isOnline;
    if (_useFirebase && online) {
      try {
        final remote = await _firebaseDataSource!.getTaxOverview(month);
        await _saveTaxCache(month, remote);
        if (remote.stalls.isNotEmpty) return remote;
      } catch (_) {}
    }

    final cached = await _readTaxCache(month);
    if (cached != null) return cached;

    final seeded = _buildSeededOverview(month);
    await _saveTaxCache(month, seeded);
    return seeded;
  }

  @override
  Future<TaxReceiptEntity> collectTax({
    required StallTaxStatusEntity stall,
    required String paymentMethod,
    String note = '',
  }) async {
    final online = await _connectivityService.isOnline;
    TaxReceiptEntity receipt;
    if (_useFirebase && online) {
      receipt = await _firebaseDataSource!.collectTax(
        stall: stall,
        paymentMethod: paymentMethod,
        note: note,
      );
    } else {
      receipt = TaxReceiptModel(
        receiptId: 'HD-${stall.month.replaceAll('-', '')}-${stall.stallId}',
        stallId: stall.stallId,
        stallCode: stall.stallCode,
        stallName: stall.stallName,
        ownerName: stall.ownerName,
        month: stall.month,
        amount: stall.monthlyTax,
        paymentMethod: paymentMethod,
        collectorName: 'Ban Quản Lý Chợ',
        note: note,
        createdAt: DateTime.now(),
      );
    }

    // Cập nhật cache local & ghi thêm vào sổ chợ local
    final overview = await _readTaxCache(stall.month) ?? _buildSeededOverview(stall.month);
    final updatedStalls = overview.stalls.map((s) {
      if (s.stallId != stall.stallId) return s;
      return StallTaxStatusModel(
        stallId: s.stallId,
        stallCode: s.stallCode,
        stallName: s.stallName,
        ownerName: s.ownerName,
        category: s.category,
        monthlyTax: s.monthlyTax,
        month: s.month,
        isPaid: true,
        latestReceiptId: receipt.receiptId,
        paidAt: receipt.createdAt,
      );
    }).toList();
    final updatedReceipts = [receipt, ...overview.receipts];
    final nextSummary = _summarize(stall.month, updatedStalls, updatedReceipts);
    await _saveTaxCache(stall.month, nextSummary);

    final ledger = await _readLedgerCache() ?? _defaultLedgerEntries();
    final newLedgerEntry = MarketLedgerEntryModel(
      id: 'LED-${DateTime.now().millisecondsSinceEpoch}',
      title: 'Thu thuế ${stall.stallName} (${stall.month})',
      category: 'Thuế mặt bằng',
      amount: stall.monthlyTax,
      isIncome: true,
      note: 'Hóa đơn ${receipt.receiptId} • $paymentMethod',
      createdBy: receipt.collectorName,
      createdAt: receipt.createdAt,
    );
    await _saveLedgerCache([newLedgerEntry, ...ledger]);

    return receipt;
  }

  @override
  Future<List<MarketLedgerEntryEntity>> getLedgerEntries() async {
    final online = await _connectivityService.isOnline;
    if (_useFirebase && online) {
      try {
        final remote = await _firebaseDataSource!.getLedgerEntries();
        await _saveLedgerCache(remote);
        if (remote.isNotEmpty) return remote;
      } catch (_) {}
    }

    final cached = await _readLedgerCache();
    if (cached != null) return cached;

    final seeded = _defaultLedgerEntries();
    await _saveLedgerCache(seeded);
    return seeded;
  }

  @override
  Future<MarketLedgerEntryEntity> addLedgerEntry({
    required String title,
    required String category,
    required double amount,
    required bool isIncome,
    String note = '',
  }) async {
    final online = await _connectivityService.isOnline;
    MarketLedgerEntryEntity created;
    if (_useFirebase && online) {
      created = await _firebaseDataSource!.addLedgerEntry(
        title: title,
        category: category,
        amount: amount,
        isIncome: isIncome,
        note: note,
      );
    } else {
      created = MarketLedgerEntryModel(
        id: 'LED-${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        category: category,
        amount: amount,
        isIncome: isIncome,
        note: note,
        createdBy: 'Ban Quản Lý Chợ',
        createdAt: DateTime.now(),
      );
    }

    final existing = await _readLedgerCache() ?? _defaultLedgerEntries();
    await _saveLedgerCache([created, ...existing]);
    return created;
  }

  TaxOverviewSummaryEntity _summarize(
    String month,
    List<StallTaxStatusEntity> stalls,
    List<TaxReceiptEntity> receipts,
  ) {
    final totalExpected =
        stalls.fold<double>(0, (sum, s) => sum + s.monthlyTax);
    final totalCollected =
        receipts.fold<double>(0, (sum, r) => sum + r.amount);
    final paidCount = stalls.where((s) => s.isPaid).length;
    return TaxOverviewSummaryEntity(
      month: month,
      stalls: stalls,
      receipts: receipts,
      totalExpected: totalExpected,
      totalCollected: totalCollected,
      paidCount: paidCount,
      unpaidCount: stalls.length - paidCount,
    );
  }

  Future<void> _saveTaxCache(
    String month,
    TaxOverviewSummaryEntity summary,
  ) async {
    await _localDb.putCache(
      key: 'admin_tax_$month',
      collection: 'admin_tax',
      payload: {
        'stalls': summary.stalls
            .map((s) => StallTaxStatusModel(
                  stallId: s.stallId,
                  stallCode: s.stallCode,
                  stallName: s.stallName,
                  ownerName: s.ownerName,
                  category: s.category,
                  monthlyTax: s.monthlyTax,
                  month: s.month,
                  isPaid: s.isPaid,
                  latestReceiptId: s.latestReceiptId,
                  paidAt: s.paidAt,
                ).toJson())
            .toList(),
        'receipts': summary.receipts
            .map((r) => TaxReceiptModel(
                  receiptId: r.receiptId,
                  stallId: r.stallId,
                  stallCode: r.stallCode,
                  stallName: r.stallName,
                  ownerName: r.ownerName,
                  month: r.month,
                  amount: r.amount,
                  paymentMethod: r.paymentMethod,
                  collectorName: r.collectorName,
                  note: r.note,
                  createdAt: r.createdAt,
                ).toJson())
            .toList(),
      },
    );
  }

  Future<TaxOverviewSummaryEntity?> _readTaxCache(String month) async {
    final raw = await _localDb.getCache('admin_tax_$month');
    if (raw == null) return null;
    final stalls = (raw['stalls'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((m) => StallTaxStatusModel.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    final receipts = (raw['receipts'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((m) => TaxReceiptModel.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    return _summarize(month, stalls, receipts);
  }

  Future<void> _saveLedgerCache(List<MarketLedgerEntryEntity> entries) async {
    await _localDb.putCache(
      key: _ledgerCacheKey,
      collection: 'admin_ledger',
      payload: {
        'items': entries
            .map((e) => MarketLedgerEntryModel(
                  id: e.id,
                  title: e.title,
                  category: e.category,
                  amount: e.amount,
                  isIncome: e.isIncome,
                  note: e.note,
                  createdBy: e.createdBy,
                  createdAt: e.createdAt,
                ).toJson())
            .toList(),
      },
    );
  }

  Future<List<MarketLedgerEntryEntity>?> _readLedgerCache() async {
    final raw = await _localDb.getCache(_ledgerCacheKey);
    final items = raw?['items'];
    if (items is! List) return null;
    return items
        .whereType<Map>()
        .map((m) =>
            MarketLedgerEntryModel.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  TaxOverviewSummaryEntity _buildSeededOverview(String month) {
    final now = DateTime.now();
    final receipt1 = TaxReceiptModel(
      receiptId: 'HD-${month.replaceAll('-', '')}-GH01',
      stallId: 'GH01',
      stallCode: 'A-12',
      stallName: 'Sạp Thịt Cô Ba',
      ownerName: 'Trần Thị Người Bán',
      month: month,
      amount: 600000,
      paymentMethod: 'Chuyển khoản',
      collectorName: 'Ban Quản Lý Chợ Bến Thành',
      note: 'Thu đúng hạn đầu tháng',
      createdAt: now.subtract(const Duration(days: 2)),
    );
    final stalls = [
      StallTaxStatusModel(
        stallId: 'GH01',
        stallCode: 'A-12',
        stallName: 'Sạp Thịt Cô Ba',
        ownerName: 'Trần Thị Người Bán',
        category: 'Thịt tươi sống',
        monthlyTax: 600000,
        month: month,
        isPaid: true,
        latestReceiptId: receipt1.receiptId,
        paidAt: receipt1.createdAt,
      ),
      StallTaxStatusModel(
        stallId: 'GH02',
        stallCode: 'B-05',
        stallName: 'Vựa Rau Sạch Chú Bảy',
        ownerName: 'Nguyễn Văn Bảy',
        category: 'Rau củ & Trái cây',
        monthlyTax: 450000,
        month: month,
        isPaid: false,
      ),
      StallTaxStatusModel(
        stallId: 'GH03',
        stallCode: 'C-01',
        stallName: 'Hải Sản Tươi Sống Đại Dương',
        ownerName: 'Lê Minh Hải',
        category: 'Hải sản tươi sống',
        monthlyTax: 750000,
        month: month,
        isPaid: false,
      ),
    ];
    return _summarize(month, stalls, [receipt1]);
  }

  List<MarketLedgerEntryEntity> _defaultLedgerEntries() {
    final now = DateTime.now();
    return [
      MarketLedgerEntryModel(
        id: 'LED-001',
        title: 'Thu thuế mặt bằng Sạp Thịt Cô Ba',
        category: 'Thuế mặt bằng',
        amount: 600000,
        isIncome: true,
        note: 'Chuyển khoản ngân hàng',
        createdBy: 'Ban Quản Lý Chợ',
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      MarketLedgerEntryModel(
        id: 'LED-002',
        title: 'Chi phí vệ sinh & thu gom rác khu A-B-C',
        category: 'Vệ sinh chợ',
        amount: 350000,
        isIncome: false,
        note: 'Định kỳ hàng tuần',
        createdBy: 'Ban Quản Lý Chợ',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }
}
