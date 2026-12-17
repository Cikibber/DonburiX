import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bowl_builder/domain/bowl_models.dart';
import '../../bowl_builder/state/bowl_providers.dart';
import '../../orders/domain/order_models.dart';
import '../../orders/state/order_providers.dart';
import '../state/kds_access.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../auth/state/session_provider.dart';
import 'widgets/queue_view.dart';
import 'widgets/stock_view.dart';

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
      appBar: AppBar(title: const StampLabel('DAPUR')),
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
      appBar: AppBar(title: const StampLabel('DAPUR')),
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

class _KitchenBoard extends ConsumerStatefulWidget {
  const _KitchenBoard({this.lockable = true});

  /// PIN mode can be locked again; staff accounts stay signed in.
  final bool lockable;

  @override
  ConsumerState<_KitchenBoard> createState() => _KitchenBoardState();
}

class _KitchenBoardState extends ConsumerState<_KitchenBoard> {
  /// Width from which the queue shows one column per status.
  static const _wideBreakpoint = 900.0;

  bool _showStock = false;

  Future<void> _run(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await action();
    } on OrderFailure catch (error) {
      messenger?.showSnackBar(SnackBar(content: Text(error.message)));
    } on BowlFailure catch (error) {
      messenger?.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= _wideBreakpoint;
      return Scaffold(
        appBar: AppBar(
          title: const StampLabel('DAPUR'),
          actions: [
            if (wide)
              SizedBox(width: 256, child: _segments())
            else
              Text(
                'DONBURI X',
                style: ticketStyle.copyWith(
                  fontSize: 12,
                  color: Palette.inkSoft,
                ),
              ),
            if (widget.lockable) ...[
              const SizedBox(width: 12),
              IconButton(
                key: const Key('kds-lock'),
                tooltip: 'Kunci layar dapur',
                style: squareIconStyle,
                onPressed: () => ref.read(kdsAccessProvider.notifier).lock(),
                icon: const Icon(Icons.lock_outline),
              ),
            ],
            const SizedBox(width: Space.page),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!wide)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.page,
                  Space.md,
                  Space.page,
                  Space.md,
                ),
                child: _segments(),
              ),
            Expanded(child: _showStock ? _stock() : _queue(wide)),
          ],
        ),
      );
    },
  );

  Widget _segments() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Palette.paperDeep,
      border: Border.all(color: Palette.line),
      borderRadius: BorderRadius.circular(Space.radius),
    ),
    child: Row(
      children: [
        _segment('Antrean', 'kds-tab-queue', stock: false),
        _segment('Stok', 'kds-tab-stock', stock: true),
      ],
    ),
  );

  Widget _segment(String label, String key, {required bool stock}) {
    final selected = _showStock == stock;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: TextButton(
          key: Key(key),
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            backgroundColor: selected ? Palette.ink : Colors.transparent,
            foregroundColor: selected ? Colors.white : Palette.inkSoft,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => setState(() => _showStock = stock),
          child: Text(label),
        ),
      ),
    );
  }

  Widget _queue(bool wide) => ref
      .watch(kitchenOrdersProvider)
      .when(
        // Riverpod retries for ~40 s; show the error meanwhile, not a spinner.
        skipLoadingOnReload: true,
        loading: () => const Center(
          child: CircularProgressIndicator(key: Key('kds-loading')),
        ),
        error: (error, _) => MessageCard(
          icon: Icons.error_outline,
          isError: true,
          title: 'Antrean belum dapat dimuat',
          description: error is OrderFailure ? error.message : null,
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(kitchenOrdersProvider),
        ),
        data: (items) => QueueView(
          wide: wide,
          // Antrean FIFO: pesanan paling lama di atas.
          orders: items.reversed
              .where(
                (order) =>
                    !order.cancelled && order.status != OrderStatus.completed,
              )
              .toList(),
          onAdvance: (order) => _run(
            () => ref.read(bowlRepositoryProvider).advanceStatus(order.id),
          ),
        ),
      );

  Widget _stock() => ref
      .watch(ingredientCatalogProvider)
      .when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => MessageCard(
          icon: Icons.error_outline,
          isError: true,
          title: 'Stok belum dapat dimuat',
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(ingredientCatalogProvider),
        ),
        data: (ingredients) => StockView(
          ingredients: ingredients,
          onRestock: (item, amount) => _run(() async {
            await ref.read(bowlRepositoryProvider).restock(item.id, amount);
            if (mounted) ref.invalidate(ingredientCatalogProvider);
          }),
        ),
      );
}
