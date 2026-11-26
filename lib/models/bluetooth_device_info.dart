/// Informasi perangkat Bluetooth Classic yang dipasangkan atau terhubung.
class BluetoothDeviceInfo {
  /// Membuat objek [BluetoothDeviceInfo].
  const BluetoothDeviceInfo({
    required this.name,
    required this.address,
    this.isPaired = true,
  });

  /// Nama perangkat Bluetooth (misalnya `HC-05` atau `Simulasi Arduino`).
  final String name;

  /// Alamat MAC atau pengenal unik perangkat.
  final String address;

  /// Apakah perangkat sudah dipasangkan dengan ponsel.
  final bool isPaired;
}

/// Status siklus koneksi antara aplikasi dan perangkat Arduino.
enum DeviceConnectionStatus {
  /// Tidak terhubung ke perangkat mana pun.
  disconnected,

  /// Sedang proses menyambungkan.
  connecting,

  /// Terhubung dan siap bertukar perintah serial.
  connected,

  /// Terjadi kesalahan koneksi, Bluetooth mati, izin ditolak, atau timeout.
  error;

  /// Apakah saat ini status koneksi aktif.
  bool get isConnected => this == DeviceConnectionStatus.connected;
}

/// Kategori kesalahan komunikasi Bluetooth agar UI bisa menampilkan solusi yang tepat.
enum DeviceErrorType {
  /// Tidak ada error.
  none,

  /// Adaptor Bluetooth di ponsel sedang mati.
  bluetoothOff,

  /// Izin Bluetooth ditolak oleh pengguna.
  permissionDenied,

  /// Izin Bluetooth ditolak permanen; pengguna perlu membuka Pengaturan HP.
  permissionPermanentlyDenied,

  /// Koneksi serial terputus tiba-tiba.
  connectionLost,

  /// Tidak ada balasan status dari Arduino dalam 3 detik.
  responseTimeout,

  /// Platform saat ini bukan Android untuk Bluetooth Classic serial.
  unsupportedPlatform,

  /// Kesalahan umum lainnya.
  unknown,
}

/// Deskripsi kesalahan perangkat beserta pesan berbahasa Indonesia.
class DeviceError {
  /// Membuat objek [DeviceError].
  const DeviceError({
    required this.type,
    required this.message,
    this.canRetry = true,
    this.canOpenSettings = false,
  });

  /// Jenis error untuk menentukan tindakan pemulihan.
  final DeviceErrorType type;

  /// Pesan singkat dan jelas dalam bahasa Indonesia.
  final String message;

  /// Apakah tombol "Coba lagi" relevan ditampilkan.
  final bool canRetry;

  /// Apakah tombol pintasan ke Pengaturan Aplikasi perlu ditampilkan.
  final bool canOpenSettings;
}
