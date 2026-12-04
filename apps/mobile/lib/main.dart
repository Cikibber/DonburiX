import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/preferences.dart';
import 'features/auth/state/session_provider.dart';
import 'features/bowl_builder/data/demo_bowl_repository.dart';
import 'features/bowl_builder/state/bowl_providers.dart';
import 'features/orders/domain/geofence.dart';
import 'features/orders/state/order_providers.dart';

/// Hook demo lewat URL hanya untuk build non-release, agar tautan buatan orang
/// lain tidak bisa mengubah perilaku aplikasi yang sudah di-deploy.
Map<String, String> demoQuery(Uri uri, {bool release = kReleaseMode}) =>
    release ? const {} : uri.queryParameters;

/// Nama lingkungan build (`--dart-define=APP_ENV=staging`). Kosong = produksi.
const appEnv = String.fromEnvironment('APP_ENV');

/// Tab browser lain (mis. layar dapur) berbagi penyimpanan yang sama.
const storageSyncInterval = Duration(seconds: 2);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Staging dan produksi berada di origin yang sama (github.io), jadi
  // `localStorage` dipisah lewat prefix agar data uji tidak tercampur.
  if (appEnv.isNotEmpty) SharedPreferences.setPrefix('flutter.$appEnv.');
  const defaultScenario = String.fromEnvironment(
    'DEMO_SCENARIO',
    defaultValue: 'success',
  );
  final query = demoQuery(Uri.base);
  final scenario = query['scenario'] ?? defaultScenario;
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionSyncIntervalProvider.overrideWithValue(storageSyncInterval),
        bowlRepositoryProvider.overrideWithValue(
          // Scenario demo kondisi UI memakai data bersih, bukan data tersimpan.
          DemoBowlRepository(
            scenario: scenario,
            prefs: scenario == 'success' ? prefs : null,
            syncInterval: storageSyncInterval,
          ),
        ),
        customerLocationProvider.overrideWithValue(
          query['location'] == 'far' ? Geofence.demoFar : Geofence.demoNearby,
        ),
      ],
      child: DonburiXApp(environment: appEnv.isEmpty ? null : appEnv),
    ),
  );
}
