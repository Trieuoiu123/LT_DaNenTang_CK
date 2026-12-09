import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/dependency/injection.dart';
import '../cubit/chat_hub_cubit.dart';
import '../cubit/chat_hub_state.dart';

/// Màn hình nhắn tin realtime giữa Người mua và Người bán thông qua Clean Architecture (`ChatHubCubit`).
class ChatHubScreen extends StatelessWidget {
  const ChatHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ChatHubCubit>(
      create: (_) => getIt<ChatHubCubit>()..initialize(),
      child: const ChatHubView(),
    );
  }
}

class ChatHubView extends StatefulWidget {
  const ChatHubView({super.key});

  @override
  State<ChatHubView> createState() => _ChatHubViewState();
}

class _ChatHubViewState extends State<ChatHubView> {
  final TextEditingController _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatHubCubit, ChatHubState>(
      builder: (context, state) {
        if (!state.isBackendReady) {
          return Scaffold(
            appBar: AppBar(title: const Text('Tin nhắn với người bán')),
            body: _ChatOfflineOrUnconfiguredView(
              onBack: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final currentUid = state.currentUserId;
        if (currentUid == null || currentUid.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Tin nhắn với người bán')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline, size: 56, color: Colors.grey),
                    const SizedBox(height: 12),
                    const Text('Vui lòng đăng nhập để xem tin nhắn.'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text('Quay lại'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (state.selectedRoomId != null) {
          return _buildConversationScaffold(context, state, currentUid);
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Tin nhắn với người bán')),
          body: _buildRoomsBody(context, state),
        );
      },
    );
  }

  Widget _buildRoomsBody(BuildContext context, ChatHubState state) {
    if (state.isLoadingRooms && state.rooms.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.errorMessage != null && state.rooms.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(state.errorMessage!, textAlign: TextAlign.center),
        ),
      );
    }
    if (state.rooms.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Chưa có cuộc trò chuyện nào. Hãy chọn một gian hàng để bắt đầu nhắn tin.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      itemCount: state.rooms.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final room = state.rooms[index];
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.storefront)),
          title: Text(room.peerName),
          subtitle: Text(
            room.lastMessage.isEmpty ? 'Bắt đầu trò chuyện' : room.lastMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.read<ChatHubCubit>().selectRoom(room),
        );
      },
    );
  }

  Widget _buildConversationScaffold(
    BuildContext context,
    ChatHubState state,
    String currentUid,
  ) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.read<ChatHubCubit>().exitRoom(),
        ),
        title: Text(state.selectedPeerName ?? 'Trò chuyện'),
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            MaterialBanner(
              content: Text(state.errorMessage!),
              actions: [
                TextButton(
                  onPressed: () => context.read<ChatHubCubit>().initialize(),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          Expanded(
            child: _buildMessagesList(state, currentUid),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: 'Nhập tin nhắn...',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () {
                      final text = _messageController.text;
                      _messageController.clear();
                      context.read<ChatHubCubit>().sendMessage(text);
                    },
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList(ChatHubState state, String currentUid) {
    if (state.isLoadingMessages && state.messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.messages.isEmpty) {
      return const Center(child: Text('Hãy gửi tin nhắn đầu tiên!'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: state.messages.length,
      itemBuilder: (context, index) {
        final msg = state.messages[index];
        final isMe = msg.senderId == currentUid;
        return Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: isMe ? const Color(0xFF00B40F) : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  msg.text,
                  style: TextStyle(
                    color: isMe ? Colors.white : Colors.black87,
                  ),
                ),
                if (msg.isPendingSync) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Đang chờ đồng bộ',
                    style: TextStyle(
                      fontSize: 10,
                      color: isMe ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ChatOfflineOrUnconfiguredView extends StatelessWidget {
  final VoidCallback onBack;

  const _ChatOfflineOrUnconfiguredView({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 64,
              color: Theme.of(context).primaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              'Kênh chat realtime với người bán sử dụng Cloud Firestore.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Hãy cấu hình Firebase (--dart-define hoặc google-services.json) để đồng bộ tin nhắn trực tiếp.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Quay lại'),
            ),
          ],
        ),
      ),
    );
  }
}
