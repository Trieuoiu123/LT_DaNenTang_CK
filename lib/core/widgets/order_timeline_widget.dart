import 'package:flutter/material.dart';
import '../../feature/buyer/order/domain/entities/order_entity.dart';

/// Widget dùng chung hiển thị hành trình đơn hàng theo trục dọc.
class OrderTimelineWidget extends StatelessWidget {
  final List<OrderTimelineEventEntity> events;
  final String title;

  const OrderTimelineWidget({
    super.key,
    required this.events,
    this.title = 'Hành trình đơn hàng',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF2F8000).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.timeline_rounded,
                  size: 20,
                  color: Color(0xFF2F8000),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: Color(0xFF202020),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (events.isEmpty)
            const Text(
              'Chưa có mốc hoạt động nào cho đơn hàng này.',
              style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            )
          else
            Column(
              children: List.generate(events.length, (index) {
                final event = events[index];
                final isLast = index == events.length - 1;
                final color = _colorForKind(event.kind);
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 28,
                        child: Column(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                                border: Border.all(color: color, width: 1.5),
                              ),
                              child: Icon(
                                _iconForKind(event.kind),
                                size: 13,
                                color: color,
                              ),
                            ),
                            if (!isLast)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  margin: const EdgeInsets.symmetric(vertical: 3),
                                  color: const Color(0xFFE5E7EB),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      event.title,
                                      style: TextStyle(
                                        fontWeight: isLast
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        fontSize: 14,
                                        color: const Color(0xFF1F2937),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      OrderTimelineBuilder.roleLabel(
                                        event.actorRole,
                                      ),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (event.timestamp != null) ...[
                                const SizedBox(height: 3),
                                Text(
                                  _formatTime(event.timestamp!),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                              if (event.note.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  event.note,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF4B5563),
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  static Color _colorForKind(String kind) {
    switch (kind) {
      case 'placed':
        return const Color(0xFF2563EB);
      case 'confirmed':
        return const Color(0xFF0891B2);
      case 'shipper_accepted':
      case 'picked_up':
      case 'shipping':
        return const Color(0xFFD97706);
      case 'delivered':
        return const Color(0xFF16A34A);
      case 'cancelled':
      case 'delivery_failed':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF6B7280);
    }
  }

  static IconData _iconForKind(String kind) {
    switch (kind) {
      case 'placed':
        return Icons.shopping_bag_outlined;
      case 'confirmed':
        return Icons.verified_outlined;
      case 'shipper_accepted':
        return Icons.delivery_dining;
      case 'picked_up':
        return Icons.inventory_2_outlined;
      case 'shipping':
        return Icons.local_shipping_outlined;
      case 'delivered':
        return Icons.check_circle_outline;
      case 'cancelled':
        return Icons.cancel_outlined;
      case 'delivery_failed':
        return Icons.report_problem_outlined;
      default:
        return Icons.circle_outlined;
    }
  }

  static String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final mo = local.month.toString().padLeft(2, '0');
    return '$hh:$mm $dd/$mo/${local.year}';
  }
}
