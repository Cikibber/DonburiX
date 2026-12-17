/// Repository terkontrol dan langkah UI Bowl Builder yang dipakai ulang
/// oleh beberapa file test.
library;

import 'dart:async';
import 'package:donburix/app.dart';
import 'package:donburix/features/bowl_builder/data/demo_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/domain/bowl_models.dart';
import 'package:donburix/features/bowl_builder/domain/bowl_repository.dart';
import 'package:donburix/features/bowl_builder/presentation/widgets/ingredient_card.dart';
import 'package:donburix/features/bowl_builder/state/bowl_providers.dart';
import 'package:donburix/features/orders/domain/geofence.dart';
import 'package:donburix/features/orders/domain/order_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

class ControlledBowlRepository implements BowlRepository {
  @override
  Stream<void> get stockChanges => const Stream.empty();

  final loading = Completer<List<Ingredient>>();
  var submission = Completer<CartEntry>();
  int loadCount = 0;
  int submitCount = 0;
  BowlDraft? receivedDraft;

  @override
  Future<List<Ingredient>> loadIngredients() {
    loadCount++;
    return loadCount == 1 ? loading.future : Future.value(demoIngredients);
  }

  @override
  Future<CartEntry> addToCart(BowlDraft draft) {
    submitCount++;
    receivedDraft = draft;
    return submission.future;
  }

  @override
  Future<Order> createOrder(CheckoutDraft draft) {
    throw UnimplementedError('Controlled repository tidak dipakai untuk order');
  }

  @override
  Future<Order?> findByDisplayId(String displayId, {String? actorEmail}) =>
      Future.value(null);

  @override
  Stream<Order> watchOrder(String orderId) => const Stream.empty();

  @override
  Future<Order> advanceStatus(String orderId) {
    throw UnimplementedError('Controlled repository tidak dipakai untuk order');
  }

  @override
  Future<Order> cancelOrder(String orderId, {String? actorEmail}) {
    throw UnimplementedError('Controlled repository tidak dipakai untuk order');
  }

  @override
  Future<List<Order>> latestOrders() => Future.value(const []);

  @override
  Stream<List<Order>> watchOrders() => Stream.value(const []);

  @override
  Future<Order> markArrived(
    String orderId,
    GeoPoint location, {
    String? actorEmail,
  }) {
    throw UnimplementedError('Controlled repository tidak dipakai untuk order');
  }

  @override
  Future<void> restock(String ingredientId, int amount) async {}
}

Future<void> mount(
  WidgetTester tester,
  ControlledBowlRepository repository,
) async {
  tester.view.physicalSize = const Size(900, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        signedIn,
        bowlRepositoryProvider.overrideWithValue(repository),
      ],
      child: const DonburiXApp(),
    ),
  );
}

Future<void> load(
  WidgetTester tester,
  ControlledBowlRepository repository,
) async {
  await mount(tester, repository);
  repository.loading.complete(demoIngredients);
  await tester.pumpAndSettle();
}

Future<void> selectBowl(WidgetTester tester) async {
  for (final id in ['rice', 'chicken', 'teriyaki', 'egg']) {
    final finder = find.byKey(Key('ingredient-$id'));
    // Choices stay selected after a bowl is added; tapping again clears them.
    if (tester.widget<IngredientCard>(finder).selected) continue;
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pump();
  }
}

Future<void> submit(WidgetTester tester) async {
  final button = find.byKey(const Key('submit-button'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
}

@visibleForTesting
CartEntry cartEntryForTest(BowlDraft draft, {String id = 'local-1'}) {
  return CartEntry(id: id, bowl: draft);
}

@visibleForTesting
Completer<CartEntry> newSubmissionForTest() => Completer<CartEntry>();
