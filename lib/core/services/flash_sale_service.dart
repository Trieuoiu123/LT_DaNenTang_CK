import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../config/firebase_bootstrap.dart';
import '../../feature/buyer/home/domain/entities/market_deal_entity.dart';

/// Dịch vụ Flash Sale giờ chót cho Tiểu thương tạo & Người mua săn deal trên Firestore (`deals`).
class FlashSaleService {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;

  FlashSaleService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  bool get _canUseFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  Future<List<FlashSaleItem>> getActiveFlashSales({int limit = 16}) async {
    if (!_canUseFirestore) return const [];
    try {
      final snap = await _firestore.collection('deals').limit(limit).get();
      final now = DateTime.now();
      final active = <FlashSaleItem>[];

      for (final doc in snap.docs) {
        final d = doc.data();
        if (d['isActive'] == false) continue;
        DateTime? endsAt;
        final rawEndsAt = d['endsAt'];
        if (rawEndsAt is Timestamp) {
          endsAt = rawEndsAt.toDate();
        } else if (rawEndsAt != null) {
          endsAt = DateTime.tryParse(rawEndsAt.toString());
        }
        if (endsAt != null && endsAt.isBefore(now)) continue;

        final stock = (d['remainingStock'] as num?)?.toInt() ?? 0;
        if (stock <= 0) continue;

        active.add(FlashSaleItem(
          dealId: doc.id,
          ingredientId: (d['ingredientId'] ?? '').toString(),
          stallId: (d['stallId'] ?? 'GH01').toString(),
          name: (d['name'] ?? '').toString(),
          stallName: (d['stallName'] ?? 'Gian hàng DNGO').toString(),
          imageUrl: (d['imageUrl'] ?? '').toString(),
          originalPrice: (d['originalPrice'] as num?)?.toDouble() ?? 0,
          salePrice: (d['salePrice'] as num?)?.toDouble() ?? 0,
          discountPercent: (d['discountPercent'] as num?)?.toInt() ?? 0,
          unit: (d['unit'] ?? 'Kg').toString(),
          remainingStock: stock,
          endsAt: endsAt,
        ));
      }

      active.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
      return active;
    } catch (e) {
      debugPrint('🔥 [FLASH SALE] Firestore read error: $e');
      return const [];
    }
  }

  Future<String> createFlashSale({
    required String ingredientId,
    required String name,
    required String unit,
    required String imageUrl,
    required double originalPrice,
    required int discountPercent,
    required int remainingStock,
    int durationHours = 3,
    String? stallId,
    String? stallName,
  }) async {
    if (!_canUseFirestore) {
      throw Exception('Cần kết nối Firebase để đăng Flash Sale.');
    }
    final auth = _injectedAuth ?? FirebaseAuth.instance;
    final fbUser = auth.currentUser;
    if (fbUser == null) {
      throw Exception('Vui lòng đăng nhập lại để tạo Flash Sale.');
    }

    String resolvedStallId = stallId ?? '';
    String resolvedStallName = stallName ?? '';
    if (resolvedStallId.isEmpty) {
      final userDoc =
          await _firestore.collection('users').doc(fbUser.uid).get();
      resolvedStallId =
          (userDoc.data()?['stallId'] ?? 'GH01').toString();
      resolvedStallName =
          (userDoc.data()?['stallName'] ?? 'Gian hàng DNGO').toString();
    }
    if (resolvedStallName.isEmpty) {
      final stallDoc =
          await _firestore.collection('stalls').doc(resolvedStallId).get();
      resolvedStallName =
          (stallDoc.data()?['ten_gian_hang'] ?? 'Gian hàng DNGO').toString();
    }

    final safeDiscount = discountPercent.clamp(5, 70);
    final salePrice =
        ((originalPrice * (100 - safeDiscount)) / 1000).round() * 10.0;
    final endsAt = DateTime.now().add(Duration(hours: durationHours));
    final ref = _firestore.collection('deals').doc();

    await ref.set({
      'id': ref.id,
      'sellerId': fbUser.uid,
      'stallId': resolvedStallId,
      'stallName': resolvedStallName,
      'ingredientId': ingredientId,
      'name': name,
      'unit': unit,
      'imageUrl': imageUrl,
      'originalPrice': originalPrice,
      'salePrice': salePrice > 0 ? salePrice : originalPrice,
      'discountPercent': safeDiscount,
      'remainingStock': remainingStock,
      'isActive': true,
      'endsAt': Timestamp.fromDate(endsAt),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return ref.id;
  }

  Future<void> deleteFlashSale(String dealId) async {
    if (!_canUseFirestore) return;
    await _firestore.collection('deals').doc(dealId).delete();
  }
}
