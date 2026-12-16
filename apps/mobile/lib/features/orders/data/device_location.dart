import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../domain/geofence.dart';
import '../domain/order_models.dart';

const _deniedMessage =
    'Izin lokasi dibutuhkan untuk memastikan Anda sudah di dekat gerai.';

/// Membaca GPS sekali, hanya saat pelanggan menekan "Saya Sudah Tiba".
/// Kegagalan menjadi [OrderFailure] agar layar menampilkan langkah berikutnya.
Future<GeoPoint> readDeviceLocation({
  GeolocatorPlatform? platform,
  bool isWeb = kIsWeb,
}) async {
  final geolocator = platform ?? GeolocatorPlatform.instance;
  try {
    // Di web, browser meminta izin sendiri saat lokasi dibaca. Plugin web
    // menganggap semua kegagalan requestPermission sebagai izin diblokir.
    if (!isWeb) await _ensurePreciseLocation(geolocator);
    final position = await geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return GeoPoint(position.latitude, position.longitude);
  } on OrderFailure {
    rethrow;
  } on PermissionDeniedException {
    throw const OrderFailure(_deniedMessage);
  } catch (_) {
    throw const OrderFailure(
      'Lokasi belum terbaca. Coba lagi di tempat yang lebih terbuka.',
    );
  }
}

Future<void> _ensurePreciseLocation(GeolocatorPlatform geolocator) async {
  if (!await geolocator.isLocationServiceEnabled()) {
    throw const OrderFailure(
      'Lokasi ponsel mati. Nyalakan GPS lalu coba lagi.',
    );
  }
  var permission = await geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await geolocator.requestPermission();
  }
  if (permission == LocationPermission.deniedForever) {
    throw const OrderFailure(
      'Izin lokasi diblokir. Izinkan lokasi untuk DonburiX di Pengaturan ponsel.',
    );
  }
  if (permission == LocationPermission.denied) {
    throw const OrderFailure(_deniedMessage);
  }
  // Lokasi perkiraan Android 12+ bisa meleset lebih dari radius 500 m.
  if (await geolocator.getLocationAccuracy() ==
      LocationAccuracyStatus.reduced) {
    throw const OrderFailure(
      'Aktifkan lokasi akurat untuk DonburiX di Pengaturan ponsel, lalu coba lagi.',
    );
  }
}
