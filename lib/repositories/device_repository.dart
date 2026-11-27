import '../models/device_state.dart';

/// Exception khusus ketika perintah ke Arduino tidak dibalas dalam batas waktu.
class CommandTimeoutException implements Exception {
  final String message;
  const CommandTimeoutException(this.message);

  @override
  String toString() => message;
}

/// Exception umum komunikasi perangkat PJU.
class DeviceRepositoryException implements Exception {
  final String message;
  const DeviceRepositoryException(this.message);

  @override
  String toString() => message;
}

/// Kontrak abstrak komunikasi data antara aplikasi Flutter dan perangkat PJU.
/// Memungkinkan pergantian mulus antara implementasi Firebase asli dan Mock.
abstract class DeviceRepository {
  /// Inisialisasi koneksi (mis. login anonim Firebase).
  Future<void> initialize();

  /// Stream real-time seluruh node `/devices/{deviceId}`.
  Stream<DeviceData> watchDevice(String deviceId);

  /// Membaca status terbaru satu kali (tombol "Cek status").
  Future<DeviceData> fetchStatusOnce(String deviceId);

  /// Mengirim perintah ke `/devices/{deviceId}/command`, menunggu `ack.command_id`
  /// maksimal 5 detik, lalu mengembalikan waktu round-trip.
  Future<Duration> sendCommand(String deviceId, DeviceCommand command);

  /// Memperbarui koordinat GPS & label tiang ke `/devices/{deviceId}/location`.
  Future<void> updateLocation(String deviceId, DeviceLocation location);

  void dispose();
}
