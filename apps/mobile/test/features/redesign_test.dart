/// Perilaku baru dari desain Stitch: stepper porsi, bilah aksi tetap,
/// filter dan kolom dapur, serta lembar restok.
library;

import 'package:donburix/app.dart';
import 'package:donburix/core/focus_ring.dart';
import 'package:donburix/features/bowl_builder/data/demo_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/domain/bowl_models.dart';
import 'package:donburix/features/bowl_builder/presentation/widgets/ingredient_card.dart';
import 'package:donburix/features/bowl_builder/state/bowl_providers.dart';
import 'package:donburix/features/orders/domain/order_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/bowl_builder_harness.dart';
import '../support/test_support.dart';

CheckoutDraft _draft(String name) => CheckoutDraft(
  customerName: name,
  customerEmail: testCustomer.email,
  type: OrderType.takeaway,
  items: [
    CartEntry(
      id: 'entry',
      bowl: BowlDraft(
        ingredients: demoIngredients.take(1).toList(),
        quantity: 1,
        note: 'Sambal dipisah',
      ),
    ),
  ],
);

Future<DemoBowlRepository> _openKitchen(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final repository = DemoBowlRepository();
  await tester.runAsync(() async {
    final first = await repository.createOrder(_draft('Raka'));
    await repository.createOrder(_draft('Sinta'));
    await repository.advanceStatus(first.id);
  });
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        signedIn,
        kdsUnlocked,
        bowlRepositoryProvider.overrideWithValue(repository),
      ],
      child: const DonburiXApp(),
    ),
  );
  await settleCatalog(tester);
  await tester.tap(find.text('Dapur'));
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('portion stepper moves by one and stops at 1 and 10', (
    tester,
  ) async {
    await load(tester, ControlledBowlRepository());
    final input = find.byKey(const Key('quantity-input'));
    final minus = find.byKey(const Key('quantity-decrease'));
    final plus = find.byKey(const Key('quantity-increase'));
    String value() => tester.widget<TextFormField>(input).controller!.text;
    await tester.ensureVisible(input);

    expect(tester.widget<IconButton>(minus).onPressed, isNull);
    await tester.tap(plus);
    await tester.pump();
    expect(value(), '2');

    await tester.enterText(input, '10');
    await tester.pump();
    expect(tester.widget<IconButton>(plus).onPressed, isNull);
    await tester.tap(minus);
    await tester.pump();
    expect(value(), '9');
  });

  testWidgets('a rejected field off screen is scrolled into view', (
    tester,
  ) async {
    await load(tester, ControlledBowlRepository());
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    final input = find.byKey(const Key('quantity-input'));
    await tester.ensureVisible(input);
    await tester.enterText(input, '0');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.ensureVisible(find.text('Racik bowl Anda'));
    await tester.pumpAndSettle();
    expect(input.hitTestable(), findsNothing);

    await tester.tap(find.byKey(const Key('submit-button')));
    await tester.pumpAndSettle();
    expect(input.hitTestable(), findsOneWidget);
  });

  testWidgets('kitchen filter shows only the chosen status', (tester) async {
    await _openKitchen(tester);
    expect(find.text('Semua 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('kds-filter-placed')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sinta'), findsOneWidget);
    expect(find.textContaining('Raka'), findsNothing);

    await tester.tap(find.byKey(const Key('kds-filter-ready')));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada pesanan aktif.'), findsOneWidget);
  });

  testWidgets('kitchen uses three columns on a tablet', (tester) async {
    await _openKitchen(tester, size: const Size(1180, 820));
    expect(find.byKey(const Key('kds-filter-all')), findsNothing);
    final placed = tester.getTopLeft(find.textContaining('Sinta'));
    final preparing = tester.getTopLeft(find.textContaining('Raka'));
    expect(preparing.dx, greaterThan(placed.dx + 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('restock sheet adds the chosen amount', (tester) async {
    final repository = await _openKitchen(tester);
    await tester.tap(find.byKey(const Key('kds-tab-stock')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('kds-stock-beef')));
    await tester.tap(find.text('Sapi yakiniku').hitTestable());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('restock-preset-25')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('restock-increase')));
    await tester.pump();
    expect(find.text('0 menjadi 26 porsi'), findsOneWidget);
    await tester.tap(find.byKey(const Key('restock-save')));
    await settleCatalog(tester);

    final stock = (await tester.runAsync(repository.loadIngredients))!;
    expect(stock.firstWhere((i) => i.id == 'beef').availableStock, 26);
  });

  testWidgets('closing the restock sheet changes nothing', (tester) async {
    final repository = await _openKitchen(tester);
    await tester.tap(find.byKey(const Key('kds-tab-stock')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('kds-stock-beef')));
    await tester.tap(find.text('Sapi yakiniku').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    final stock = (await tester.runAsync(repository.loadIngredients))!;
    expect(stock.firstWhere((i) => i.id == 'beef').availableStock, 0);
  });

  for (final tab in ['Racik', 'Pesanan', 'Dapur', 'Profil']) {
    testWidgets('$tab fits a 360 px phone with 1.5x text', (tester) async {
      await _openKitchen(tester, size: const Size(360, 740), textScale: 1.5);
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (tab != 'Dapur') return;
      await tester.tap(find.byKey(const Key('kds-tab-stock')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the form stays usable while a notice shows at 1.5x text', (
    tester,
  ) async {
    await _openKitchen(tester, size: const Size(360, 740), textScale: 1.5);
    await tester.tap(find.text('Racik').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(IngredientCard).first);
    await tester.tap(find.byType(IngredientCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('submit-button')));
    await settleCatalog(tester);

    expect(find.textContaining('berhasil ditambahkan'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(SingleChildScrollView).first).height,
      greaterThan(250),
    );
  });

  testWidgets('cart buttons name their bowl and back returns to Racik', (
    tester,
  ) async {
    await _openKitchen(tester);
    await tester.tap(find.text('Racik').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(IngredientCard).first);
    await tester.tap(find.byType(IngredientCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('submit-button')));
    await settleCatalog(tester);
    await tester.tap(find.byTooltip('Keranjang (1)'));
    await tester.pumpAndSettle();

    for (final action in ['Tambah', 'Kurangi', 'Hapus']) {
      expect(find.byTooltip('$action Nasi putih'), findsOneWidget);
    }
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('submit-button')), findsOneWidget);
  });

  testWidgets('a failed order list shows its error while retrying', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          signedIn,
          kdsUnlocked,
          bowlRepositoryProvider.overrideWithValue(
            DemoBowlRepository(scenario: 'orders-error'),
          ),
        ],
        child: const DonburiXApp(),
      ),
    );
    // No settling here: that would skip past every automatic retry.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Pesanan'));
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Pesanan belum dapat dimuat'), findsOneWidget);
    }
    await tester.tap(find.text('Dapur'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Antrean belum dapat dimuat'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('keyboard focus draws a ring on cards and buttons', (
    tester,
  ) async {
    await load(tester, ControlledBowlRepository());
    expect(find.byKey(focusRingKey), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab); // Keranjang
    await tester.pump();
    expect(find.byKey(focusRingKey), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab); // bahan pertama
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(IngredientCard).first,
        matching: find.byKey(focusRingKey),
      ),
      findsOneWidget,
    );
  });
}
