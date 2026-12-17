import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/focus_ring.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../bowl_builder/state/bowl_providers.dart';
import '../domain/order_models.dart';
import '../state/order_providers.dart';
import 'widgets/order_parts.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(checkoutFormProvider);
    final cart = ref.watch(bowlBuilderProvider).cart;
    final total = ref.watch(cartTotalProvider);
    final notifier = ref.read(checkoutFormProvider.notifier);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: backAppBar(const Text('Checkout')),
      // Not a lazy list: the form must validate fields that are off screen.
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Space.page,
          Space.md,
          Space.page,
          Space.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OrderItemsTicket(
              title: 'Ringkasan pesanan',
              count: '${cart.length} ITEM',
              items: cart,
              footer: const Text(
                'Total bayar (simulasi)',
                style: TextStyle(color: Palette.inkSoft),
              ),
              total: total,
              totalKey: const Key('checkout-total'),
            ),
            const SizedBox(height: Space.lg),
            Text('Nama pemesan', style: text.labelMedium),
            const SizedBox(height: Space.sm),
            Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: TextFormField(
                key: const Key('customer-name-input'),
                initialValue: form.customerName,
                enabled: !form.isSubmitting,
                decoration: const InputDecoration(
                  helperText: 'Dipakai staf dapur untuk memanggil pesanan',
                ),
                validator: validateCustomerName,
                onChanged: notifier.setCustomerName,
              ),
            ),
            const SizedBox(height: Space.lg),
            Text('Tipe pesanan', style: text.labelMedium),
            const SizedBox(height: Space.sm),
            Row(
              spacing: 12,
              children: [
                for (final type in OrderType.values)
                  Expanded(
                    child: _TypeCard(
                      key: Key('order-type-${type.name}'),
                      type: type,
                      selected: form.type == type,
                      onTap: form.isSubmitting
                          ? null
                          : () => notifier.setType(type),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Space.lg),
            const Notice(
              message: 'Simulasi pembayaran: tanpa transaksi bank riil.',
            ),
          ],
        ),
      ),
      bottomNavigationBar: StickyBar(
        notice: form.errorMessage == null
            ? null
            : Notice(
                key: const Key('checkout-error'),
                message: form.errorMessage!,
                tone: NoticeTone.error,
              ),
        action: FilledButton(
          key: const Key('checkout-submit'),
          onPressed: form.isSubmitting ? null : _submit,
          child: form.isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    key: Key('checkout-loading'),
                    strokeWidth: 2,
                    semanticsLabel: 'Membuat pesanan',
                  ),
                )
              : const Text('Buat Pesanan'),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      await Scrollable.ensureVisible(invalid.first.context, alignment: 0.5);
      return;
    }
    final order = await ref.read(checkoutFormProvider.notifier).submit();
    if (mounted && order != null) Navigator.of(context).pop(order);
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    super.key,
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final OrderType type;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(Space.radius);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: onTap != null,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? Palette.ink : Palette.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: FocusRing(
          builder: (onFocus) => InkWell(
            onTap: onTap,
            onFocusChange: onFocus,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.md,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(
                        type == OrderType.takeaway
                            ? Icons.takeout_dining
                            : Icons.restaurant,
                      ),
                      if (selected) const Icon(Icons.check_circle),
                    ],
                  ),
                  Text(
                    type.label,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
