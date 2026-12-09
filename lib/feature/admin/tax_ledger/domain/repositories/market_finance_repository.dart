import '../entities/market_finance_entities.dart';

abstract interface class MarketFinanceRepository {
  Future<TaxOverviewSummaryEntity> getTaxOverview(String month);

  Future<TaxReceiptEntity> collectTax({
    required StallTaxStatusEntity stall,
    required String paymentMethod,
    String note = '',
  });

  Future<List<MarketLedgerEntryEntity>> getLedgerEntries();

  Future<MarketLedgerEntryEntity> addLedgerEntry({
    required String title,
    required String category,
    required double amount,
    required bool isIncome,
    String note = '',
  });
}
