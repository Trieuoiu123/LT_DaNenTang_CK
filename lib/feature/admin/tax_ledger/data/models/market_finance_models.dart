import '../../domain/entities/market_finance_entities.dart';

class StallTaxStatusModel extends StallTaxStatusEntity {
  const StallTaxStatusModel({
    required super.stallId,
    required super.stallCode,
    required super.stallName,
    required super.ownerName,
    required super.category,
    required super.monthlyTax,
    required super.month,
    required super.isPaid,
    super.latestReceiptId,
    super.paidAt,
  });

  factory StallTaxStatusModel.fromJson(Map<String, dynamic> json) {
    return StallTaxStatusModel(
      stallId: (json['stallId'] ?? json['ma_gian_hang'] ?? '').toString(),
      stallCode: (json['stallCode'] ?? json['stall_code'] ?? '').toString(),
      stallName: (json['stallName'] ?? json['ten_gian_hang'] ?? '').toString(),
      ownerName: (json['ownerName'] ?? json['owner_name'] ?? 'Tiểu thương').toString(),
      category: (json['category'] ?? 'Khác').toString(),
      monthlyTax: ((json['monthlyTax'] ?? json['monthly_tax']) as num?)?.toDouble() ?? 500000,
      month: (json['month'] ?? '').toString(),
      isPaid: json['isPaid'] == true,
      latestReceiptId: json['latestReceiptId']?.toString(),
      paidAt: _parseFinanceDate(json['paidAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'stallId': stallId,
      'stallCode': stallCode,
      'stallName': stallName,
      'ownerName': ownerName,
      'category': category,
      'monthlyTax': monthlyTax,
      'month': month,
      'isPaid': isPaid,
      'latestReceiptId': latestReceiptId,
      'paidAt': paidAt?.toIso8601String(),
    };
  }
}

class TaxReceiptModel extends TaxReceiptEntity {
  const TaxReceiptModel({
    required super.receiptId,
    required super.stallId,
    required super.stallCode,
    required super.stallName,
    required super.ownerName,
    required super.month,
    required super.amount,
    required super.paymentMethod,
    required super.collectorName,
    super.note,
    required super.createdAt,
  });

  factory TaxReceiptModel.fromJson(Map<String, dynamic> json, {String? id}) {
    return TaxReceiptModel(
      receiptId: (id ?? json['receiptId'] ?? '').toString(),
      stallId: (json['stallId'] ?? '').toString(),
      stallCode: (json['stallCode'] ?? '').toString(),
      stallName: (json['stallName'] ?? '').toString(),
      ownerName: (json['ownerName'] ?? '').toString(),
      month: (json['month'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      paymentMethod: (json['paymentMethod'] ?? 'Tiền mặt').toString(),
      collectorName: (json['collectorName'] ?? 'Ban Quản Lý Chợ').toString(),
      note: (json['note'] ?? '').toString(),
      createdAt: _parseFinanceDate(json['createdAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'receiptId': receiptId,
      'stallId': stallId,
      'stallCode': stallCode,
      'stallName': stallName,
      'ownerName': ownerName,
      'month': month,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'collectorName': collectorName,
      'note': note,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class MarketLedgerEntryModel extends MarketLedgerEntryEntity {
  const MarketLedgerEntryModel({
    required super.id,
    required super.title,
    required super.category,
    required super.amount,
    required super.isIncome,
    super.note,
    required super.createdBy,
    required super.createdAt,
  });

  factory MarketLedgerEntryModel.fromJson(Map<String, dynamic> json, {String? id}) {
    return MarketLedgerEntryModel(
      id: (id ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? 'Khác').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      isIncome: json['isIncome'] != false,
      note: (json['note'] ?? '').toString(),
      createdBy: (json['createdBy'] ?? 'Ban Quản Lý Chợ').toString(),
      createdAt: _parseFinanceDate(json['createdAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'amount': amount,
      'isIncome': isIncome,
      'note': note,
      'createdBy': createdBy,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

DateTime? _parseFinanceDate(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  try {
    final dynamic dt = (raw as dynamic).toDate();
    if (dt is DateTime) return dt;
  } catch (_) {}
  return DateTime.tryParse(raw.toString());
}
