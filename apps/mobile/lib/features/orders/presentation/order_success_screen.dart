import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../bowl_builder/domain/bowl_models.dart';
import '../domain/order_models.dart';
import '../state/order_providers.dart';

class OrderSuccessScreen extends ConsumerWidget {
  const OrderSuccessScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        shape: const Border(),
        title: const StampLabel('DONBURI X'),
        actions: [
          Text(
            'TIKET DAPUR',
            style: ticketStyle.copyWith(fontSize: 12, color: Palette.inkSoft),
          ),
          const SizedBox(width: Space.page),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.page),
          child: TicketCard(
            top: _confirmation(context),
            bottom: _stub(context),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.page,
            12,
            Space.page,
            Space.lg,
          ),
          child: FilledButton(
            key: const Key('order-success-track'),
            onPressed: () {
              ref.read(homeTabProvider.notifier).select(HomeTab.orders);
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('Lacak Pesanan'),
          ),
        ),
      ),
    );
  }

  Widget _confirmation(BuildContext context) => Column(
    children: [
      const SizedBox(height: Space.md),
      const CircleAvatar(
        radius: 33,
        backgroundColor: Palette.nori,
        child: CircleAvatar(
          radius: 32,
          backgroundColor: Palette.noriWash,
          child: Icon(Icons.check, size: 28, color: Palette.nori),
        ),
      ),
      const SizedBox(height: Space.md),
      Text('Pesanan dibuat', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: Space.xs),
      const Text(
        'Tiket Anda sudah masuk ke antrean dapur.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Palette.inkSoft),
      ),
    ],
  );

  Widget _stub(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Palette.paperDeep,
            border: Border.all(color: Palette.line),
            borderRadius: BorderRadius.circular(Space.radiusSm),
          ),
          child: Column(
            children: [
              Text(
                'NOMOR PESANAN',
                style: text.bodySmall?.copyWith(color: Palette.inkSoft),
              ),
              const SizedBox(height: Space.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  order.displayId,
                  key: const Key('order-success'),
                  style: ticketStyle.copyWith(fontSize: 20),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '${order.customerName} · ${order.type.label} · ${formatRupiah(order.totalPrice)}',
          textAlign: TextAlign.center,
          style: text.labelLarge,
        ),
        const SizedBox(height: Space.sm),
      ],
    );
  }
}
