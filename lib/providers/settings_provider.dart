import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/bluetooth_device_info.dart';
import '../services/notification_service.dart';
import '../services/preferences_service.dart';

/// Provider untuk membaca dan menyimpan pengaturan aplikasi di `shared_preferences`.
class SettingsProvider extends ChangeNotifier {
  /// Membuat [SettingsProvider] dengan layanan preferensi dan notifikasi.
  SettingsProvider({
    PreferencesService? preferencesService,
    NotificationService? notificationService,
  })  : _preferencesService = preferencesService ?? PreferencesService(),
        _notificationService =
            notificationService ?? NotificationService.instance;

  final PreferencesService _preferencesService;
  final NotificationService _notificationService;

  AppSettings _settings = const AppSettings();
  bool _isLoaded = false;

  /// Snapshot pengaturan saat ini.
  AppSettings get settings => _settings;

  /// Apakah data awal dari `shared_preferences` sudah selesai dimuat.
  bool get isLoaded => _isLoaded;

  /// Mode tema MaterialApp berdasarkan pengaturan mode gelap.
  ThemeMode get themeMode =>
      _settings.darkMode ? ThemeMode.dark : ThemeMode.light;

  /// Memuat pengaturan tersimpan saat aplikasi dimulai.
  Future<void> loadSettings() async {
    _settings = await _preferencesService.loadSettings();
    _isLoaded = true;
    notifyListeners();
  }

  /// Memperbarui ambang batas cahaya LDR (100 - 900).
  Future<void> setThreshold(int value) async {
    final clamped = value.clamp(100, 900);
    if (_settings.threshold == clamped) return;
    _settings = _settings.copyWith(threshold: clamped);
    notifyListeners();
    await _preferencesService.saveSettings(_settings);
  }

  /// Mengaktifkan atau menonaktifkan notifikasi lokal.
  Future<void> setNotificationsEnabled(bool enabled) async {
    if (enabled) {
      await _notificationService.requestPermission();
    }
    _settings = _settings.copyWith(notificationsEnabled: enabled);
    notifyListeners();
    await _preferencesService.saveSettings(_settings);
  }

  /// Mengaktifkan atau menonaktifkan penyimpanan riwayat otomatis.
  Future<void> setAutoSaveHistory(bool enabled) async {
    _settings = _settings.copyWith(autoSaveHistory: enabled);
    notifyListeners();
    await _preferencesService.saveSettings(_settings);
  }

  /// Mengaktifkan atau menonaktifkan mode simulasi tanpa alat Arduino.
  Future<void> setSimulationMode(bool enabled) async {
    _settings = _settings.copyWith(simulationMode: enabled);
    notifyListeners();
    await _preferencesService.saveSettings(_settings);
  }

  /// Mengaktifkan atau menonaktifkan mode tampilan gelap.
  Future<void> setDarkMode(bool enabled) async {
    _settings = _settings.copyWith(darkMode: enabled);
    notifyListeners();
    await _preferencesService.saveSettings(_settings);
  }

  /// Menyimpan nama dan alamat perangkat Bluetooth terakhir yang terhubung.
  Future<void> saveLastDevice(BluetoothDeviceInfo device) async {
    _settings = _settings.copyWith(
      lastDeviceName: device.name,
      lastDeviceAddress: device.address,
    );
    notifyListeners();
    await _preferencesService.saveSettings(_settings);
  }
}
