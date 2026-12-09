import 'dart:async';
import 'package:dngo/core/offline/connectivity_service.dart';
import 'package:dngo/core/offline/local_database_service.dart';
import 'package:dngo/feature/chat/data/datasources/firebase_chat_datasource.dart';
import 'package:dngo/feature/chat/data/repositories/chat_repository_impl.dart';
import 'package:dngo/feature/chat/domain/entities/chat_entities.dart';
import 'package:dngo/feature/chat/domain/usecases/chat_usecases.dart';
import 'package:dngo/feature/chat/presentation/cubit/chat_hub_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class MockFirebaseChatDataSource extends Mock
    implements FirebaseChatDataSource {}

class FakeConnectivityService implements ConnectivityService {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _online;

  FakeConnectivityService({bool initialOnline = true}) : _online = initialOnline;

  void setOnline(bool online) {
    _online = online;
    _controller.add(online);
  }

  @override
  bool get currentOnline => _online;

  @override
  Future<bool> get isOnline async => _online;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  @override
  Future<void> dispose() => _controller.close();
}

void main() {
  late MockFirebaseChatDataSource mockFirebaseChat;
  late LocalDatabaseService localDb;
  late FakeConnectivityService connectivity;
  late ChatRepositoryImpl repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    mockFirebaseChat = MockFirebaseChatDataSource();
    connectivity = FakeConnectivityService(initialOnline: true);
    localDb = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await localDb.database;

    when(() => mockFirebaseChat.getCurrentUserId()).thenReturn('BUYER_01');
    when(() => mockFirebaseChat.watchRooms('BUYER_01')).thenAnswer(
      (_) => Stream.value(const [
        ChatRoomEntity(
          roomId: 'ROOM_01',
          peerName: 'Sạp Thịt Cô Ba',
          lastMessage: 'Xin chào!',
          participants: ['BUYER_01', 'SELLER_01'],
        ),
      ]),
    );
    when(() => mockFirebaseChat.watchMessages('ROOM_01')).thenAnswer(
      (_) => Stream.value(const [
        ChatMessageEntity(
          id: 'M1',
          roomId: 'ROOM_01',
          senderId: 'SELLER_01',
          text: 'Hôm nay có thịt bò tươi',
        ),
      ]),
    );
    when(() => mockFirebaseChat.sendMessage(
          roomId: any(named: 'roomId'),
          senderId: any(named: 'senderId'),
          text: any(named: 'text'),
        )).thenAnswer((_) async {});

    repository = ChatRepositoryImpl(
      firebaseDataSource: mockFirebaseChat,
      localDb: localDb,
      connectivityService: connectivity,
      isFirebaseReady: () => true,
    );
  });

  tearDown(() async {
    await connectivity.dispose();
    await localDb.close();
  });

  group('ChatRepositoryImpl & ChatHubCubit', () {
    test('caches rooms/messages and queues offline outgoing chat_message in sync_queue',
        () async {
      final rooms = await repository.watchRooms('BUYER_01').first;
      expect(rooms.single.roomId, 'ROOM_01');

      connectivity.setOnline(false);
      await repository.sendMessage(
        roomId: 'ROOM_01',
        senderId: 'BUYER_01',
        text: 'Giữ giúp em 1kg nhé',
      );

      final ops = await localDb.getPendingSyncOperations();
      expect(ops.single.entityType, 'chat_message');
      expect(ops.single.payload['text'], 'Giữ giúp em 1kg nhé');

      final offlineMsgs = await repository.watchMessages('ROOM_01').first;
      expect(offlineMsgs.single.isPendingSync, isTrue);
      expect(offlineMsgs.single.text, 'Giữ giúp em 1kg nhé');
    });

    test('ChatHubCubit loads rooms, selects room, watches messages, and sends message',
        () async {
      final cubit = ChatHubCubit(
        getBackendStatusUseCase: GetChatBackendStatusUseCase(repository),
        getCurrentUserIdUseCase: GetChatCurrentUserIdUseCase(repository),
        watchRoomsUseCase: WatchChatRoomsUseCase(repository),
        watchMessagesUseCase: WatchChatMessagesUseCase(repository),
        sendMessageUseCase: SendChatMessageUseCase(repository),
      );

      cubit.initialize();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(cubit.state.isBackendReady, isTrue);
      expect(cubit.state.rooms.single.peerName, 'Sạp Thịt Cô Ba');

      cubit.selectRoom(cubit.state.rooms.single);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(cubit.state.messages.single.text, 'Hôm nay có thịt bò tươi');

      await cubit.sendMessage('Cho em đặt 500g');
      verify(() => mockFirebaseChat.sendMessage(
            roomId: 'ROOM_01',
            senderId: 'BUYER_01',
            text: 'Cho em đặt 500g',
          )).called(1);

      cubit.exitRoom();
      expect(cubit.state.selectedRoomId, isNull);
      await cubit.close();
    });
  });
}
