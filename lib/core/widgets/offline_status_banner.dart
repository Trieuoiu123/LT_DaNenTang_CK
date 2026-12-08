import 'package:flutter/material.dart';
import '../offline/sync_manager.dart';

/// Banner hiển thị trạng thái kết nối và tiến trình đồng bộ dữ liệu offline.
class OfflineStatusBanner extends StatelessWidget {
  final SyncManager syncManager;

  const OfflineStatusBanner({
    super.key,
    required this.syncManager,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<SyncSnapshot>(
      stream: syncManager.statusStream,
      initialData: syncManager.currentSnapshot,
      builder: (context, snapshot) {
        final data = snapshot.data ?? syncManager.currentSnapshot;
        final shouldShow = !data.isOnline ||
            data.status == SyncStateStatus.syncing ||
            data.pendingCount > 0;

        if (!shouldShow) {
          return const SizedBox.shrink();
        }

        final Color backgroundColor;
        final IconData icon;
        final String message;

        if (!data.isOnline) {
          backgroundColor = Colors.orange.shade800;
          icon = Icons.wifi_off_rounded;
          message = data.pendingCount > 0
              ? 'Đang ngoại tuyến • ${data.pendingCount} thay đổi chờ đồng bộ'
              : 'Đang ở chế độ ngoại tuyến';
        } else if (data.status == SyncStateStatus.syncing) {
          backgroundColor = Colors.blue.shade700;
          icon = Icons.sync_rounded;
          message = 'Đang đồng bộ ${data.pendingCount} thay đổi...';
        } else {
          backgroundColor = Colors.amber.shade800;
          icon = Icons.cloud_upload_outlined;
          message = '${data.pendingCount} thay đổi chưa đồng bộ';
        }

        return Material(
          color: backgroundColor,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  Icon(icon, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (data.isOnline &&
                      data.pendingCount > 0 &&
                      data.status != SyncStateStatus.syncing)
                    TextButton(
                      onPressed: () => syncManager.syncNow(),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 28),
                      ),
                      child: const Text('Đồng bộ'),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
