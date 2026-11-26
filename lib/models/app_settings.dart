/// Model pengaturan aplikasi yang disimpan di `shared_preferences`.
class AppSettings {
  /// Membuat objek pengaturan aplikasi dengan nilai bawaan aman.
  const AppSettings({
    this.threshold = 500,
    this.notificationsEnabled = true,
    this.autoSaveHistory = true,
    this.simulationMode = false,
    this.darkMode = false,
    this.lastDeviceName,
    this.lastDeviceAddress,
  });

  /// Ambang batas sensor cahaya LDR (rentang 100 - 900).
  final int threshold;

  /// Apakah notifikasi lokal aktif saat lampu berubah status atau koneksi terputus.
  final bool notificationsEnabled;

  /// Apakah riwayat dicatat otomatis setiap perubahan status/mode dan tiap 5 menit.
  final bool autoSaveHistory;

  /// Mode simulasi tanpa perangkat keras Arduino/HC-05.
  final bool simulationMode;

  /// Tema tampilan gelap.
  final bool darkMode;

  /// Nama perangkat Bluetooth terakhir yang terhubung.
  final String? lastDeviceName;

  /// Alamat MAC perangkat Bluetooth terakhir untuk sambung ulang otomatis.
  final String? lastDeviceAddress;

  /// Membuat salinan pengaturan dengan field tertentu diperbarui.
  AppSettings copyWith({
    int? threshold,
    bool? notificationsEnabled,
    bool? autoSaveHistory,
    bool? simulationMode,
    bool? darkMode,
    String? lastDeviceName,
    String? lastDeviceAddress,
    bool clearLastDevice = false,
  }) {
    return AppSettings(
      threshold: (threshold ?? this.threshold).clamp(100, 900),
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      autoSaveHistory: autoSaveHistory ?? this.autoSaveHistory,
      simulationMode: simulationMode ?? this.simulationMode,
      darkMode: darkMode ?? this.darkMode,
      lastDeviceName:
          clearLastDevice ? null : (lastDeviceName ?? this.lastDeviceName),
      lastDeviceAddress: clearLastDevice
          ? null
          : (lastDeviceAddress ?? this.lastDeviceAddress),
    );
  }
}
