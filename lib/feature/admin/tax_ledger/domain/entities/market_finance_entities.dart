class StallTaxStatusEntity {
  final String stallId;
  final String stallCode;
  final String stallName;
  final String ownerName;
  final String category;
  final double monthlyTax;
  final String month;
  final bool isPaid;
  final String? latestReceiptId;
  final DateTime? paidAt;

  const StallTaxStatusEntity({
    required this.stallId,
    required this.stallCode,
    required this.stallName,
    required this.ownerName,
    required this.category,
    required this.monthlyTax,
    required this.month,
    required this.isPaid,
    this.latestReceiptId,
    this.paidAt,
  });
}

class TaxReceiptEntity {
  final String receiptId;
  final String stallId;
  final String stallCode;
  final String stallName;
  final String ownerName;
  final String month;
  final double amount;
  final String paymentMethod;
  final String collectorName;
  final String note;
  final DateTime createdAt;

  const TaxReceiptEntity({
    required this.receiptId,
    required this.stallId,
    required this.stallCode,
    required this.stallName,
    required this.ownerName,
    required this.month,
    required this.amount,
    required this.paymentMethod,
    required this.collectorName,
    this.note = '',
    required this.createdAt,
  });
}

class MarketLedgerEntryEntity {
  final String id;
  final String title;
  final String category;
  final double amount;
  final bool isIncome;
  final String note;
  final String createdBy;
  final DateTime createdAt;

  const MarketLedgerEntryEntity({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.isIncome,
    this.note = '',
    required this.createdBy,
    required this.createdAt,
  });
}

class TaxOverviewSummaryEntity {
  final String month;
  final List<StallTaxStatusEntity> stalls;
  final List<TaxReceiptEntity> receipts;
  final double totalExpected;
  final double totalCollected;
  final int paidCount;
  final int unpaidCount;

  const TaxOverviewSummaryEntity({
    required this.month,
    required this.stalls,
    required this.receipts,
    required this.totalExpected,
    required this.totalCollected,
    required this.paidCount,
    required this.unpaidCount,
  });
}
