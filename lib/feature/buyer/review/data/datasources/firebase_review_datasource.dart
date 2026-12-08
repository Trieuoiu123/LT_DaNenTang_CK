import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/review_model.dart';

class FirebaseReviewDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirebaseReviewDataSource({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  Future<List<ReviewModel>> getStoreReviews(String shopId) async {
    final snapshot = await _firestore
        .collection('reviews')
        .where('shopId', isEqualTo: shopId)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final ts = data['createdAt'];
      final createdAt = ts is Timestamp
          ? ts.toDate()
          : DateTime.tryParse(ts?.toString() ?? '') ?? DateTime.now();
      return ReviewModel(
        id: doc.id,
        shopId: (data['shopId'] ?? shopId).toString(),
        userName: (data['userName'] ?? 'Người mua').toString(),
        userAvatar: (data['userAvatar'] ?? '').toString(),
        rating: (data['rating'] as num?)?.toDouble() ?? 5.0,
        comment: (data['comment'] ?? '').toString(),
        createdAt: createdAt,
        images: (data['images'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        isVerifiedPurchase: data['isVerifiedPurchase'] == true,
      );
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> submitReview({
    required String shopId,
    required int rating,
    required String comment,
    String? orderId,
    String? ingredientId,
    List<String> images = const [],
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Vui lòng đăng nhập để gửi đánh giá');
    }
    await _firestore.collection('reviews').add({
      'shopId': shopId,
      'buyerId': user.uid,
      'userName': user.displayName ?? user.email ?? 'Người mua',
      'userAvatar': user.photoURL ?? '',
      'rating': rating,
      'comment': comment,
      if (orderId != null) 'orderId': orderId,
      if (ingredientId != null) 'ingredientId': ingredientId,
      'images': images,
      'isVerifiedPurchase': orderId != null && orderId.isNotEmpty,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
