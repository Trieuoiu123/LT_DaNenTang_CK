import 'package:dngo/core/services/realtime_notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late RealtimeNotificationService service;

  setUp(() {
    service = RealtimeNotificationService();
  });

  tearDown(() {
    service.dispose();
  });

  group('RealtimeNotificationService', () {
    test('pushLocalNotification increments unreadCount and emits stream event',
        () async {
      final emitted = <AppNotificationItem>[];
      final sub = service.onNotificationStream.listen(emitted.add);

      service.pushLocalNotification(
        title: 'Ting ting! Đơn hàng mới #001234',
        body: 'Khách vừa đặt đơn mới.',
        type: 'order_new',
        orderId: 'ORD_001234',
        playSound: false,
      );
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(service.notifications.value, hasLength(1));
      expect(service.unreadCount.value, 1);
      expect(emitted, hasLength(1));
      expect(emitted.first.title, contains('001234'));

      service.markAllAsRead();
      expect(service.unreadCount.value, 0);
      expect(service.notifications.value.first.isRead, isTrue);
    });

    test('formatOrderStatusMessage maps statuses to readable Vietnamese copy',
        () {
      expect(
        RealtimeNotificationService.formatOrderStatusMessage(
          'ORD_12345678',
          'da_xac_nhan',
        ),
        contains('đã được tiểu thương xác nhận'),
      );
      expect(
        RealtimeNotificationService.formatOrderStatusMessage(
          'ORD_12345678',
          'dang_giao',
        ),
        contains('đang trên đường giao'),
      );
      expect(
        RealtimeNotificationService.formatOrderStatusMessage(
          'ORD_12345678',
          'da_giao',
        ),
        contains('đã giao thành công'),
      );
    });
  });
}
