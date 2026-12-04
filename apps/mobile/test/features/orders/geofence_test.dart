import 'dart:math' as math;

import 'package:donburix/features/orders/domain/geofence.dart';
import 'package:flutter_test/flutter_test.dart';

/// Titik [meters] di selatan gerai pada bujur yang sama.
GeoPoint _southOfStore(double meters) => GeoPoint(
  Geofence.store.latitude - meters * 180 / (math.pi * 6371000),
  Geofence.store.longitude,
);

void main() {
  group('GeoPoint.isValid', () {
    for (final (label, point, expected) in [
      ('lintang 90 (kutub utara)', const GeoPoint(90, 0), true),
      ('lintang -90 (kutub selatan)', const GeoPoint(-90, 0), true),
      ('lintang 90.0001', const GeoPoint(90.0001, 0), false),
      ('lintang -90.0001', const GeoPoint(-90.0001, 0), false),
      ('bujur 180', const GeoPoint(0, 180), true),
      ('bujur -180', const GeoPoint(0, -180), true),
      ('bujur 180.0001', const GeoPoint(0, 180.0001), false),
      ('bujur NaN', const GeoPoint(0, double.nan), false),
      (
        'lintang minus tak hingga',
        const GeoPoint(double.negativeInfinity, 0),
        false,
      ),
    ]) {
      test('$label -> ${expected ? 'valid' : 'tidak valid'}', () {
        expect(point.isValid, expected);
      });
    }
  });

  group('Geofence.distanceMeters', () {
    test('jarak simetris A ke B sama dengan B ke A', () {
      expect(
        Geofence.distanceMeters(Geofence.store, Geofence.demoFar),
        closeTo(
          Geofence.distanceMeters(Geofence.demoFar, Geofence.store),
          1e-6,
        ),
      );
    });

    test('1 derajat bujur di khatulistiwa sekitar 111,2 km', () {
      expect(
        Geofence.distanceMeters(const GeoPoint(0, 0), const GeoPoint(0, 1)),
        closeTo(111195, 5),
      );
    });

    test('titik demo jauh berjarak sekitar 2,2 km dari gerai', () {
      expect(
        Geofence.distanceMeters(Geofence.store, Geofence.demoFar),
        closeTo(2224, 5),
      );
    });
  });

  group('Geofence.contains batas radius 500 m', () {
    for (final (meters, expected) in [
      (0.0, true),
      (499.0, true),
      (499.9, true),
      (500.5, false),
      (501.0, false),
    ]) {
      test('$meters m dari gerai -> ${expected ? 'di dalam' : 'di luar'}', () {
        expect(Geofence.contains(_southOfStore(meters)), expected);
      });
    }

    test('koordinat tidak valid tidak pernah di dalam radius', () {
      expect(
        Geofence.contains(const GeoPoint(double.nan, double.nan)),
        isFalse,
      );
    });
  });
}
