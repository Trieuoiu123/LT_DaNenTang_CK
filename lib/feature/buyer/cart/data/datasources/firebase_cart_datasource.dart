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

  Future<void> upsertItem(CartItemModel item) async {
    final uid = _uid;
    await _itemsCollection(uid).doc(item.id).set({
      ...item.toJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteItem(String itemId) async {
    final uid = _uid;
    await _itemsCollection(uid).doc(itemId).delete();
  }

  Future<String> checkout(List<CartItemModel> selectedItems) async {
    final uid = _uid;
    final orderRef = _firestore.collection('orders').doc();
    final totalAmount = selectedItems.fold<double>(
      0,
      (sum, item) => sum + item.subtotal,
    );
    final sellerIds = selectedItems
        .map((item) => item.stallId)
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();

    final batch = _firestore.batch();
    batch.set(orderRef, {
      'orderId': orderRef.id,
      'buyerId': uid,
      'sellerIds': sellerIds,
      'status': 'cho_xac_nhan',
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
