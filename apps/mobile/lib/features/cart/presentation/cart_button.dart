import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../bowl_builder/state/bowl_providers.dart';
import 'cart_screen.dart';

/// App bar of the customer tabs: wordmark left, cart right.
AppBar customerAppBar() => AppBar(
  title: const StampLabel('DONBURI X'),
  actions: const [
    CartButton(),
    SizedBox(width: Space.page),
  ],
);

class CartButton extends ConsumerWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(cartItemCountProvider);
    return Badge(
      isLabelVisible: count > 0,
      backgroundColor: Palette.ink,
      textColor: Colors.white,
      textStyle: ticketStyle.copyWith(fontSize: 12, letterSpacing: 0),
      largeSize: 20,
      offset: const Offset(4, -4),
      label: ExcludeSemantics(child: Text('$count')),
      child: IconButton(
        key: const Key('cart-button'),
        tooltip: 'Keranjang ($count)',
        style: squareIconStyle,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (context) => const CartScreen()),
        ),
        icon: const Icon(Icons.shopping_bag_outlined),
      ),
    );
  }
}
