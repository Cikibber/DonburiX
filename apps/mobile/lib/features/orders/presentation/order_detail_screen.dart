import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../auth/state/session_provider.dart';
import '../../bowl_builder/state/bowl_providers.dart';
import '../domain/order_models.dart';
import '../domain/order_rules.dart';
import '../state/order_providers.dart';
import 'widgets/order_parts.dart';
import 'widgets/order_progress.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(orderStreamProvider(order.id)).value ?? order;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final actorEmail = ref.read(sessionProvider)?.email ?? '';

    void toast(String message) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }

    Future<void> arrive() async {
      try {
        final repository = ref.read(bowlRepositoryProvider);
        toast('Memeriksa lokasi Anda…');
        final location = await ref.read(customerLocationProvider)();
        await repository.markArrived(live.id, location, actorEmail: actorEmail);
        toast('Kedatangan terdeteksi. Dapur sudah diberi tahu.');
      } on OrderFailure catch (error) {
        toast(error.message);
      }
    }

    Future<void> cancel() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Batalkan pesanan?'),
          content: Text(
            'Pesanan ${live.displayId} akan dibatalkan dan tidak dapat '
            'dipulihkan.',
          ),
          actions: [
            TextButton(
              key: const Key('cancel-dismiss'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Tidak'),
            ),
            FilledButton(
              key: const Key('cancel-confirm'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Ya, batalkan'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      try {
        await ref
            .read(bowlRepositoryProvider)
            .cancelOrder(live.id, actorEmail: actorEmail);
        ref.invalidate(ingredientCatalogProvider);
        toast('Pesanan dibatalkan. Stok dikembalikan.');
      } on OrderFailure catch (error) {
        toast(error.message);
      }
    }

    return Scaffold(
      appBar: backAppBar(
        Text(live.displayId, style: ticketStyle.copyWith(fontSize: 16)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Space.page,
          Space.md,
          Space.page,
          Space.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.lg,
          children: [
            OrderStatusHero(order: live),
            OrderTimeline(order: live),
            if (!live.cancelled) ..._arrival(live, arrive),
            OrderItemsTicket(
              title: 'Isi pesanan',
              count: '${live.totalPortions} PORSI',
              items: live.items,
              footer: Text(
                '${live.customerName}\nDipesan ${formatOrderTime(live.createdAt)}',
                key: const Key('order-time'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Palette.inkSoft),
              ),
              total: live.totalPrice,
            ),
            if (OrderCancellation.canCancel(live))
              OutlinedButton(
                key: const Key('cancel-order-button'),
                onPressed: cancel,
                child: const Text('Batalkan Pesanan'),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _arrival(Order live, Future<void> Function() arrive) => [
    if (live.arrived)
      const Notice(
        key: Key('arrival-confirmed'),
        message: 'Kedatangan tercatat. Dapur sudah melihat Anda di antrean.',
        tone: NoticeTone.success,
      )
    else if (live.type == OrderType.takeaway &&
        live.status == OrderStatus.placed)
      Card(
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const Row(
                spacing: 12,
                children: [
                  IconTile(Icons.location_on_outlined),
                  Expanded(
                    child: Text(
                      'Tekan "Saya Sudah Tiba" saat Anda dalam radius 500 m.',
                    ),
                  ),
                ],
              ),
              _ArrivalButton(onArrive: arrive),
            ],
          ),
        ),
      ),
  ];
}

/// Nonaktif selama lokasi dibaca, agar ketukan ganda tidak memunculkan error
/// setelah kedatangan sudah tercatat.
class _ArrivalButton extends StatefulWidget {
  const _ArrivalButton({required this.onArrive});

  final Future<void> Function() onArrive;

  @override
  State<_ArrivalButton> createState() => _ArrivalButtonState();
}

class _ArrivalButtonState extends State<_ArrivalButton> {
  bool _busy = false;

  Future<void> _press() async {
    setState(() => _busy = true);
    try {
      await widget.onArrive();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton(
    key: const Key('arrival-button'),
    onPressed: _busy ? null : _press,
    child: Text(_busy ? 'Memeriksa lokasi…' : 'Saya Sudah Tiba'),
  );
}
