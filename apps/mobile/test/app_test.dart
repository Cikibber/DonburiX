import 'package:donburix/app.dart';
import 'package:donburix/features/bowl_builder/data/demo_bowl_repository.dart';
import 'package:donburix/features/bowl_builder/state/bowl_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _mount(WidgetTester tester, {String? environment}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bowlRepositoryProvider.overrideWithValue(DemoBowlRepository()),
      ],
      child: DonburiXApp(environment: environment),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('P11 pita lingkungan', () {
    testWidgets('build staging menampilkan pita STAGING', (tester) async {
      await _mount(tester, environment: 'staging');

      final tag = find.byKey(const Key('environment-tag'));
      expect(
        find.descendant(of: tag, matching: find.text('STAGING')),
        findsOneWidget,
      );
    });

    testWidgets('build produksi tanpa pita', (tester) async {
      await _mount(tester);

      expect(find.byKey(const Key('environment-tag')), findsNothing);
    });
  });
}
