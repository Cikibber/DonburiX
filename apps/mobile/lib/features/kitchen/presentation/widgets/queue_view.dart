import 'package:flutter/material.dart';

import '../../../../core/theme.dart';
import '../../../../core/widgets.dart';
import '../../../orders/domain/order_models.dart';
import 'kitchen_order_card.dart';

const _activeStatuses = [
  OrderStatus.placed,
  OrderStatus.preparing,
  OrderStatus.ready,
];

/// Active orders, oldest first: a filtered list on phones, one column per
/// status on tablets.
class QueueView extends StatefulWidget {
  const QueueView({
    super.key,
    required this.orders,
    required this.wide,
    required this.onAdvance,
  });

  final List<Order> orders;
  final bool wide;
  final ValueChanged<Order> onAdvance;

  @override
  State<QueueView> createState() => _QueueViewState();
}

class _QueueViewState extends State<QueueView> {
  OrderStatus? _filter;

  List<Order> _with(OrderStatus status) =>
      widget.orders.where((order) => order.status == status).toList();

  Widget _card(Order order) =>
      KitchenOrderCard(order: order, onAdvance: () => widget.onAdvance(order));

  @override
  Widget build(BuildContext context) {
    if (widget.wide) return _columns(context);
    final filter = _filter;
    final shown = filter == null ? widget.orders : _with(filter);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              _chip('Semua', null, widget.orders.length),
              for (final status in _activeStatuses)
                _chip(status.label, status, _with(status).length),
            ],
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? const MessageCard(
                  icon: Icons.receipt_long_outlined,
                  title: 'Tidak ada pesanan aktif.',
                )
              : ListView(
                  padding: const EdgeInsets.all(Space.page),
                  children: [for (final order in shown) _card(order)],
                ),
        ),
      ],
    );
  }

  Widget _chip(String label, OrderStatus? status, int count) {
    final selected = _filter == status;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        key: Key('kds-filter-${status?.name ?? 'all'}'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          backgroundColor: selected ? Palette.ink : Colors.white,
          foregroundColor: selected ? Colors.white : Palette.ink,
          textStyle: Theme.of(context).textTheme.labelMedium,
        ),
        onPressed: () => setState(() => _filter = status),
        child: Text('$label $count'),
      ),
    );
  }

  Widget _columns(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(Space.lg),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.md,
      children: [
        for (final status in _activeStatuses)
          Expanded(child: _column(context, status, _with(status))),
      ],
    ),
  );

  Widget _column(BuildContext context, OrderStatus status, List<Order> orders) {
    final color = kitchenStatusColor(status);
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, 0),
      decoration: BoxDecoration(
        color: Palette.paperDeep,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(Space.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: Space.sm,
            children: [
              Icon(Icons.circle, size: 12, color: color),
              Expanded(
                child: Text(
                  status.label,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              StatusBadge(
                '${orders.length}',
                tone: BadgeTone(Colors.white, Palette.ink, color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (orders.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: Space.md),
              child: Text(
                'Tidak ada pesanan.',
                style: TextStyle(color: Palette.inkSoft),
              ),
            ),
          for (final order in orders) _card(order),
        ],
      ),
    );
  }
}
