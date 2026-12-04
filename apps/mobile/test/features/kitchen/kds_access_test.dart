import 'package:donburix/features/kitchen/state/kds_access.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _pin = '4826';
const _wrong = '0000';

void main() {
  late DateTime now;
  late ProviderContainer container;

  KdsAccessNotifier notifier() => container.read(kdsAccessProvider.notifier);
  KdsAccess state() => container.read(kdsAccessProvider);

  ProviderContainer build({String pin = _pin}) {
    final result = ProviderContainer(
      overrides: [
        kdsPinProvider.overrideWithValue(pin),
        kdsClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(result.dispose);
    return result;
  }

  void failTimes(int count) {
    for (var i = 0; i < count; i++) {
      notifier().unlock(_wrong);
    }
  }

  setUp(() {
    // Log keamanan tidak perlu memenuhi output test.
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) {};
    addTearDown(() => debugPrint = original);
    now = DateTime(2026, 11, 6, 10);
    container = build();
  });

  group('KdsAccessNotifier status awal dan PIN salah', () {
    test('status awal terkunci tanpa hitungan gagal', () {
      expect(state().unlocked, isFalse);
      expect(state().failures, 0);
      expect(state().lockedUntil, isNull);
    });

    test('PIN salah pertama menaikkan hitungan dan membalas "PIN salah."', () {
      expect(notifier().unlock(_wrong), 'PIN salah.');
      expect(state().failures, 1);
    });

    test('percobaan ke-4 (maks-1) masih belum mengunci', () {
      failTimes(KdsAccessNotifier.maxAttempts - 2);

      expect(notifier().unlock(_wrong), 'PIN salah.');
      expect(state().failures, KdsAccessNotifier.maxAttempts - 1);
      expect(state().lockedUntil, isNull);
    });

    test('percobaan ke-5 (maks) mengunci 60 detik', () {
      failTimes(KdsAccessNotifier.maxAttempts - 1);

      expect(
        notifier().unlock(_wrong),
        'Terlalu banyak percobaan. Coba lagi dalam 60 detik.',
      );
      expect(state().lockedUntil, now.add(KdsAccessNotifier.lockout));
    });

    test('PIN dengan spasi tambahan tidak dianggap benar', () {
      expect(notifier().unlock(' $_pin'), 'PIN salah.');
      expect(state().unlocked, isFalse);
    });

    test('PIN benar mereset hitungan gagal sebelumnya', () {
      failTimes(KdsAccessNotifier.maxAttempts - 1);
      notifier().unlock(_pin);
      notifier().lock();

      expect(state().failures, 0);
      failTimes(KdsAccessNotifier.maxAttempts - 1);
      expect(state().lockedUntil, isNull);
    });
  });

  group('KdsAccessNotifier selama penguncian', () {
    test('PIN salah saat terkunci tidak memperpanjang penguncian', () {
      failTimes(KdsAccessNotifier.maxAttempts);
      final until = state().lockedUntil;

      now = now.add(const Duration(seconds: 30));
      notifier().unlock(_wrong);

      expect(state().lockedUntil, until);
    });

    test('tepat saat penguncian berakhir PIN benar diterima', () {
      failTimes(KdsAccessNotifier.maxAttempts);

      now = now.add(KdsAccessNotifier.lockout);

      expect(notifier().unlock(_pin), isNull);
      expect(state().unlocked, isTrue);
    });

    test('setelah penguncian berakhir, PIN salah dihitung dari awal', () {
      failTimes(KdsAccessNotifier.maxAttempts);
      now = now.add(KdsAccessNotifier.lockout);

      expect(notifier().unlock(_wrong), 'PIN salah.');
      expect(state().failures, 1);
    });

    for (final (elapsed, seconds) in [
      (Duration.zero, 60),
      (const Duration(milliseconds: 1), 60),
      (const Duration(seconds: 1), 59),
      (const Duration(seconds: 59), 1),
      (const Duration(milliseconds: 59999), 1),
    ]) {
      test('lewat ${elapsed.inMilliseconds} ms -> sisa $seconds detik', () {
        failTimes(KdsAccessNotifier.maxAttempts);

        now = now.add(elapsed);

        expect(notifier().unlock(_pin), contains('dalam $seconds detik.'));
      });
    }
  });

  group('KdsAccessNotifier lock dan konfigurasi', () {
    test('lock setelah terbuka menutup layar kembali', () {
      notifier().unlock(_pin);

      notifier().lock();

      expect(state().unlocked, isFalse);
    });

    test('lock mempertahankan hitungan gagal yang belum mengunci', () {
      failTimes(2);

      notifier().lock();

      expect(state().failures, 2);
    });

    test('tanpa KDS_PIN tidak menghitung percobaan gagal', () {
      container = build(pin: '');

      for (var i = 0; i < KdsAccessNotifier.maxAttempts + 1; i++) {
        expect(
          notifier().unlock(_wrong),
          'Layar dapur belum dikonfigurasi (KDS_PIN).',
        );
      }
      expect(state().failures, 0);
      expect(state().lockedUntil, isNull);
    });
  });
}
