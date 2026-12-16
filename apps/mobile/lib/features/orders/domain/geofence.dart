import 'dart:math' as math;

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  /// NaN, tak hingga, dan koordinat di luar rentang bumi tidak valid.
  bool get isValid => latitude.abs() <= 90 && longitude.abs() <= 180;
}

/// Geofenced Freshness Trigger: radius 500 m dari satu gerai.
class Geofence {
  static const radiusMeters = 500.0;

  /// Dapur di Universitas Pradita, Gading Serpong (OpenStreetMap way 362682506).
  static const store = GeoPoint(-6.2607, 106.6182);

  // Titik simulasi untuk mode demo dan tes. Mode Firebase memakai GPS.
  static const demoNearby = GeoPoint(-6.2627, 106.6182);
  static const demoFar = GeoPoint(-6.2807, 106.6182);

  static const _earthRadiusMeters = 6371000.0;

  static double distanceMeters(GeoPoint a, GeoPoint b) {
    double rad(double degree) => degree * math.pi / 180;
    final dLat = rad(b.latitude - a.latitude);
    final dLng = rad(b.longitude - a.longitude);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.latitude)) *
            math.cos(rad(b.latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * _earthRadiusMeters * math.asin(math.sqrt(h));
  }

  static bool contains(GeoPoint point) =>
      point.isValid && distanceMeters(store, point) <= radiusMeters;
}
