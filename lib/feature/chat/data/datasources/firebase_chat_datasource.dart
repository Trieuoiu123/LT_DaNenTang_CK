import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/chat_entities.dart';

/// DataSource làm việc trực tiếp với Firestore `chat_rooms` & Firebase Auth.
class FirebaseChatDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirebaseChatDataSource({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String? getCurrentUserId() => _auth.currentUser?.uid;

  Stream<List<ChatRoomEntity>> watchRooms(String userId) {
    return _firestore
        .collection('chat_rooms')
        .where('participants', arrayContains: userId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              final updatedRaw = data['updatedAt'];
              final updatedAt = updatedRaw is Timestamp
                  ? updatedRaw.toDate()
                  : DateTime.tryParse(updatedRaw?.toString() ?? '');
              return ChatRoomEntity(
                roomId: doc.id,
                peerName:
                    (data['peerName'] ?? data['stallName'] ?? 'Gian hàng')
                        .toString(),
                lastMessage: (data['lastMessage'] ?? '').toString(),
                updatedAt: updatedAt,
                participants: (data['participants'] as List<dynamic>?)
                        ?.map((e) => e.toString())
                        .toList() ??
                    const [],
              );
            }).toList());
  }

  Stream<List<ChatMessageEntity>> watchMessages(String roomId) {
    return _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              final createdRaw = data['createdAt'];
              final createdAt = createdRaw is Timestamp
                  ? createdRaw.toDate()
                  : DateTime.tryParse(createdRaw?.toString() ?? '');
              return ChatMessageEntity(
                id: doc.id,
                roomId: roomId,
                senderId: (data['senderId'] ?? '').toString(),
                text: (data['text'] ?? '').toString(),
                createdAt: createdAt,
              );
            }).toList());
  }

  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String text,
  }) async {
    final roomRef = _firestore.collection('chat_rooms').doc(roomId);
    await roomRef.collection('messages').add({
      'senderId': senderId,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await roomRef.set({
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
