import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Layanan penyimpanan pengaturan aplikasi berbasis `shared_preferences`.
class PreferencesService {
  static const String _keyThreshold = 'ambang_batas_cahaya';
  static const String _keyNotifications = 'notifikasi_aktif';
  static const String _keyAutoSave = 'simpan_riwayat_otomatis';
  static const String _keySimulation = 'mode_simulasi';
  static const String _keyDarkMode = 'mode_gelap';
  static const String _keyLastDeviceName = 'perangkat_terakhir_nama';
  static const String _keyLastDeviceAddress = 'perangkat_terakhir_alamat';

  /// Memuat seluruh pengaturan yang tersimpan di penyimpanan lokal.
  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings(
      threshold: (prefs.getInt(_keyThreshold) ?? 500).clamp(100, 900),
      notificationsEnabled: prefs.getBool(_keyNotifications) ?? true,
      autoSaveHistory: prefs.getBool(_keyAutoSave) ?? true,
      simulationMode: prefs.getBool(_keySimulation) ?? false,
      darkMode: prefs.getBool(_keyDarkMode) ?? false,
      lastDeviceName: prefs.getString(_keyLastDeviceName),
      lastDeviceAddress: prefs.getString(_keyLastDeviceAddress),
    );
  }

  /// Menyimpan seluruh pengaturan aplikasi secara konsisten.
  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyThreshold, settings.threshold.clamp(100, 900));
    await prefs.setBool(_keyNotifications, settings.notificationsEnabled);
    await prefs.setBool(_keyAutoSave, settings.autoSaveHistory);
    await prefs.setBool(_keySimulation, settings.simulationMode);
    await prefs.setBool(_keyDarkMode, settings.darkMode);

    if (settings.lastDeviceName != null) {
      await prefs.setString(_keyLastDeviceName, settings.lastDeviceName!);
    } else {
      await prefs.remove(_keyLastDeviceName);
    }

    if (settings.lastDeviceAddress != null) {
      await prefs.setString(_keyLastDeviceAddress, settings.lastDeviceAddress!);
    } else {
      await prefs.remove(_keyLastDeviceAddress);
    }
  }
}
