import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bowl_builder/domain/bowl_models.dart';
import '../../bowl_builder/state/bowl_providers.dart';
import '../../orders/domain/order_models.dart';
import '../../orders/domain/order_rules.dart';
import '../../orders/state/order_providers.dart';
import '../state/kds_access.dart';
import '../../../core/theme.dart';
import '../../auth/state/session_provider.dart';

/// Kitchen Display System: antrean aktif dan stok bahan untuk staf dapur.
class KitchenScreen extends ConsumerWidget {
  const KitchenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authGatewayProvider) == null) {
      return ref.watch(kdsAccessProvider).unlocked
          ? const _KitchenBoard()
          : const _KdsGate();
    }
    // Firebase: staff = Google account listed in admins/{uid}; the rules
    // enforce the same list, this only hides the screen.
    return ref
        .watch(isStaffProvider)
        .when(
          loading: () => const _KdsMessage(
            key: Key('kds-checking'),
            message: 'Memeriksa akses staf…',
            loading: true,
          ),
          error: (_, _) => _KdsMessage(
            message: 'Akses staf belum dapat diperiksa. Periksa koneksi.',
            tone: NoticeTone.error,
            onRetry: () => ref.invalidate(isStaffProvider),
          ),
          data: (staff) => staff
              ? const _KitchenBoard(lockable: false)
              : const _KdsMessage(
                  key: Key('kds-denied'),
                  message:
                      'Layar dapur khusus staf. Minta pemilik toko '
                      'menambahkan akun Google Anda sebagai staf.',
                  tone: NoticeTone.waiting,
                  icon: Icons.lock_outline,
                ),
        );
  }
}

class _KdsMessage extends StatelessWidget {
  const _KdsMessage({
    super.key,
    required this.message,
    this.tone = NoticeTone.info,
    this.icon,
    this.loading = false,
    this.onRetry,
  });

  final String message;
  final NoticeTone tone;
  final IconData? icon;
  final bool loading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DAPUR')),
      body: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          if (loading) const LinearProgressIndicator(),
          if (loading) const SizedBox(height: Space.md),
          Notice(message: message, tone: tone, icon: icon),
          if (onRetry != null) ...[
            const SizedBox(height: Space.md),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba Lagi')),
          ],
        ],
      ),
    );
  }
}

class _KdsGate extends ConsumerStatefulWidget {
  const _KdsGate();

  @override
  ConsumerState<_KdsGate> createState() => _KdsGateState();
}

class _KdsGateState extends ConsumerState<_KdsGate> {
  final _pin = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _submit() {
    final error = ref.read(kdsAccessProvider.notifier).unlock(_pin.text);
    _pin.clear();
    setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DAPUR')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          const Text('Layar ini khusus staf dapur. Masukkan PIN staf.'),
          const SizedBox(height: 16),
          TextField(
            key: const Key('kds-pin'),
            controller: _pin,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 12,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'PIN staf',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('kds-unlock'),
            onPressed: _submit,
            child: const Text('Buka Layar Dapur'),
          ),
        ],
      ),
    );
  }
}

class _KitchenBoard extends ConsumerWidget {
  const _KitchenBoard({this.lockable = true});

