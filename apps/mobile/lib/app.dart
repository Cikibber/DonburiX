import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/profile_screen.dart';
import 'features/auth/state/session_provider.dart';
import 'features/bowl_builder/presentation/bowl_builder_screen.dart';
import 'features/kitchen/presentation/kitchen_screen.dart';
import 'features/orders/presentation/orders_screen.dart';
import 'features/orders/state/order_providers.dart';

class DonburiXApp extends StatelessWidget {
  const DonburiXApp({super.key, this.environment});

  /// Nama lingkungan selain produksi, mis. `staging`. Ditampilkan sebagai pita
  /// di pojok agar penguji tidak tertukar dengan situs produksi.
  final String? environment;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DonburiX • Racik Bowl',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Di layar lebar (desktop) konten tetap selebar ponsel/tablet.
      builder: (context, child) {
        final app = ColoredBox(
          color: Palette.paper,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: child,
            ),
          ),
        );
        final env = environment;
        if (env == null) return app;
        return Banner(
          message: env.toUpperCase(),
          location: BannerLocation.topEnd,
          child: app,
        );
      },
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends ConsumerWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(sessionProvider) != null;
    return signedIn ? const _HomeShell() : const LoginScreen();
  }
}

class _HomeShell extends ConsumerWidget {
  const _HomeShell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showKitchen = ref.watch(showKitchenProvider);
    final selected = ref.watch(homeTabProvider);
    final tab = selected == HomeTab.kitchen && !showKitchen ? 0 : selected;
    // Nomor tab tetap walau Dapur disembunyikan; hanya posisinya yang bergeser.
    final tabs = [
      for (var i = 0; i < _destinations.length; i++)
        if (i != HomeTab.kitchen || showKitchen) i,
    ];
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: [
          const BowlBuilderScreen(),
          const OrdersScreen(),
          if (showKitchen) const KitchenScreen() else const SizedBox.shrink(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabs.indexOf(tab),
        onDestinationSelected: (position) =>
            ref.read(homeTabProvider.notifier).select(tabs[position]),
        destinations: [for (final i in tabs) _destinations[i]],
      ),
    );
  }

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.rice_bowl_outlined),
      selectedIcon: Icon(Icons.rice_bowl),
      label: 'Racik',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: 'Pesanan',
    ),
    NavigationDestination(
      icon: Icon(Icons.soup_kitchen_outlined),
      selectedIcon: Icon(Icons.soup_kitchen),
      label: 'Dapur',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: 'Profil',
    ),
  ];
}
