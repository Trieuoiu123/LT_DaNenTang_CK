import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/order_entity.dart';
import '../models/order_model.dart';

class FirebaseOrderDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirebaseOrderDataSource({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  Future<List<OrderSummaryModel>> getOrders({int limit = 20}) async {
    final uid = _auth.currentUser?.uid;
    Query<Map<String, dynamic>> query = _firestore.collection('orders');
    if (uid != null && uid.isNotEmpty) {
      query = query.where('buyerId', isEqualTo: uid);
    }
    final snapshot = await query.limit(limit).get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final createdAt = data['createdAt'];
      final orderDate = createdAt is Timestamp
          ? createdAt.toDate()
          : DateTime.tryParse(createdAt?.toString() ?? '') ?? DateTime.now();
      return OrderSummaryModel(
        orderId: doc.id,
        shopName: (data['shopName'] ?? 'Đơn hàng DNGO').toString(),
        totalAmount: (data['totalAmount'] as num?)?.toDouble() ?? 0.0,
        status: (data['status'] ?? 'cho_xac_nhan').toString(),
        orderDate: orderDate,
        paymentStatus: data['paymentStatus']?.toString(),
        paymentMethod: data['paymentMethod']?.toString(),
      );
    }).toList();
  }

  Future<OrderDetailEntity> getOrderDetail(String orderId) async {
    final doc = await _firestore.collection('orders').doc(orderId).get();
    if (!doc.exists || doc.data() == null) {
      throw Exception('Không tìm thấy đơn hàng $orderId');
    }
    final data = doc.data()!;
    final rawItems = data['items'] as List<dynamic>? ?? const [];
    final items = rawItems.whereType<Map>().map((raw) {
      final m = Map<String, dynamic>.from(raw);
      return OrderItemEntity(
        ingredientId: (m['ingredientId'] ?? m['ma_nguyen_lieu'] ?? '').toString(),
        stallId: (m['stallId'] ?? m['ma_gian_hang'] ?? '').toString(),
        name: (m['ingredientName'] ?? m['ten_nguyen_lieu'] ?? '').toString(),
        quantity: (m['quantity'] ?? m['so_luong'] as num?)?.toDouble() ?? 1,
        price: (m['price'] ?? m['gia_cuoi'] as num?)?.toDouble() ?? 0,
        unit: m['unit']?.toString(),
        imageUrl: m['imageUrl']?.toString(),
      );
    }).toList();

    return OrderDetailEntity(
      orderId: doc.id,
      status: (data['status'] ?? 'cho_xac_nhan').toString(),
      totalAmount: (data['totalAmount'] as num?)?.toDouble() ?? 0.0,
      items: items,
    );
  }

  Future<void> cancelOrder(String orderId) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': 'da_huy',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
