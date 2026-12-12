import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import 'local_storage_service.dart';

class FavoriteStallItem {
  final String stallId;
  final String stallName;
  final String viTri;
  final double rating;
  final String? imageUrl;
  final bool isOpen;

  const FavoriteStallItem({
    required this.stallId,
    required this.stallName,
    this.viTri = '',
    this.rating = 5.0,
    this.imageUrl,
    this.isOpen = true,
  });
}

/// Quản lý danh sách "Sạp ruột" (Gian hàng yêu thích) đồng bộ giữa Cloud Firestore & LocalStorage.
class FavoriteStallService {
  static const _localKey = 'favorite_stall_ids';
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;

  FavoriteStallService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  bool get _canUseFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  Future<List<String>> getFavoriteStallIds() async {
    if (_canUseFirestore) {
      final uid = (_injectedAuth ?? FirebaseAuth.instance).currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        try {
          final doc = await _firestore.collection('users').doc(uid).get();
          final raw = doc.data()?['favoriteStallIds'];
          if (raw is List) {
            final ids = raw.map((e) => e.toString()).toList();
            await _saveLocalIds(ids);
            return ids;
          }
        } catch (e) {
          debugPrint('❤️ [FAVORITE STALL] Firestore read fallback: $e');
        }
      }
    }
    return _getLocalIds();
  }

  Future<bool> isFavorite(String stallId) async {
    final ids = await getFavoriteStallIds();
    return ids.contains(stallId);
  }

  /// Trả về trạng thái mới sau khi toggle (true = đã thêm vào Sạp ruột).
  Future<bool> toggleFavoriteStall(String stallId) async {
    final current = await getFavoriteStallIds();
    final updated = List<String>.from(current);
    final bool nowFav;
    if (updated.contains(stallId)) {
      updated.remove(stallId);
      nowFav = false;
    } else {
      updated.add(stallId);
      nowFav = true;
    }

    await _saveLocalIds(updated);

    if (_canUseFirestore) {
      final uid = (_injectedAuth ?? FirebaseAuth.instance).currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        try {
          await _firestore.collection('users').doc(uid).set({
            'favoriteStallIds': updated,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (e) {
          debugPrint('❤️ [FAVORITE STALL] Firestore sync error: $e');
        }
      }
    }

    return nowFav;
  }

  Future<List<FavoriteStallItem>> getFavoriteStallDetails() async {
    final ids = await getFavoriteStallIds();
    if (ids.isEmpty || !_canUseFirestore) return const [];

    try {
      final snap = await _firestore.collection('stalls').limit(80).get();
      final byId = <String, Map<String, dynamic>>{
        for (final doc in snap.docs) doc.id: doc.data(),
      };
      final result = <FavoriteStallItem>[];
      for (final id in ids) {
        final d = byId[id];
        if (d == null) continue;
        final status = (d['tinh_trang'] ?? 'dang_mo_cua').toString();
        result.add(FavoriteStallItem(
          stallId: id,
          stallName: (d['ten_gian_hang'] ?? 'Gian hàng DNGO').toString(),
          viTri: (d['vi_tri'] ?? '').toString(),
          rating: (d['danh_gia'] ?? d['rating'] as num?)?.toDouble() ?? 5.0,
          imageUrl: d['hinh_anh']?.toString(),
          isOpen: status == 'dang_mo_cua' || status == 'mo_cua',
        ));
      }
      return result;
    } catch (_) {
      return const [];
    }
  }

  List<String> _getLocalIds() {
    if (!isDependencyRegistered<LocalStorageService>()) return const [];
    final raw = getIt<LocalStorageService>().getString(_localKey);
    if (raw == null || raw.isEmpty) return const [];
    return raw.split(',').where((e) => e.trim().isNotEmpty).toList();
  }

  Future<void> _saveLocalIds(List<String> ids) async {
    if (!isDependencyRegistered<LocalStorageService>()) return;
    await getIt<LocalStorageService>().setString(_localKey, ids.join(','));
  }
}
