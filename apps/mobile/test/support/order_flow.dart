/// Langkah UI alur pemesanan (racik, keranjang, checkout) yang dipakai
/// ulang oleh beberapa file test.
library;

import 'package:donburix/app.dart';
import 'package:donburix/features/bowl_builder/data/demo_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/state/bowl_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bowl_builder_harness.dart';
import 'test_support.dart';

Future<void> mountDemo(
  WidgetTester tester, {
  String scenario = 'success',
}) async {
  tester.view.physicalSize = const Size(900, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        signedIn,
        bowlRepositoryProvider.overrideWithValue(
          DemoBowlRepository(scenario: scenario),
        ),
      ],
      child: const DonburiXApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> addBowlToCart(WidgetTester tester, {String quantity = '1'}) async {
  await selectBowl(tester);
  if (quantity != '1') {
    await tester.enterText(find.byKey(const Key('quantity-input')), quantity);
  }
  await submit(tester);
  await tester.pumpAndSettle();
}

Future<void> openCart(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('cart-button')));
  await tester.tap(find.byKey(const Key('cart-button')));
  await tester.pumpAndSettle();
}

Future<void> openCheckout(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('checkout-button')));
  await tester.pumpAndSettle();
}

Future<void> goOrdersTab(WidgetTester tester) async {
  await tester.tap(find.text('Pesanan'));
  await tester.pumpAndSettle();
}