  /// PIN mode can be locked again; staff accounts stay signed in.
  final bool lockable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(kitchenOrdersProvider);
    final catalog = ref.watch(ingredientCatalogProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);

    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
      } on OrderFailure catch (error) {
        messenger?.showSnackBar(SnackBar(content: Text(error.message)));
      } on BowlFailure catch (error) {
        messenger?.showSnackBar(SnackBar(content: Text(error.message)));
      }
    }

    final repository = ref.read(bowlRepositoryProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('DAPUR'),
        actions: [
          if (lockable)
            IconButton(
              key: const Key('kds-lock'),
              tooltip: 'Kunci layar dapur',
              onPressed: () => ref.read(kdsAccessProvider.notifier).lock(),
              icon: const Icon(Icons.lock_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Space.md,
          Space.sm,
          Space.md,
          Space.xl,
        ),
        children: [
          _heading(context, 'Antrean aktif'),
          ...orders.when(
            loading: () => const [
              Center(child: CircularProgressIndicator(key: Key('kds-loading'))),
            ],
            error: (error, _) => [
              Notice(
                message: error is OrderFailure
                    ? error.message
                    : 'Antrean belum dapat dimuat.',
                tone: NoticeTone.error,
              ),
              TextButton(
                onPressed: () => ref.invalidate(kitchenOrdersProvider),
                child: const Text('Coba Lagi'),
              ),
            ],
            data: (items) {
              // Antrean FIFO: pesanan paling lama di atas.
              final active = items.reversed
                  .where(
                    (order) =>
                        !order.cancelled &&
                        order.status != OrderStatus.completed,
                  )
                  .toList();
              if (active.isEmpty) {
                return const [
                  Notice(
                    message: 'Tidak ada pesanan aktif.',
                    icon: Icons.check,
                  ),
                ];
              }
              return [
                for (final order in active)
                  _KitchenOrderCard(
                    order: order,
                    onAdvance: () =>
                        run(() => repository.advanceStatus(order.id)),
                  ),
              ];
            },
          ),
          const SizedBox(height: Space.lg),
          _heading(context, 'Stok bahan'),
          ...catalog.when(
            loading: () => const [LinearProgressIndicator()],
            error: (_, _) => const [
              Notice(
                message: 'Stok belum dapat dimuat.',
                tone: NoticeTone.error,
              ),
            ],
            data: (ingredients) => [
              for (final item in ingredients)
                _StockRow(
                  item: item,
                  onRestock: () => run(() async {
                    await repository.restock(item.id, 5);
                    ref.invalidate(ingredientCatalogProvider);
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(bottom: Space.sm, top: Space.sm),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        letterSpacing: 1.5,
        fontWeight: FontWeight.w800,
        color: Palette.inkSoft,
      ),
    ),
  );
}

class _StockRow extends StatelessWidget {
  const _StockRow({required this.item, required this.onRestock});

  final Ingredient item;
  final VoidCallback onRestock;

  @override
  Widget build(BuildContext context) {
    final low = item.availableStock <= 5;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  item.category.label,
                  style: const TextStyle(fontSize: 12, color: Palette.inkSoft),
                ),
              ],
            ),
          ),
          Text(
            item.availableStock == 0 ? 'Habis' : '${item.availableStock} porsi',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: low ? Palette.chili : Palette.ink,
            ),
          ),
          const SizedBox(width: Space.md),
          OutlinedButton(
            key: Key('kds-restock-${item.id}'),
            onPressed: onRestock,
            child: const Text('+5'),
          ),
        ],
      ),
    );
  }
}

class _KitchenOrderCard extends StatelessWidget {
  const _KitchenOrderCard({required this.order, required this.onAdvance});

  final Order order;
  final VoidCallback onAdvance;

  static Color _stripe(OrderStatus status) => switch (status) {
    OrderStatus.placed => Palette.yolk,
    OrderStatus.preparing => Palette.chili,
    OrderStatus.ready => Palette.nori,
    OrderStatus.completed => Palette.line,
  };

  @override
  Widget build(BuildContext context) {
    final next = OrderStatusFlow.next(order.status);
    final waitingPickup = order.type == OrderType.takeaway;
    return Card(
      key: Key('kds-order-${order.id}'),
      margin: const EdgeInsets.only(bottom: Space.md),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: _stripe(order.status)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(Space.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.displayId,
                            style: ticketStyle.copyWith(fontSize: 15),
                          ),
                        ),
                        Text(
                          order.status.label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      '${order.customerName} · ${order.type.label} · '
                      '${order.totalPortions} porsi · ${OrderEta.label(order.estimatedMinutes)}\n'
                      'Dipesan ${formatOrderTime(order.createdAt)}',
                      style: const TextStyle(
                        color: Palette.inkSoft,
                        fontSize: 13,
                      ),
                    ),
                    if (waitingPickup) ...[
                      const SizedBox(height: Space.sm),
                      _ArrivalBadge(arrived: order.arrived),
                    ],
                    const SizedBox(height: Space.sm),
                    for (final entry in order.items)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.xs),
                        child: Text(
                          '${entry.bowl.quantity}× ${entry.bowl.ingredients.map((item) => item.name).join(' · ')}'
                          '${entry.bowl.note.isEmpty ? '' : '\nCatatan: ${entry.bowl.note}'}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    if (next != null) ...[
                      const SizedBox(height: Space.md),
                      FilledButton(
                        key: Key('kds-advance-${order.id}'),
                        onPressed: onAdvance,
                        child: Text(switch (next) {
                          OrderStatus.preparing => 'Mulai Siapkan',
                          OrderStatus.ready => 'Tandai Siap Diambil',
                          OrderStatus.completed => 'Selesaikan (Diambil)',
                          OrderStatus.placed => next.label,
                        }),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArrivalBadge extends StatelessWidget {
  const _ArrivalBadge({required this.arrived});

  final bool arrived;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: arrived ? Palette.nori : Palette.yolkWash,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            arrived ? Icons.near_me : Icons.schedule,
            size: 14,
            color: arrived ? Colors.white : Palette.ink,
          ),
          const SizedBox(width: 6),
          Text(
            arrived ? 'Pelanggan sudah tiba' : 'Menunggu kedatangan',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: arrived ? Colors.white : Palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}
