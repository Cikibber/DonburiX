import 'dart:async';

import 'package:donburix/features/orders/data/device_location.dart';
import 'package:donburix/features/orders/domain/order_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

class _FakeGeolocator extends GeolocatorPlatform {
  _FakeGeolocator({
    this.enabled = true,
    this.current = LocationPermission.whileInUse,
    this.afterRequest = LocationPermission.whileInUse,
    this.accuracy = LocationAccuracyStatus.precise,
    this.error,
  });

  final bool enabled;
  final LocationPermission current;
  final LocationPermission afterRequest;
  final LocationAccuracyStatus accuracy;
  final Object? error;
  int requests = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => enabled;

  @override
  Future<LocationPermission> checkPermission() async => current;

  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return afterRequest;
  }

  @override
  Future<LocationAccuracyStatus> getLocationAccuracy() async => accuracy;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    if (error != null) throw error!;
    return Position(
      latitude: -6.2607,
      longitude: 106.6182,
      timestamp: DateTime(2026),
      accuracy: 5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

void main() {
  test('izin sudah ada: lokasi dibaca tanpa meminta izin lagi', () async {
    final fake = _FakeGeolocator();
    final point = await readDeviceLocation(platform: fake);
    expect((point.latitude, point.longitude), (-6.2607, 106.6182));
    expect(fake.requests, 0);
  });

  test('izin belum ada: diminta sekali lalu lokasi dibaca', () async {
    final fake = _FakeGeolocator(current: LocationPermission.denied);
    await readDeviceLocation(platform: fake);
    expect(fake.requests, 1);
  });

  test('web: browser yang meminta izin, penolakan jadi pesan izin', () async {
    final ok = _FakeGeolocator(current: LocationPermission.denied);
    await readDeviceLocation(platform: ok, isWeb: true);
    expect(ok.requests, 0);
    await expectLater(
      readDeviceLocation(
        platform: _FakeGeolocator(error: const PermissionDeniedException('x')),
        isWeb: true,
      ),
      throwsA(
        isA<OrderFailure>().having(
          (error) => error.message,
          'message',
          contains('Izin lokasi dibutuhkan'),
        ),
      ),
    );
  });

  for (final (label, fake, message) in [
    ('GPS mati', _FakeGeolocator(enabled: false), 'Nyalakan GPS'),
    (
      'izin ditolak',
      _FakeGeolocator(
        current: LocationPermission.denied,
        afterRequest: LocationPermission.denied,
      ),
      'Izin lokasi dibutuhkan',
    ),
    (
      'izin diblokir permanen',
      _FakeGeolocator(current: LocationPermission.deniedForever),
      'Pengaturan ponsel',
    ),
    (
      'hanya lokasi perkiraan',
      _FakeGeolocator(accuracy: LocationAccuracyStatus.reduced),
      'lokasi akurat',
    ),
    (
      'error non-Exception',
      _FakeGeolocator(error: UnsupportedError('web')),
      'Lokasi belum terbaca',
    ),
    (
      'GPS terlalu lama',
      _FakeGeolocator(error: TimeoutException('gps')),
      'Lokasi belum terbaca',
    ),
  ]) {
    test('$label: pesan yang jelas, bukan crash', () async {
      await expectLater(
        readDeviceLocation(platform: fake),
        throwsA(
          isA<OrderFailure>().having(
            (error) => error.message,
            'message',
            contains(message),
          ),
        ),
      );
    });
  }
}
