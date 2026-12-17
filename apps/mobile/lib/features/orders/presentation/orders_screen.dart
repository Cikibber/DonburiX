import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/focus_ring.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../cart/presentation/cart_button.dart';
import '../../auth/state/session_provider.dart';
import '../../bowl_builder/domain/bowl_models.dart';
import '../../bowl_builder/state/bowl_providers.dart';
import '../domain/order_models.dart';
import '../domain/order_rules.dart';
import '../state/order_providers.dart';
import 'order_detail_screen.dart';
import 'widgets/order_parts.dart';
import 'widgets/order_progress.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  final _lookupController = TextEditingController();

  @override
  void dispose() {
    _lookupController.dispose();
    super.dispose();
  }

  Future<void> _lookup(String value) async {
    final order = await ref
        .read(bowlRepositoryProvider)
        .findByDisplayId(
          value,
          actorEmail: ref.read(sessionProvider)?.email ?? '',
        );
    if (!mounted) return;
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan tidak ditemukan. Periksa nomor pesanan.'),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => OrderDetailScreen(order: order),
        ),
      );
    }
    _lookupController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(orderListProvider);
    return Scaffold(
      appBar: customerAppBar(),
      body: orders.when(
        // Riverpod retries for ~40 s; show the error meanwhile, not a spinner.
        skipLoadingOnReload: true,
        loading: () => const Center(
          child: CircularProgressIndicator(key: Key('orders-loading')),
        ),
        error: (error, _) => MessageCard(
          icon: Icons.error_outline,
          isError: true,
          title: 'Pesanan belum dapat dimuat',
          description: error is OrderFailure
              ? error.message
              : 'Terjadi kendala. Silakan coba lagi.',
          actionLabel: 'Coba Lagi',
          onAction: () => ref.read(orderListProvider.notifier).refresh(),
        ),
        data: (items) => items.isEmpty
            ? const MessageCard(
                icon: Icons.receipt_long_outlined,
                title: 'Belum ada pesanan',
                description:
                    'Racik bowl, checkout, dan lacak statusnya di sini.',
              )
            : _buildList(context, items),
      ),
    );
  }

  Widget _buildList(BuildContext context, List<Order> items) {
    final text = Theme.of(context).textTheme;
    bool isActive(Order order) =>
        !order.cancelled && order.status != OrderStatus.completed;
    final active = items.where(isActive).toList();
    final past = items.where((order) => !isActive(order)).toList();
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pesanan', style: text.headlineMedium),
        const SizedBox(height: 12),
        TextField(
          key: const Key('order-lookup-input'),
          controller: _lookupController,
          textInputAction: TextInputAction.search,
          onSubmitted: _lookup,
          decoration: const InputDecoration(
            hintText: 'Cari nomor pesanan',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: Space.lg),
      ],
    );
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Space.page,
            Space.md,
            Space.page,
            0,
          ),
          sliver: SliverToBoxAdapter(child: header),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          sliver: SliverList.builder(
            itemCount: active.length,
            itemBuilder: (context, i) =>
                _ActiveOrder(order: active[i], onTap: () => _open(active[i])),
          ),
        ),
        if (past.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.sm, 0, 12),
            sliver: SliverToBoxAdapter(
              child: Text('Riwayat pesanan', style: text.titleLarge),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, 24),
          sliver: SliverList.builder(
            itemCount: past.length,
            itemBuilder: (context, i) =>
                _PastOrder(order: past[i], onTap: () => _open(past[i])),
          ),
        ),
      ],
    );
  }

  Future<void> _open(Order order) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => OrderDetailScreen(order: order),
    ),
  );
}

class _ActiveOrder extends StatelessWidget {
  const _ActiveOrder({required this.order, required this.onTap});

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    key: Key('order-${order.id}'),
    padding: const EdgeInsets.only(bottom: Space.md),
    child: FocusRing(
      builder: (onFocus) => InkWell(
        onTap: onTap,
        onFocusChange: onFocus,
        borderRadius: BorderRadius.circular(Space.radius),
        child: TicketCard(
          emphasized: true,
          top: Column(
            spacing: 12,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.displayId,
                      style: ticketStyle.copyWith(fontSize: 16),
                    ),
                  ),
                  OrderStatusBadge(order),
                ],
              ),
              OrderProgressBar(status: order.status),
            ],
          ),
          bottom: Row(
            children: [
              Expanded(
                child: Text(
                  '${order.customerName} · ${order.type.label} · '
                  '${order.totalPortions} porsi\n'
                  '${formatOrderTime(order.createdAt)}',
                  style: const TextStyle(color: Palette.inkSoft),
                ),
              ),
              Text(
                formatRupiah(order.totalPrice),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PastOrder extends StatelessWidget {
  const _PastOrder({required this.order, required this.onTap});

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    key: Key('order-${order.id}'),
    margin: const EdgeInsets.only(bottom: Space.sm),
    child: FocusRing(
      builder: (onFocus) => InkWell(
        onTap: onTap,
        onFocusChange: onFocus,
        borderRadius: BorderRadius.circular(Space.radius),
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(order.displayId, style: ticketStyle),
                    Text(
                      '${order.type.label} · ${order.totalPortions} porsi · '
                      '${formatOrderTime(order.createdAt)}',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Palette.inkSoft),
                    ),
                    Text(
                      formatRupiah(order.totalPrice),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              OrderStatusBadge(order),
            ],
          ),
        ),
      ),
    ),
  );
}
