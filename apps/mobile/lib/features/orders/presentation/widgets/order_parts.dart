import 'package:flutter/material.dart';

import '../../../../core/theme.dart';
import '../../../../core/widgets.dart';
import '../../../bowl_builder/domain/bowl_models.dart';
import '../../domain/order_models.dart';

/// Status badge of an order, with the same colors on every screen.
class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge(this.order, {super.key});

  final Order order;

  @override
  Widget build(BuildContext context) => order.cancelled
      ? const StatusBadge('Dibatalkan', tone: BadgeTone.muted)
      : StatusBadge(
          order.status.label,
          tone: switch (order.status) {
            OrderStatus.placed => BadgeTone.waiting,
            OrderStatus.preparing => BadgeTone.active,
            OrderStatus.ready || OrderStatus.completed => BadgeTone.success,
          },
        );
}

/// Ticket with every bowl, its note and price, and the total on the stub.
class OrderItemsTicket extends StatelessWidget {
  const OrderItemsTicket({
    super.key,
    required this.title,
    required this.count,
    required this.items,
    required this.footer,
    required this.total,
    this.totalKey,
  });

  final String title;
  final String count;
  final List<CartEntry> items;
  final Widget footer;
  final int total;
  final Key? totalKey;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return TicketCard(
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: text.titleLarge)),
              Text(
                count,
                style: ticketStyle.copyWith(
                  fontSize: 12,
                  color: Palette.inkSoft,
                ),
              ),
            ],
          ),
          const Divider(height: Space.lg),
          for (final (index, entry) in items.indexed) ...[
            if (index > 0) const SizedBox(height: 12),
            _item(text, entry),
          ],
        ],
      ),
      bottom: Row(
        children: [
          Expanded(child: footer),
          const SizedBox(width: Space.sm),
          Text(formatRupiah(total), key: totalKey, style: text.titleLarge),
        ],
      ),
    );
  }

  Widget _item(TextTheme text, CartEntry entry) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Space.md,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              '${entry.bowl.quantity}× '
              '${entry.bowl.ingredients.map((item) => item.name).join(' · ')}',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            if (entry.bowl.note.isNotEmpty)
              Text(
                'Catatan: ${entry.bowl.note}',
                style: text.bodySmall?.copyWith(color: Palette.inkSoft),
              ),
          ],
        ),
      ),
      Text(
        formatRupiah(entry.bowl.totalPrice),
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ],
  );
}
