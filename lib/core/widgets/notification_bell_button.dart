import 'package:flutter/material.dart';
import '../dependency/injection.dart';
import '../services/realtime_notification_service.dart';
import '../theme/app_colors.dart';

/// Nút chuông thông báo realtime chuẩn UI/UX (vùng chạm >= 44x44dp, badge cam nổi bật).
class NotificationBellButton extends StatelessWidget {
  final Color iconColor;
  final Color backgroundColor;

  const NotificationBellButton({
    super.key,
    this.iconColor = AppColors.primaryLight,
    this.backgroundColor = Colors.white,
  });

  RealtimeNotificationService? get _service =>
      isDependencyRegistered<RealtimeNotificationService>()
          ? getIt<RealtimeNotificationService>()
          : null;

  @override
  Widget build(BuildContext context) {
    final service = _service;
    if (service == null) {
      return _buildButton(context, unread: 0, onTap: () => _openSheet(context));
    }

    return ValueListenableBuilder<int>(
      valueListenable: service.unreadCount,
      builder: (context, unread, _) {
        return _buildButton(
          context,
          unread: unread,
          onTap: () => _openSheet(context),
        );
      },
    );
  }

  Widget _buildButton(
    BuildContext context, {
    required int unread,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: 'Thông báo đơn hàng',
      child: Material(
        color: backgroundColor,
        shape: const CircleBorder(),
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.notifications_outlined, color: iconColor, size: 22),
                if (unread > 0)
                  Positioned(
                    right: 7,
                    top: 7,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentOrange,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      child: Text(
                        unread > 9 ? '9+' : '$unread',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSheet(BuildContext context) {
    final service = _service;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.mintSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.notifications_active_outlined,
                        color: AppColors.primaryLight,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Trung tâm Thông báo',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forestInk,
                        ),
                      ),
                    ),
                    if (service != null)
                      TextButton(
                        onPressed: service.markAllAsRead,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryLight,
                        ),
                        child: const Text(
                          'Đánh dấu đã đọc',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: AppColors.mintBorder),
                const SizedBox(height: 8),
                if (service == null)
                  _buildEmptyState()
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(sheetContext).size.height * 0.52,
                    ),
                    child: ValueListenableBuilder<List<AppNotificationItem>>(
                      valueListenable: service.notifications,
                      builder: (context, items, _) {
                        if (items.isEmpty) {
                          return _buildEmptyState();
                        }
                        return ListView.separated(
                          shrinkWrap: true,
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            return _NotificationTile(item: items[index]);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.mintSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 30,
              color: AppColors.primaryLight,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Chưa có thông báo mới',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.forestInk,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Cập nhật đơn hàng và ưu đãi cuối chợ sẽ hiện ngay tại đây.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotificationItem item;

  const _NotificationTile({required this.item});

  IconData _resolveIcon() {
    switch (item.type) {
      case 'order_new':
        return Icons.receipt_long_rounded;
      case 'order_status':
        return Icons.local_shipping_outlined;
      case 'deal':
        return Icons.local_offer_outlined;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Color _resolveAccent() {
    switch (item.type) {
      case 'order_new':
      case 'deal':
        return AppColors.accentOrange;
      default:
        return AppColors.primaryLight;
    }
  }

  String _formatRelativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final accent = _resolveAccent();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: item.isRead ? const Color(0xFFF8FAFC) : AppColors.mintSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.isRead ? const Color(0xFFE2E8F0) : AppColors.mintBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_resolveIcon(), color: accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forestInk,
                        ),
                      ),
                    ),
                    if (!item.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(left: 6),
                        decoration: const BoxDecoration(
                          color: AppColors.accentOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.body,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatRelativeTime(item.createdAt),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
