import 'package:flutter/material.dart';

import '../../../../core/theme.dart';
import '../../../../core/widgets.dart';
import '../../../bowl_builder/domain/bowl_models.dart';
import '../../../orders/domain/order_models.dart';
import '../../../orders/domain/order_rules.dart';
import '../../../orders/presentation/widgets/order_parts.dart';

/// Status color used by the card edge and the board columns.
Color kitchenStatusColor(OrderStatus status) => switch (status) {
  OrderStatus.placed => Palette.yolk,
  OrderStatus.preparing => Palette.chili,
  OrderStatus.ready => Palette.nori,
  OrderStatus.completed => Palette.line,
};

/// One order as a kitchen ticket, sized to be read at arm's length.
class KitchenOrderCard extends StatelessWidget {
  const KitchenOrderCard({
    super.key,
    required this.order,
    required this.onAdvance,
  });

  final Order order;
  final VoidCallback onAdvance;

  @override
  Widget build(BuildContext context) {
    final next = OrderStatusFlow.next(order.status);
    return Card(
      key: Key('kds-order-${order.id}'),
      margin: const EdgeInsets.only(bottom: Space.md),
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: kitchenStatusColor(order.status), width: 6),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(),
            const Divider(height: Space.lg),
            for (final entry in order.items) _item(context, entry),
            if (next != null) ...[
              const SizedBox(height: 12),
              _advanceButton(next),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Space.xs,
    children: [
      Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                order.displayId,
                style: ticketStyle.copyWith(fontSize: 19, letterSpacing: 0),
              ),
            ),
          ),
          const SizedBox(width: Space.sm),
          OrderStatusBadge(order),
        ],
      ),
      Text(
        '${formatOrderTime(order.createdAt)} · ${order.customerName} · '
        '${order.type.label} · ${order.totalPortions} porsi · '
        '${OrderEta.label(order.estimatedMinutes)}',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      if (order.type == OrderType.takeaway)
        Padding(
          padding: const EdgeInsets.only(top: Space.xs),
          child: order.arrived
              ? const StatusBadge(
                  'Pelanggan sudah tiba',
                  tone: BadgeTone.success,
                  icon: Icons.location_on_outlined,
                )
              : const StatusBadge(
                  'Menunggu kedatangan',
                  tone: BadgeTone.waiting,
                  icon: Icons.schedule,
                ),
        ),
    ],
  );

  Widget _item(BuildContext context, CartEntry entry) => Padding(
    padding: const EdgeInsets.only(bottom: Space.xs),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${entry.bowl.quantity}× '
          '${entry.bowl.ingredients.map((item) => item.name).join(' · ')}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (entry.bowl.note.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: Space.sm, bottom: Space.xs),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Palette.yolkWash,
              border: Border.all(color: Palette.yolk),
              borderRadius: BorderRadius.circular(Space.radiusSm),
            ),
            child: Text(
              'Catatan: ${entry.bowl.note}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Palette.onYolk,
              ),
            ),
          ),
      ],
    ),
  );

  Widget _advanceButton(OrderStatus next) {
    final (label, color) = switch (next) {
      OrderStatus.preparing => ('Mulai Siapkan', Palette.chili),
      OrderStatus.ready => ('Tandai Siap Diambil', Palette.ink),
      OrderStatus.completed => ('Selesaikan (Diambil)', Palette.nori),
      OrderStatus.placed => (next.label, Palette.ink),
    };
    return FilledButton(
      key: Key('kds-advance-${order.id}'),
      style: FilledButton.styleFrom(
        backgroundColor: color,
        minimumSize: const Size.fromHeight(56),
      ),
      onPressed: onAdvance,
      child: Text(label),
    );
  }
}
