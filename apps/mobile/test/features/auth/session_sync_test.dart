import 'package:donburix/app.dart';
import 'package:donburix/core/preferences.dart';
import 'package:donburix/features/auth/state/session_provider.dart';
import 'package:donburix/features/bowl_builder/data/demo_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/state/bowl_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Satu ProviderContainer mewakili satu tab browser. Semua tab berbagi
/// penyimpanan yang sama, seperti `localStorage` pada origin yang sama.
ProviderContainer _tab(SharedPreferences prefs) {
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('#17 sesi antar tab', () {
    test('keluar di tab lain mengeluarkan tab ini saat sinkronisasi', () async {
      final prefs = await SharedPreferences.getInstance();
      final tabA = _tab(prefs);
      final tabB = _tab(prefs);
      tabA
          .read(sessionProvider.notifier)
          .login(name: 'Budi', email: 'budi@mail.com');
      expect(tabB.read(sessionProvider)?.name, 'Budi');

      tabB.read(sessionProvider.notifier).logout();
      await tabA.read(sessionProvider.notifier).syncFromStorage();

      expect(tabA.read(sessionProvider), isNull);
    });

    test('masuk di tab lain terlihat di tab ini saat sinkronisasi', () async {
      final prefs = await SharedPreferences.getInstance();
      final tabA = _tab(prefs);
      final tabB = _tab(prefs);
      expect(tabA.read(sessionProvider), isNull);

      tabB
          .read(sessionProvider.notifier)
          .login(name: 'Sari', email: 'sari@mail.com');
      await tabA.read(sessionProvider.notifier).syncFromStorage();

      expect(tabA.read(sessionProvider)?.email, 'sari@mail.com');
    });

    test('tanpa perubahan, sinkronisasi tidak membangun ulang sesi', () async {
      final prefs = await SharedPreferences.getInstance();
      final tab = _tab(prefs);
      tab
          .read(sessionProvider.notifier)
          .login(name: 'Budi', email: 'budi@mail.com');
      final before = tab.read(sessionProvider);

      await tab.read(sessionProvider.notifier).syncFromStorage();

      expect(identical(tab.read(sessionProvider), before), isTrue);
    });

    testWidgets('layar kembali ke Masuk setelah tab lain keluar', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'flutter.${SessionNotifier.storageKey}':
            '{"name":"Budi","email":"budi@mail.com"}',
      });
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            sessionSyncIntervalProvider.overrideWithValue(
              const Duration(seconds: 2),
            ),
            bowlRepositoryProvider.overrideWithValue(DemoBowlRepository()),
          ],
          child: const DonburiXApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login-submit')), findsNothing);

      // Tab lain menekan Keluar: kuncinya hilang dari penyimpanan bersama.
      await prefs.remove(SessionNotifier.storageKey);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login-submit')), findsOneWidget);
    });
  });
}
