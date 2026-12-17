import 'package:donburix/features/auth/domain/customer.dart';
import 'package:donburix/features/auth/state/session_provider.dart';
import 'package:donburix/features/kitchen/state/kds_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const testCustomer = Customer(name: 'Budi', email: 'budi@mail.com');

class SignedInSession extends SessionNotifier {
  @override
  Customer? build() => testCustomer;
}

/// Override sesi agar widget test langsung masuk ke aplikasi.
final signedIn = sessionProvider.overrideWith(SignedInSession.new);

class UnlockedKds extends KdsAccessNotifier {
  @override
  KdsAccess build() => const KdsAccess(unlocked: true);
}

/// Override gerbang PIN untuk test yang menguji isi layar dapur.
final kdsUnlocked = kdsAccessProvider.overrideWith(UnlockedKds.new);

/// Status besar di layar detail pesanan.
String? orderStatus(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('order-status'))).data;

/// Menunggu katalog demo (jeda 650 ms). Kerangka pemuatan tidak beranimasi,
/// jadi pumpAndSettle saja tidak memajukan waktu sampai data datang.
Future<void> settleCatalog(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}
