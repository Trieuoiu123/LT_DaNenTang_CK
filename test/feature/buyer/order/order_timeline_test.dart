import 'package:dngo/core/widgets/order_timeline_widget.dart';
import 'package:dngo/feature/buyer/order/domain/entities/order_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrderTimelineBuilder', () {
    test('tổng hợp tối thiểu các mốc cho đơn hàng cũ chưa có mảng timeline', () {
      final createdAt = DateTime(2026, 12, 9, 8, 30);
      final events = OrderTimelineBuilder.normalize(
        const [],
        currentStatus: 'dang_giao',
        createdAt: createdAt,
      );

      expect(events.length, 2);
      expect(events.first.kind, 'placed');
      expect(events.first.actorRole, 'buyer');
      expect(events.first.timestamp, createdAt);
      expect(events.last.kind, 'shipping');
      expect(events.last.actorRole, 'shipper');
    });

    test('sắp xếp đúng thứ tự thời gian tăng dần khi đã có timeline', () {
      final t1 = DateTime(2026, 12, 9, 8, 0);
      final t2 = DateTime(2026, 12, 9, 8, 15);
      final t3 = DateTime(2026, 12, 9, 8, 45);
      final raw = [
        OrderTimelineEventEntity(
          id: '3',
          kind: 'delivered',
          title: 'Đã giao hàng',
          status: 'da_giao',
          actorRole: 'shipper',
          timestamp: t3,
        ),
        OrderTimelineEventEntity(
          id: '1',
          kind: 'placed',
          title: 'Người mua đã đặt đơn',
          status: 'cho_xac_nhan',
          actorRole: 'buyer',
          timestamp: t1,
        ),
        OrderTimelineEventEntity(
          id: '2',
          kind: 'confirmed',
          title: 'Tiểu thương đã xác nhận',
          status: 'da_xac_nhan',
          actorRole: 'seller',
          timestamp: t2,
        ),
      ];

      final sorted = OrderTimelineBuilder.normalize(
        raw,
        currentStatus: 'da_giao',
      );
      expect(sorted.map((e) => e.id).toList(), ['1', '2', '3']);
    });

    test('ánh xạ roleLabel tiếng Việt chính xác', () {
      expect(OrderTimelineBuilder.roleLabel('buyer'), 'Người mua');
      expect(OrderTimelineBuilder.roleLabel('seller'), 'Tiểu thương');
      expect(OrderTimelineBuilder.roleLabel('shipper'), 'Shipper');
      expect(OrderTimelineBuilder.roleLabel('unknown'), 'Hệ thống');
    });
  });

  testWidgets('OrderTimelineWidget hiển thị các mốc sự kiện và badge vai trò',
      (tester) async {
    final events = [
      OrderTimelineEventEntity(
        id: 'e1',
        kind: 'placed',
        title: 'Người mua đã đặt đơn',
        status: 'cho_xac_nhan',
        actorRole: 'buyer',
        timestamp: DateTime(2026, 12, 9, 9, 10),
      ),
      OrderTimelineEventEntity(
        id: 'e2',
        kind: 'delivered',
        title: 'Đã giao hàng thành công',
        status: 'da_giao',
        actorRole: 'shipper',
        timestamp: DateTime(2026, 12, 9, 9, 45),
        note: 'Đã thu COD',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: OrderTimelineWidget(events: events),
          ),
        ),
      ),
    );

    expect(find.text('Hành trình đơn hàng'), findsOneWidget);
    expect(find.text('Người mua đã đặt đơn'), findsOneWidget);
    expect(find.text('Đã giao hàng thành công'), findsOneWidget);
    expect(find.text('Người mua'), findsOneWidget);
    expect(find.text('Shipper'), findsOneWidget);
    expect(find.text('Đã thu COD'), findsOneWidget);
  });
}
