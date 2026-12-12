import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dngo/core/utils/app_logger.dart';
import '../../domain/entities/pending_account_entity.dart';

class FirebaseAccountApprovalDataSource {
  final FirebaseFirestore _firestore;

  FirebaseAccountApprovalDataSource({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<List<PendingAccountEntity>> getPendingAccounts() async {
    final snapshot = await _firestore
        .collection('users')
        .where('approved', isEqualTo: false)
        .limit(100)
        .get();
    AppLogger.info(
      '🛡️ [APPROVAL] Fetched ${snapshot.docs.length} pending partner account(s)',
    );

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final rawCreated = data['createdAt'];
      DateTime? createdAt;
      if (rawCreated is Timestamp) {
        createdAt = rawCreated.toDate();
      } else if (rawCreated != null) {
        createdAt = DateTime.tryParse(rawCreated.toString());
      }
      return PendingAccountEntity(
        uid: doc.id,
        username: (data['username'] ?? data['email'] ?? '').toString(),
        fullName: (data['fullName'] ?? 'Chưa cập nhật').toString(),
        role: (data['role'] ?? 'nguoi_mua').toString(),
        phone: (data['phone'] ?? '').toString(),
        stallName: data['stallName']?.toString(),
        marketId: data['marketId']?.toString(),
        createdAt: createdAt,
      );
    }).toList();
  }

  Future<void> approveAccount(String uid) async {
    AppLogger.info('🛡️ [APPROVAL] Approving uid=$uid');
    final userRef = _firestore.collection('users').doc(uid);
    final userDoc = await userRef.get();
    final data = userDoc.data() ?? <String, dynamic>{};
    final role = (data['role'] ?? 'nguoi_mua').toString();
    final marketId =
        (data['marketId'] ?? 'C01').toString().trim().isEmpty ? 'C01' : data['marketId'].toString().trim();

    final batch = _firestore.batch();
    final userUpdates = <String, dynamic>{
      'approved': true,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (role == 'nguoi_ban') {
      final existingStallId = data['stallId']?.toString().trim();
      final stallId = (existingStallId != null && existingStallId.isNotEmpty)
          ? existingStallId
          : 'GH_${uid.length > 6 ? uid.substring(0, 6).toUpperCase() : uid.toUpperCase()}';
      final fullName = (data['fullName'] ?? 'Tiểu thương DNGO').toString();
      final proposedStallName = data['stallName']?.toString().trim();
      final stallName = (proposedStallName != null && proposedStallName.isNotEmpty)
          ? proposedStallName
          : 'Gian hàng $fullName';
      final marketName = _resolveMarketName(marketId);

      userUpdates['stallId'] = stallId;
      userUpdates['marketId'] = marketId;

      if (existingStallId == null || existingStallId.isEmpty) {
        final stallRef = _firestore.collection('stalls').doc(stallId);
        batch.set(stallRef, {
          'id': stallId,
          'ma_gian_hang': stallId,
          'stall_code': 'M-${stallId.substring(stallId.length - 3)}',
          'ten_gian_hang': stallName,
          'ownerName': fullName,
          'ownerId': uid,
          'category': 'Nông sản & Thực phẩm',
          'vi_tri': 'Khu đối tác mới',
          'so_dien_thoai': (data['phone'] ?? '').toString(),
          'dia_chi': marketName,
          'danh_gia': 5.0,
          'rating': 5.0,
          'tinh_trang': 'dang_mo_cua',
          'so_san_pham': 0,
          'so_danh_gia': 0,
          'monthly_tax': 400000,
          'ma_cho': marketId,
          'cho': {
            'ma_cho': marketId,
            'ten_cho': marketName,
          },
          'hinh_anh': 'assets/img/shop_seller_1.png',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } else if (role == 'shipper') {
      userUpdates['marketId'] = marketId;
    }

    batch.update(userRef, userUpdates);
    await batch.commit();
    AppLogger.info('✅ [APPROVAL] Approved uid=$uid (role=$role)');
  }

  String _resolveMarketName(String marketId) {
    switch (marketId) {
      case 'DN01':
        return 'Chợ Hàn';
      case 'DN02':
        return 'Chợ Bắc Mỹ An';
      case 'C01':
      default:
        return 'Chợ Bến Thành';
    }
  }

  Future<void> rejectAccount(String uid) async {
    await _firestore.collection('users').doc(uid).update({
      'role': 'nguoi_mua',
      'approved': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
