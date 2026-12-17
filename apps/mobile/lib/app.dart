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

  /// Nama lingkungan selain produksi, mis. `staging`. Ditampilkan sebagai label
  /// di tepi atas agar penguji tidak tertukar dengan situs produksi.
  final String? environment;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DonburiX • Racik Bowl',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) {
        final app = _WidthLimit(child: child);
        final env = environment;
        if (env == null) return app;
        return Stack(
          fit: StackFit.expand,
          children: [app, _EnvironmentTag(env.toUpperCase())],
        );
      },
      home: const _AuthGate(),
    );
  }
}

/// Label kecil di tengah atas: di pojok, pita menutupi keranjang atau tab.
class _EnvironmentTag extends StatelessWidget {
  const _EnvironmentTag(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Container(
          key: const Key('environment-tag'),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          decoration: const BoxDecoration(
            color: Palette.chili,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(6)),
          ),
          child: Text(
            name,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Di layar lebar konten pelanggan tetap selebar ponsel/tablet. Hanya layar
/// dapur yang boleh lebih lebar, untuk papan tiga kolom di tablet.
class _WidthLimit extends ConsumerWidget {
  const _WidthLimit({required this.child});

  static const _customer = 720.0;
  static const _kitchen = 1280.0;

  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kitchenOpen =
        ref.watch(sessionProvider) != null &&
        ref.watch(homeTabProvider) == HomeTab.kitchen &&
        ref.watch(showKitchenProvider);
    return ColoredBox(
      color: Palette.paper,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: kitchenOpen ? _kitchen : _customer,
          ),
          child: child,
        ),
      ),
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
      bottomNavigationBar: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Palette.line)),
        ),
        child: NavigationBar(
          selectedIndex: tabs.indexOf(tab),
          onDestinationSelected: (position) =>
              ref.read(homeTabProvider.notifier).select(tabs[position]),
          destinations: [for (final i in tabs) _destinations[i]],
        ),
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
