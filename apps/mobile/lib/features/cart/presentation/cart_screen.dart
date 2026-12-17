import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../bowl_builder/domain/bowl_models.dart';
import '../../bowl_builder/presentation/widgets/food_photo.dart';
import '../../bowl_builder/state/bowl_providers.dart';
import '../../orders/domain/order_models.dart';
import '../../orders/presentation/checkout_screen.dart';
import '../../orders/presentation/order_success_screen.dart';
import '../../orders/state/order_providers.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final builder = ref.watch(bowlBuilderProvider);
    final notifier = ref.read(bowlBuilderProvider.notifier);
    return Scaffold(
      appBar: backAppBar(const Text('Keranjang Anda')),
      body: builder.cart.isEmpty
          ? MessageCard(
              icon: Icons.shopping_bag_outlined,
              title: 'Keranjang masih kosong',
              description:
                  'Racik bowl favorit Anda, lalu kelola jumlahnya di sini.',
              actionLabel: 'Racik Bowl',
              onAction: () {
                ref.read(homeTabProvider.notifier).select(HomeTab.builder);
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                Space.md,
                Space.page,
                Space.lg,
              ),
              children: [
                for (final entry in builder.cart)
                  _CartCard(
                    entry: entry,
                    // Di batas 1 dan 10 porsi tombol nonaktif.
                    onDecrease: entry.bowl.quantity <= 1
                        ? null
                        : () => notifier.updateCartQuantity(
                            entry.id,
                            entry.bowl.quantity - 1,
                          ),
                    onIncrease: entry.bowl.quantity >= 10
                        ? null
                        : () => notifier.updateCartQuantity(
                            entry.id,
                            entry.bowl.quantity + 1,
                          ),
                    onRemove: () => notifier.removeFromCart(entry.id),
                  ),
              ],
            ),
      bottomNavigationBar: builder.cart.isEmpty
          ? null
          : StickyBar(
              notice: builder.cartError == null
                  ? null
                  : Notice(
                      key: const Key('cart-error'),
                      message: builder.cartError!,
                      tone: NoticeTone.error,
                    ),
              label: 'Total keranjang',
              value: Text(
                formatRupiah(ref.watch(cartTotalProvider)),
                key: const Key('cart-total'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              action: FilledButton(
                key: const Key('checkout-button'),
                onPressed: () => _checkout(context),
                child: const Text('Lanjut ke Checkout'),
              ),
            ),
    );
  }

  Future<void> _checkout(BuildContext context) async {
    final order = await Navigator.of(context).push<Order>(
      MaterialPageRoute<Order>(builder: (context) => const CheckoutScreen()),
    );
    if (context.mounted && order != null) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (context) => OrderSuccessScreen(order: order),
        ),
      );
    }
  }
}

class _CartCard extends StatelessWidget {
  const _CartCard({
    required this.entry,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
  });

  final CartEntry entry;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback onRemove;

  /// Read with each button, so screen readers can tell the rows apart.
  String get _name =>
      entry.bowl.ingredients.map((item) => item.name).join(' · ');

  @override
  Widget build(BuildContext context) => Card(
    key: Key('cart-item-${entry.id}'),
    margin: const EdgeInsets.only(bottom: Space.md),
    child: Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        children: [
          _details(context),
          const Divider(height: Space.lg),
          _stepper(),
        ],
      ),
    ),
  );

  Widget _details(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      SizedBox.square(
        dimension: 80,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Space.radiusSm),
          child: BowlPhoto(entry.bowl.ingredients),
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.xs,
          children: [
            Text(_name, style: const TextStyle(fontWeight: FontWeight.w500)),
            if (entry.bowl.note.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(Space.sm),
                decoration: BoxDecoration(
                  color: Palette.paperDeep,
                  border: Border.all(color: Palette.line),
                  borderRadius: BorderRadius.circular(Space.radiusSm),
                ),
                child: Text(
                  entry.bowl.note,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            Text(
              formatRupiah(entry.bowl.totalPrice),
              key: Key('cart-subtotal-${entry.id}'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
      IconButton(
        key: Key('cart-remove-${entry.id}'),
        tooltip: 'Hapus $_name',
        style: squareIconStyle,
        onPressed: onRemove,
        icon: const Icon(Icons.delete_outline),
      ),
    ],
  );

  Widget _stepper() => Row(
    children: [
      Expanded(
        child: Text(
          '${entry.bowl.quantity} porsi',
          style: const TextStyle(color: Palette.inkSoft),
        ),
      ),
      IconButton(
        key: Key('cart-decrease-${entry.id}'),
        tooltip: 'Kurangi $_name',
        style: squareIconStyle,
        onPressed: onDecrease,
        icon: const Icon(Icons.remove),
      ),
      SizedBox(
        width: 48,
        child: Text(
          '${entry.bowl.quantity}',
          key: Key('cart-quantity-${entry.id}'),
          textAlign: TextAlign.center,
          style: ticketStyle,
        ),
      ),
      IconButton(
        key: Key('cart-increase-${entry.id}'),
        tooltip: 'Tambah $_name',
        style: squareIconStyle,
        onPressed: onIncrease,
        icon: const Icon(Icons.add),
      ),
    ],
  );
}
