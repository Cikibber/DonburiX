import 'package:flutter/material.dart';

import '../../../../core/theme.dart';
import '../../../../core/widgets.dart';
import '../../domain/order_models.dart';
import '../../domain/order_rules.dart';

/// Current status in large type, readable at a glance.
class OrderStatusHero extends StatelessWidget {
  const OrderStatusHero({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (tone, tag) = order.cancelled
        ? (BadgeTone.active, 'BATAL')
        : switch (order.status) {
            OrderStatus.placed => (BadgeTone.waiting, 'MENUNGGU'),
            OrderStatus.preparing => (BadgeTone.waiting, 'DIMASAK'),
            OrderStatus.ready => (BadgeTone.success, 'SIAP'),
            OrderStatus.completed => (BadgeTone.success, 'SELESAI'),
          };
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: tone.background,
        border: Border.all(color: tone.border),
        borderRadius: BorderRadius.circular(Space.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tags(tone, tag),
          const SizedBox(height: Space.sm),
          Text(
            order.cancelled ? 'Dibatalkan' : order.status.label,
            key: const Key('order-status'),
            style: text.headlineMedium?.copyWith(color: tone.foreground),
          ),
          if (order.cancelled)
            const Text(
              'Pesanan dibatalkan. Stok dikembalikan.',
              key: Key('order-cancelled-banner'),
            )
          else if (order.status != OrderStatus.completed)
            Text(
              'Estimasi saji ${OrderEta.label(order.estimatedMinutes)}',
              key: const Key('order-eta'),
              style: text.labelLarge?.copyWith(color: tone.foreground),
            ),
        ],
      ),
    );
  }

  Widget _tags(BadgeTone tone, String tag) {
    final mono = ticketStyle.copyWith(fontSize: 12, color: tone.foreground);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: tone.border),
            borderRadius: BorderRadius.circular(Space.radiusSm),
          ),
          child: Row(
            spacing: 4,
            children: [
              Icon(Icons.circle, size: 8, color: tone.border),
              Text(tag, style: mono),
            ],
          ),
        ),
        const Spacer(),
        Text(order.type.label, style: mono),
      ],
    );
  }
}

/// Four stages. Icon, weight and a tag mark the current one, not just color.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final current = order.cancelled ? -1 : order.status.index;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tahapan pesanan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            for (final status in OrderStatus.values) ...[
              _Stage(status: status, current: current),
              if (status != OrderStatus.values.last)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    key: Key('timeline-line-${status.name}'),
                    width: 2,
                    height: 12,
                    margin: const EdgeInsets.only(left: 19),
                    color: status.index < current ? Palette.nori : Palette.line,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({required this.status, required this.current});

  final OrderStatus status;
  final int current;

  @override
  Widget build(BuildContext context) {
    final isCurrent = status.index == current;
    final isDone = status.index < current;
    final icon = switch (status) {
      OrderStatus.placed => Icons.receipt_long,
      OrderStatus.preparing => Icons.soup_kitchen,
      OrderStatus.ready => Icons.shopping_bag,
      OrderStatus.completed => Icons.check_circle_outline,
    };
    final tone = isDone
        ? BadgeTone.success
        : isCurrent
        ? BadgeTone.waiting
        : null;
    return MergeSemantics(
      child: Row(
        spacing: 12,
        children: [
          IconTile(
            isDone ? Icons.check : icon,
            key: Key('timeline-${status.name}'),
            tone: tone,
            semanticLabel: isDone ? 'Sudah dilewati' : null,
          ),
          Expanded(
            child: Text(
              status.label,
              style: TextStyle(
                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                color: isCurrent || isDone ? Palette.ink : Palette.inkSoft,
              ),
            ),
          ),
          if (isCurrent)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.sm,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: Palette.yolkWash,
                borderRadius: BorderRadius.circular(Space.radiusSm),
              ),
              child: Text(
                'SAAT INI',
                style: ticketStyle.copyWith(
                  fontSize: 12,
                  color: Palette.onYolk,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact four-segment progress for the active order in the list.
class OrderProgressBar extends StatelessWidget {
  const OrderProgressBar({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        for (final stage in OrderStatus.values)
          Expanded(
            child: Column(
              spacing: 6,
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: stage.index <= status.index
                        ? Palette.yolk
                        : Palette.paperDeep,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    stage == OrderStatus.ready ? 'Siap' : stage.label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: stage == status ? Palette.ink : Palette.inkSoft,
                      fontWeight: stage == status
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
