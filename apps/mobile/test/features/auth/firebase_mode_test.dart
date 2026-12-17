import 'dart:async';

import 'package:donburix/app.dart';
import 'package:donburix/features/auth/domain/auth_gateway.dart';
import 'package:donburix/features/auth/domain/customer.dart';
import 'package:donburix/features/auth/state/session_provider.dart';
import 'package:donburix/features/bowl_builder/data/demo_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/state/bowl_providers.dart';
import 'package:donburix/features/kitchen/presentation/kitchen_screen.dart';
import 'package:donburix/features/kitchen/presentation/widgets/queue_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_support.dart';

/// Stands in for Firebase Auth: same contract, no network.
class _FakeGateway implements AuthGateway {
  _FakeGateway({this.staff = false, this.failWith});

  final bool staff;
  final String? failWith;
  final _changes = StreamController<Customer?>.broadcast();
  Customer? _current;
  int signInCalls = 0;
  bool staffCheckFails = false;

  @override
  Customer? get current => _current;

  @override
  Stream<Customer?> get changes => _changes.stream;

  @override
  Future<void> signInWithGoogle() async {
    signInCalls++;
    if (failWith != null) throw AuthFailure(failWith!);
    _current = const Customer(name: 'Sari', email: 'sari@gmail.com');
    _changes.add(_current);
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _changes.add(null);
  }

  @override
  Future<bool> isStaff() async {
    if (staffCheckFails) throw Exception('offline');
    return staff && _current != null;
  }
}

Future<void> _mount(WidgetTester tester, _FakeGateway gateway) async {
  tester.view.physicalSize = const Size(900, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authGatewayProvider.overrideWithValue(gateway),
        bowlRepositoryProvider.overrideWithValue(DemoBowlRepository()),
      ],
      child: const DonburiXApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openKitchen(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('login-google')));
  await settleCatalog(tester);
  await tester.tap(find.text('Dapur'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Firebase mode shows Google sign-in, not the demo form', (
    tester,
  ) async {
    await _mount(tester, _FakeGateway());

    expect(find.byKey(const Key('login-google')), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsNothing);
  });

  testWidgets('Google sign-in opens the bowl builder', (tester) async {
    final gateway = _FakeGateway();
    await _mount(tester, gateway);

    await tester.tap(find.byKey(const Key('login-google')));
    await settleCatalog(tester);

    expect(gateway.signInCalls, 1);
    expect(find.text('Racik bowl Anda'), findsOneWidget);
  });

  testWidgets('sign-in failure shows the message and stays on login', (
    tester,
  ) async {
    await _mount(tester, _FakeGateway(failWith: 'Login dibatalkan.'));

    await tester.tap(find.byKey(const Key('login-google')));
    await settleCatalog(tester);

    expect(find.byKey(const Key('login-error')), findsOneWidget);
    expect(find.text('Login dibatalkan.'), findsOneWidget);
    expect(find.byKey(const Key('login-google')), findsOneWidget);
  });

  testWidgets('customer account has no Dapur tab, and Profil still opens', (
    tester,
  ) async {
    await _mount(tester, _FakeGateway());
    await tester.tap(find.byKey(const Key('login-google')));
    await settleCatalog(tester);

    expect(find.text('Dapur'), findsNothing);
    expect(find.byType(KitchenScreen, skipOffstage: false), findsNothing);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('logout-button')), findsOneWidget);
  });

  testWidgets('kitchen screen itself still refuses a customer account', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authGatewayProvider.overrideWithValue(_FakeGateway())],
        child: const MaterialApp(home: KitchenScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('kds-denied')), findsOneWidget);
    expect(find.byKey(const Key('kds-pin')), findsNothing);
  });

  testWidgets('Dapur appears by itself once a failed staff check recovers', (
    tester,
  ) async {
    final gateway = _FakeGateway(staff: true)..staffCheckFails = true;
    await _mount(tester, gateway);
    await tester.tap(find.byKey(const Key('login-google')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Dapur'), findsNothing);

    gateway.staffCheckFails = false;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Dapur'), findsOneWidget);
  });

  testWidgets('staff account opens the kitchen board without a lock', (
    tester,
  ) async {
    await _mount(tester, _FakeGateway(staff: true));
    await _openKitchen(tester);

    expect(find.byKey(const Key('kds-tab-queue')), findsOneWidget);
    expect(find.byType(QueueView), findsOneWidget);
    expect(find.byKey(const Key('kds-lock')), findsNothing);
  });

  testWidgets('logout signs out of the gateway and returns to login', (
    tester,
  ) async {
    final gateway = _FakeGateway();
    await _mount(tester, gateway);
    await tester.tap(find.byKey(const Key('login-google')));
    await settleCatalog(tester);

    ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    ).read(sessionProvider.notifier).logout();
    await tester.pumpAndSettle();

    expect(gateway.current, isNull);
    expect(find.byKey(const Key('login-google')), findsOneWidget);
  });
}
