import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/device_state.dart';

/// Hasil pembacaan lokasi GPS ponsel.
class LocationFetchResult {
  final DeviceLocation? location;
  final String? errorMessage;
  final bool isPermanentlyDenied;

  const LocationFetchResult({
    this.location,
    this.errorMessage,
    this.isPermanentlyDenied = false,
  });

  bool get isSuccess => location != null && errorMessage == null;
}

/// Layanan pembacaan GPS ponsel saat pengguna berada di lokasi tiang PJU.
/// Menggunakan `geolocator`, `permission_handler`, dan opsional `geocoding`
/// untuk mengisi nama wilayah secara otomatis.
class LocationService {
  Future<LocationFetchResult> getCurrentPoleLocation({
    required String fallbackLabel,
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationFetchResult(
          errorMessage:
              'Layanan GPS ponsel sedang mati. Aktifkan lokasi terlebih dahulu.',
        );
      }

      var status = await Permission.locationWhenInUse.status;
      if (status.isDenied) {
        status = await Permission.locationWhenInUse.request();
      }

      if (status.isPermanentlyDenied) {
        return const LocationFetchResult(
          errorMessage:
              'Izin lokasi ditolak permanen. Buka pengaturan aplikasi untuk mengizinkan akses GPS.',
          isPermanentlyDenied: true,
        );
      }

      if (!status.isGranted) {
        return const LocationFetchResult(
          errorMessage: 'Izin akses lokasi ditolak oleh pengguna.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );

      // Opsional: isi nama wilayah tiang otomatis menggunakan paket geocoding
      var resolvedLabel = fallbackLabel;
      try {
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        ).timeout(const Duration(seconds: 4));

        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          final parts = <String>[
            if ((place.street ?? '').trim().isNotEmpty) place.street!.trim(),
            if ((place.subLocality ?? '').trim().isNotEmpty)
              place.subLocality!.trim(),
            if ((place.locality ?? '').trim().isNotEmpty)
              place.locality!.trim(),
          ];
          if (parts.isNotEmpty) {
            resolvedLabel = parts.take(2).join(', ');
          }
        }
      } catch (_) {
        // Jika geocoding gagal (mis. offline), tetap gunakan label bawaan
      }

      return LocationFetchResult(
        location: DeviceLocation(
          lat: double.parse(position.latitude.toStringAsFixed(6)),
          lng: double.parse(position.longitude.toStringAsFixed(6)),
          label: resolvedLabel,
        ),
      );
    } catch (e) {
      return LocationFetchResult(
        errorMessage: 'Gagal membaca koordinat GPS: $e',
      );
    }
  }

  Future<void> openAppSettingsPage() async {
    await openAppSettings();
  }
}
