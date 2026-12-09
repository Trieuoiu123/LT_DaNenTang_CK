import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/cart_item_model.dart';

/// DataSource quản lý giỏ hàng và tạo đơn hàng trên Cloud Firestore.
class FirebaseCartDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirebaseCartDataSource({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Người dùng chưa đăng nhập Firebase');
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _itemsCollection(String uid) {
    return _firestore.collection('carts').doc(uid).collection('items');
  }

  Future<List<CartItemModel>> getCartItems() async {
    final uid = _uid;
    final snapshot = await _itemsCollection(uid).get();
    return snapshot.docs
        .map((doc) => CartItemModel.fromJson({'id': doc.id, ...doc.data()}))
        .toList();
  }

  /// Lấy snapshot hiện tại của một item trên Firestore phục vụ ConflictResolver.
  Future<({Map<String, dynamic> payload, DateTime updatedAt})?> getItemSnapshot(
    String itemId,
  ) async {
    final uid = _uid;
    final doc = await _itemsCollection(uid).doc(itemId).get();
    if (!doc.exists || doc.data() == null) return null;
    final data = Map<String, dynamic>.from(doc.data()!);
    final ts = data['updatedAt'];
    final updatedAt = ts is Timestamp
        ? ts.toDate()
        : DateTime.tryParse(ts?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);
    return (payload: data, updatedAt: updatedAt);
  }

  Future<void> upsertItem(CartItemModel item) async {
    final uid = _uid;
    await _itemsCollection(uid).doc(item.id).set({
      ...item.toJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Chỉ cập nhật số lượng để không ghi đè mất tên, giá và hình ảnh trên Firestore.
  Future<void> updateQuantityOnly(String itemId, int quantity) async {
    final uid = _uid;
    await _itemsCollection(uid).doc(itemId).set({
      'quantity': quantity,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteItem(String itemId) async {
    final uid = _uid;
    await _itemsCollection(uid).doc(itemId).delete();
  }

  Future<String> checkout(
    List<CartItemModel> selectedItems, {
    String paymentMethod = 'tien_mat',
    String? deliveryAddress,
    Map<String, dynamic>? recipient,
    String? timeSlotId,
  }) async {
    final uid = _uid;
    final orderRef = _firestore.collection('orders').doc();
    final totalAmount = selectedItems.fold<double>(
      0,
      (acc, item) => acc + item.subtotal,
    );

    final stallIds = selectedItems
        .map((item) => item.stallId)
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();

    // Ánh xạ stallId -> ownerId (UID người bán) để khớp firestore.rules
    final sellerIds = <String>{};
    for (final stallId in stallIds) {
      try {
        final stallDoc = await _firestore.collection('stalls').doc(stallId).get();
        final ownerId = stallDoc.data()?['ownerId']?.toString();
        if (ownerId != null && ownerId.isNotEmpty) {
          sellerIds.add(ownerId);
        } else {
          sellerIds.add(stallId);
        }
      } catch (_) {
        sellerIds.add(stallId);
      }
    }

    final firstStallName = selectedItems
        .map((e) => e.stallName)
        .where((name) => name.isNotEmpty)
        .firstOrNull;

    final batch = _firestore.batch();
    batch.set(orderRef, {
      'orderId': orderRef.id,
      'buyerId': uid,
      'sellerIds': sellerIds.toList(),
      'stallIds': stallIds,
      'shopName': firstStallName ?? 'Đơn hàng DNGO',
      'status': 'cho_xac_nhan',
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentMethod == 'chuyen_khoan' ? 'cho_thanh_toan' : 'chua_thanh_toan',
      'codAmount': paymentMethod == 'tien_mat' ? totalAmount : 0,
      'codCollected': false,
      'pickedUpStallIds': <String>[],
      'timeline': [
        {
          'id': 'evt_placed_${orderRef.id}',
          'kind': 'placed',
          'title': 'Người mua đã đặt đơn',
          'status': 'cho_xac_nhan',
          'actorRole': 'buyer',
          'timestamp': DateTime.now().toIso8601String(),
          'note': '',
        },
      ],
      if (deliveryAddress != null) 'deliveryAddress': deliveryAddress,
      if (recipient != null) 'recipient': recipient,
      if (timeSlotId != null) 'timeSlotId': timeSlotId,
      'totalAmount': totalAmount,
      'items': selectedItems.map((e) => e.toJson()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    for (final item in selectedItems) {
      batch.delete(_itemsCollection(uid).doc(item.id));
    }

    await batch.commit();
    return orderRef.id;
  }
}
