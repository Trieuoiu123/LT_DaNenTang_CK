import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/market_finance_entities.dart';
import '../models/market_finance_models.dart';

class FirebaseMarketFinanceDataSource {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;

  FirebaseMarketFinanceDataSource({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;

  Future<TaxOverviewSummaryEntity> getTaxOverview(String month) async {
    final stallsSnap = await _firestore.collection('stalls').limit(100).get();
    final receiptsSnap = await _firestore
        .collection('tax_receipts')
        .where('month', isEqualTo: month)
        .limit(200)
        .get();

    final receipts = receiptsSnap.docs
        .map((d) => TaxReceiptModel.fromJson(d.data(), id: d.id))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final receiptByStall = <String, TaxReceiptEntity>{};
    for (final r in receipts) {
      receiptByStall.putIfAbsent(r.stallId, () => r);
    }

    final stalls = stallsSnap.docs.map((doc) {
      final d = doc.data();
      final stallId = (d['ma_gian_hang'] ?? doc.id).toString();
      final receipt = receiptByStall[stallId];
      return StallTaxStatusModel(
        stallId: stallId,
        stallCode: (d['stall_code'] ?? stallId).toString(),
        stallName: (d['ten_gian_hang'] ?? 'Gian hàng $stallId').toString(),
        ownerName: (d['ownerName'] ?? 'Tiểu thương $stallId').toString(),
        category: (d['category'] ?? 'Thực phẩm tươi sống').toString(),
        monthlyTax: ((d['monthly_tax'] ?? 500000) as num).toDouble(),
        month: month,
        isPaid: receipt != null,
        latestReceiptId: receipt?.receiptId,
        paidAt: receipt?.createdAt,
      );
    }).toList();

    final totalExpected =
        stalls.fold<double>(0, (acc, s) => acc + s.monthlyTax);
    final totalCollected =
        receipts.fold<double>(0, (acc, r) => acc + r.amount);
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

  Future<TaxReceiptEntity> collectTax({
    required StallTaxStatusEntity stall,
    required String paymentMethod,
    String note = '',
  }) async {
    final collector = _auth.currentUser?.displayName ?? 'Ban Quản Lý Chợ';
    final receiptRef = _firestore.collection('tax_receipts').doc();
    final ledgerRef = _firestore.collection('market_ledger').doc();
    final now = DateTime.now();

    final receiptId = 'HD-${stall.month.replaceAll('-', '')}-${stall.stallId}';
    final batch = _firestore.batch();
    batch.set(receiptRef, {
      'receiptId': receiptId,
      'stallId': stall.stallId,
      'stallCode': stall.stallCode,
      'stallName': stall.stallName,
      'ownerName': stall.ownerName,
      'month': stall.month,
      'amount': stall.monthlyTax,
      'paymentMethod': paymentMethod,
      'collectorName': collector,
      'note': note,
      'createdAt': now.toIso8601String(),
      'serverCreatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(ledgerRef, {
      'id': ledgerRef.id,
      'title': 'Thu thuế ${stall.stallName} (${stall.month})',
      'category': 'Thuế mặt bằng',
      'amount': stall.monthlyTax,
      'isIncome': true,
      'note': 'Hóa đơn $receiptId • $paymentMethod',
      'createdBy': collector,
      'createdAt': now.toIso8601String(),
      'serverCreatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();

    return TaxReceiptModel(
      receiptId: receiptId,
      stallId: stall.stallId,
      stallCode: stall.stallCode,
      stallName: stall.stallName,
      ownerName: stall.ownerName,
      month: stall.month,
      amount: stall.monthlyTax,
      paymentMethod: paymentMethod,
      collectorName: collector,
      note: note,
      createdAt: now,
    );
  }

  Future<List<MarketLedgerEntryEntity>> getLedgerEntries() async {
    final snap = await _firestore.collection('market_ledger').limit(100).get();
    final entries = snap.docs
        .map((d) => MarketLedgerEntryModel.fromJson(d.data(), id: d.id))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  Future<MarketLedgerEntryEntity> addLedgerEntry({
    required String title,
    required String category,
    required double amount,
    required bool isIncome,
    String note = '',
  }) async {
    final actor = _auth.currentUser?.displayName ?? 'Ban Quản Lý Chợ';
    final ref = _firestore.collection('market_ledger').doc();
    final now = DateTime.now();
    await ref.set({
      'id': ref.id,
      'title': title,
      'category': category,
      'amount': amount,
      'isIncome': isIncome,
      'note': note,
      'createdBy': actor,
      'createdAt': now.toIso8601String(),
      'serverCreatedAt': FieldValue.serverTimestamp(),
    });
    return MarketLedgerEntryModel(
      id: ref.id,
      title: title,
      category: category,
      amount: amount,
      isIncome: isIncome,
      note: note,
      createdBy: actor,
      createdAt: now,
    );
  }
}
