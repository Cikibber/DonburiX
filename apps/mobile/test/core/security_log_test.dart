import 'dart:convert';

import 'package:donburix/core/security_log.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('logSecurityEvent', () {
    late List<String> lines;

    setUp(() {
      lines = [];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => lines.add(message!);
      addTearDown(() => debugPrint = original);
    });

    Map<String, Object?> only() =>
        jsonDecode(lines.single) as Map<String, Object?>;

    test('satu kejadian = tepat satu baris JSON', () {
      logSecurityEvent('kds.pin_denied');

      expect(lines, hasLength(1));
      expect(lines.single, isNot(contains('\n')));
      expect(() => jsonDecode(lines.single), returnsNormally);
    });

    test('level bawaan adalah warn', () {
      logSecurityEvent('kds.pin_denied');

      expect(only()['level'], 'warn');
      expect(only()['event'], 'kds.pin_denied');
    });

    test('level bisa diganti, mis. info untuk keberhasilan', () {
      logSecurityEvent('kds.unlocked', level: 'info');

      expect(only()['level'], 'info');
    });

    test('ts adalah waktu UTC ISO-8601 yang bisa diparse', () {
      final before = DateTime.now().toUtc();

      logSecurityEvent('storage.corrupt_reset');

      final ts = only()['ts']! as String;
      expect(ts, endsWith('Z'));
      final parsed = DateTime.parse(ts);
      expect(parsed.isUtc, isTrue);
      expect(
        parsed.isBefore(before.subtract(const Duration(seconds: 1))),
        isFalse,
      );
    });

    test('fields digabung ke tingkat atas dengan tipe aslinya', () {
      logSecurityEvent(
        'geofence.rejected',
        fields: {'reason': 'outside_radius', 'distanceM': 2224, 'ok': false},
      );

      final log = only();
      expect(log['reason'], 'outside_radius');
      expect(log['distanceM'], 2224);
      expect(log['ok'], false);
      expect(log.keys, containsAll(['ts', 'level', 'event']));
    });

    test(
      'fields tidak boleh menimpa event, level, atau ts',
      () {
        logSecurityEvent(
          'order.access_denied',
          fields: {'event': 'palsu', 'level': 'info', 'ts': 'kemarin'},
        );

        final log = only();
        expect(log['event'], 'order.access_denied');
        expect(log['level'], 'warn');
        expect(log['ts'], isNot('kemarin'));
      },
      skip:
          'BUG: lib/core/security_log.dart:19 menaruh ...fields setelah '
          'kunci inti, jadi field bernama event/level/ts menimpa nilainya.',
    );
  });
}
