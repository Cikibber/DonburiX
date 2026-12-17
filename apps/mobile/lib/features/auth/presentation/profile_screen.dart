import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../bowl_builder/state/bowl_providers.dart';
import '../../cart/presentation/cart_button.dart';
import '../../kitchen/state/kds_access.dart';
import '../../orders/state/order_providers.dart';
import '../domain/customer.dart';
import '../state/session_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customer = ref.watch(sessionProvider);
    final orderCount = ref.watch(orderListProvider).value?.length ?? 0;
    return Scaffold(
      appBar: customerAppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Space.page,
          Space.md,
          Space.page,
          Space.lg,
        ),
        children: [
          Text('Profil', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: Space.lg),
          _AccountCard(customer: customer, orderCount: orderCount),
          const SizedBox(height: Space.lg),
          const _LocationCard(),
          const SizedBox(height: Space.lg),
          OutlinedButton(
            key: const Key('logout-button'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.maybeOf(context);
              // Keranjang dan form milik akun lama tidak ikut terbawa.
              ref.invalidate(bowlBuilderProvider);
              ref.invalidate(checkoutFormProvider);
              ref.invalidate(homeTabProvider);
              ref.read(kdsAccessProvider.notifier).lock();
              try {
                await ref.read(sessionProvider.notifier).logout();
              } on Exception {
                messenger?.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Gagal keluar. Periksa koneksi lalu coba lagi.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.customer, required this.orderCount});

  final Customer? customer;
  final int orderCount;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = customer?.name ?? '-';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Row(
          spacing: Space.md,
          children: [
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 32,
                backgroundColor: Palette.paperDeep,
                child: Text(
                  name.characters.take(1).toString().toUpperCase(),
                  style: text.headlineSmall,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.xs,
                children: [
                  Text(name, style: text.titleLarge),
                  Text(
                    customer?.email ?? '-',
                    style: const TextStyle(color: Palette.inkSoft),
                  ),
                  StatusBadge(
                    '$orderCount pesanan tersimpan',
                    tone: BadgeTone.neutral,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const IconTile(Icons.location_on_outlined),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.xs,
              children: [
                Text(
                  'Izin lokasi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Text(
                  'Lokasi dipakai sekali saat Anda menekan "Saya Sudah Tiba" '
                  'agar dapur merakit bowl ketika Anda berada dalam 500 m.',
                  style: TextStyle(color: Palette.inkSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
