import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../config/firebase_bootstrap.dart';

class VoucherEntity extends Equatable {
  final String code;
  final String title;
  final String description;
  final String discountType; // 'fixed' | 'percent' | 'freeship'
  final double discountValue;
  final double maxDiscount;
  final double minOrderAmount;
  final String? stallId;
  final bool isActive;

  const VoucherEntity({
    required this.code,
    required this.title,
    required this.description,
    required this.discountType,
    required this.discountValue,
    this.maxDiscount = 0,
    this.minOrderAmount = 0,
    this.stallId,
    this.isActive = true,
  });

  factory VoucherEntity.fromJson(Map<String, dynamic> json) {
    return VoucherEntity(
      code: (json['code'] ?? '').toString().toUpperCase(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      discountType: (json['discountType'] ?? 'fixed').toString(),
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0,
      maxDiscount: (json['maxDiscount'] as num?)?.toDouble() ?? 0,
      minOrderAmount: (json['minOrderAmount'] as num?)?.toDouble() ?? 0,
      stallId: json['stallId']?.toString(),
      isActive: json['isActive'] != false,
    );
  }

  @override
  List<Object?> get props => [
        code,
        title,
        description,
        discountType,
        discountValue,
        maxDiscount,
        minOrderAmount,
        stallId,
        isActive,
      ];
}

/// Quản lý Mã giảm giá (Voucher) & Điểm thưởng đi chợ DNGO (0đ trên Cloud Firestore).
class VoucherService {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;

  VoucherService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  bool get _canUseFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  static const List<VoucherEntity> defaultVouchers = [
    VoucherEntity(
      code: 'FREESHIP150',
      title: 'Freeship đi chợ sáng',
      description: 'Miễn phí giao hàng (tối đa 25k) cho đơn từ 150.000đ',
      discountType: 'freeship',
      discountValue: 25000,
      maxDiscount: 25000,
      minOrderAmount: 150000,
    ),
    VoucherEntity(
      code: 'DNGO15K',
      title: 'Ưu đãi bạn mới 15.000đ',
      description: 'Giảm thẳng 15.000đ cho đơn đi chợ từ 100.000đ',
      discountType: 'fixed',
      discountValue: 15000,
      maxDiscount: 15000,
      minOrderAmount: 100000,
    ),
    VoucherEntity(
      code: 'CHOSOM10',
      title: 'Giảm 10% đi chợ sớm',
      description: 'Giảm 10% tối đa 30.000đ cho đơn từ 80.000đ',
      discountType: 'percent',
      discountValue: 10,
      maxDiscount: 30000,
      minOrderAmount: 80000,
    ),
  ];

  /// Tính số tiền giảm thực tế từ voucher.
  static double calculateDiscount(
    VoucherEntity voucher, {
    required double subtotal,
    required double deliveryFee,
  }) {
    if (!voucher.isActive || subtotal < voucher.minOrderAmount) {
      return 0;
    }
    switch (voucher.discountType) {
      case 'freeship':
        if (deliveryFee <= 0) return 0;
        final cap = voucher.maxDiscount > 0
            ? voucher.maxDiscount
            : voucher.discountValue;
        return math.min(deliveryFee, cap);
      case 'percent':
        final raw = subtotal * (voucher.discountValue / 100.0);
        final capped =
            voucher.maxDiscount > 0 ? math.min(raw, voucher.maxDiscount) : raw;
        return math.min(subtotal, capped.roundToDouble());
      case 'fixed':
      default:
        return math.min(subtotal, voucher.discountValue);
    }
  }

  Future<List<VoucherEntity>> getAvailableVouchers() async {
    if (!_canUseFirestore) return defaultVouchers;
    try {
      final snap = await _firestore.collection('vouchers').limit(30).get();
      if (snap.docs.isEmpty) return defaultVouchers;
      final list = snap.docs
          .map((d) => VoucherEntity.fromJson({'code': d.id, ...d.data()}))
          .where((v) => v.isActive)
          .toList();
      return list.isNotEmpty ? list : defaultVouchers;
    } catch (e) {
      debugPrint('🎟️ [VOUCHER] Fallback default vouchers: $e');
      return defaultVouchers;
    }
  }

  Future<VoucherEntity?> findVoucherByCode(String code) async {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty) return null;
    final list = await getAvailableVouchers();
    for (final v in list) {
      if (v.code == clean) return v;
    }
    for (final v in defaultVouchers) {
      if (v.code == clean) return v;
    }
    return null;
  }

  Future<void> markVoucherUsed(String code) async {
    if (!_canUseFirestore || code.trim().isEmpty) return;
    try {
      final docRef =
          _firestore.collection('vouchers').doc(code.trim().toUpperCase());
      final snap = await docRef.get();
      if (snap.exists) {
        await docRef.update({
          'usedCount': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {}
  }

  Future<int> getUserLoyaltyPoints({String? uid}) async {
    if (!_canUseFirestore) return 0;
    try {
      final targetUid =
          uid ?? (_injectedAuth ?? FirebaseAuth.instance).currentUser?.uid;
      if (targetUid == null || targetUid.isEmpty) return 0;
      final doc = await _firestore.collection('users').doc(targetUid).get();
      return (doc.data()?['loyaltyPoints'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> awardLoyaltyPoints(String buyerId, double orderTotal) async {
    if (!_canUseFirestore || buyerId.isEmpty || orderTotal <= 0) return;
    final earned = (orderTotal / 10000).floor();
    if (earned <= 0) return;
    try {
      await _firestore.collection('users').doc(buyerId).update({
        'loyaltyPoints': FieldValue.increment(earned),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}
