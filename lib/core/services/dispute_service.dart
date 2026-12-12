import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/firebase_bootstrap.dart';

class DisputeEntity extends Equatable {
  final String id;
  final String orderId;
  final String buyerId;
  final String buyerName;
  final List<String> sellerIds;
  final String reason;
  final String description;
  final String? evidenceImageUrl;
  final double refundAmount;
  final String status; // 'cho_xu_ly' | 'da_hoan_tien' | 'tu_choi'
  final String? resolutionNote;
  final String? compensationCode;
  final DateTime? createdAt;

  const DisputeEntity({
    required this.id,
    required this.orderId,
    required this.buyerId,
    required this.buyerName,
    this.sellerIds = const [],
    required this.reason,
    this.description = '',
    this.evidenceImageUrl,
    this.refundAmount = 0,
    this.status = 'cho_xu_ly',
    this.resolutionNote,
    this.compensationCode,
    this.createdAt,
  });

  String get statusLabel {
    switch (status) {
      case 'da_hoan_tien':
        return 'Đã duyệt hoàn tiền';
      case 'tu_choi':
        return 'Đã từ chối';
      case 'cho_xu_ly':
      default:
        return 'Đang chờ xử lý';
    }
  }

  factory DisputeEntity.fromJson(String id, Map<String, dynamic> json) {
    DateTime? created;
    final rawCreated = json['createdAt'];
    if (rawCreated is Timestamp) {
      created = rawCreated.toDate();
    } else if (rawCreated != null) {
      created = DateTime.tryParse(rawCreated.toString());
    }

    return DisputeEntity(
      id: id,
      orderId: (json['orderId'] ?? '').toString(),
      buyerId: (json['buyerId'] ?? '').toString(),
      buyerName: (json['buyerName'] ?? 'Khách hàng DNGO').toString(),
      sellerIds: (json['sellerIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      reason: (json['reason'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      evidenceImageUrl: json['evidenceImageUrl']?.toString(),
      refundAmount: (json['refundAmount'] as num?)?.toDouble() ?? 0,
      status: (json['status'] ?? 'cho_xu_ly').toString(),
      resolutionNote: json['resolutionNote']?.toString(),
      compensationCode: json['compensationCode']?.toString(),
      createdAt: created,
    );
  }

  @override
  List<Object?> get props => [
        id,
        orderId,
        buyerId,
        buyerName,
        sellerIds,
        reason,
        description,
        evidenceImageUrl,
        refundAmount,
        status,
        resolutionNote,
        compensationCode,
        createdAt,
      ];
}

/// Quản lý Khiếu nại / Hoàn tiền đồ tươi sống trong 2h trên Cloud Firestore (`disputes`).
class DisputeService {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;

  DisputeService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  bool get _canUseFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  Future<String> submitDispute({
    required String orderId,
    required String reason,
    required String description,
    String? evidenceImageUrl,
    double refundAmount = 0,
    List<String> sellerIds = const [],
  }) async {
    if (!_canUseFirestore) {
      throw Exception('Cần kết nối Firebase để gửi khiếu nại.');
    }
    final auth = _injectedAuth ?? FirebaseAuth.instance;
    final fbUser = auth.currentUser;
    if (fbUser == null) {
      throw Exception('Vui lòng đăng nhập lại để gửi khiếu nại.');
    }

    var resolvedSellerIds = sellerIds;
    var resolvedBuyerName = fbUser.displayName ?? 'Khách hàng DNGO';
    if (resolvedSellerIds.isEmpty) {
      try {
        final orderDoc =
            await _firestore.collection('orders').doc(orderId).get();
        final od = orderDoc.data();
        if (od != null) {
          resolvedSellerIds = (od['sellerIds'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [];
          if ((od['buyerName'] ?? '').toString().isNotEmpty) {
            resolvedBuyerName = od['buyerName'].toString();
          }
        }
      } catch (_) {}
    }

    final ref = _firestore.collection('disputes').doc();
    await ref.set({
      'id': ref.id,
      'orderId': orderId,
      'buyerId': fbUser.uid,
      'buyerName': resolvedBuyerName,
      'sellerIds': resolvedSellerIds,
      'reason': reason,
      'description': description,
      if (evidenceImageUrl != null && evidenceImageUrl.isNotEmpty)
        'evidenceImageUrl': evidenceImageUrl,
      'refundAmount': refundAmount,
      'status': 'cho_xu_ly',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<List<DisputeEntity>> getAllDisputes() async {
    if (!_canUseFirestore) return const [];
    final snap = await _firestore.collection('disputes').limit(100).get();
    final items = snap.docs
        .map((doc) => DisputeEntity.fromJson(doc.id, doc.data()))
        .toList();
    items.sort((a, b) {
      final at = a.createdAt?.millisecondsSinceEpoch ?? 0;
      final bt = b.createdAt?.millisecondsSinceEpoch ?? 0;
      return bt.compareTo(at);
    });
    return items;
  }

  Future<void> resolveDispute({
    required String disputeId,
    required bool approveRefund,
    required String resolutionNote,
    String? compensationCode,
  }) async {
    if (!_canUseFirestore) return;
    await _firestore.collection('disputes').doc(disputeId).update({
      'status': approveRefund ? 'da_hoan_tien' : 'tu_choi',
      'resolutionNote': resolutionNote,
      if (compensationCode != null && compensationCode.isNotEmpty)
        'compensationCode': compensationCode,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
