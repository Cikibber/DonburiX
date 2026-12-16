import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/firebase_options.dart';
import 'core/preferences.dart';
import 'features/auth/data/firebase_auth_gateway.dart';
import 'features/auth/state/session_provider.dart';
import 'features/bowl_builder/data/demo_bowl_repository.dart';
import 'features/bowl_builder/data/firestore_bowl_repository.dart';
import 'features/bowl_builder/state/bowl_providers.dart';
import 'features/orders/data/device_location.dart';
import 'features/orders/domain/geofence.dart';
import 'features/orders/state/order_providers.dart';

/// Hook demo lewat URL hanya untuk build non-release, agar tautan buatan orang
/// lain tidak bisa mengubah perilaku aplikasi yang sudah di-deploy.
Map<String, String> demoQuery(Uri uri, {bool release = kReleaseMode}) =>
    release ? const {} : uri.queryParameters;

/// Nama lingkungan build: `demo` (data lokal), `staging` (Firebase
/// donburix-staging), kosong = produksi (Firebase ricebowltracker).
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
  final firebaseOptions = firebaseOptionsFor(appEnv);
  if (firebaseOptions != null) {
    await Firebase.initializeApp(options: firebaseOptions);
  }
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionSyncIntervalProvider.overrideWithValue(storageSyncInterval),
        if (firebaseOptions != null) ...[
          // Pesanan, stok, dan login Google di proyek Firebase bersama.
          authGatewayProvider.overrideWithValue(
            FirebaseAuthGateway(
              auth: FirebaseAuth.instance,
              firestore: FirebaseFirestore.instance,
            ),
          ),
          bowlRepositoryProvider.overrideWithValue(
            FirestoreBowlRepository(
              firestore: FirebaseFirestore.instance,
              auth: FirebaseAuth.instance,
            ),
          ),
        ] else
          bowlRepositoryProvider.overrideWithValue(
            // Scenario demo kondisi UI memakai data bersih, bukan data tersimpan.
            DemoBowlRepository(
              scenario: scenario,
              prefs: scenario == 'success' ? prefs : null,
              syncInterval: storageSyncInterval,
            ),
          ),
        customerLocationProvider.overrideWithValue(
          firebaseOptions != null
              ? readDeviceLocation
              : () async => query['location'] == 'far'
                    ? Geofence.demoFar
                    : Geofence.demoNearby,
        ),
      ],
      child: DonburiXApp(environment: appEnv.isEmpty ? null : appEnv),
    ),
  );
}
