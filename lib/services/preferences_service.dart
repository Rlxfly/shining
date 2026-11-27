import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';

/// Layanan penyimpanan preferensi ringan (3 saklar notifikasi dan ID perangkat aktif).
class PreferencesService {
  static const String _keyLampChange = 'notif_lamp_change';
  static const String _keyOfflineAlert = 'notif_offline_alert';
  static const String _keyDailyReport = 'notif_daily_report';
  static const String _keyActiveDeviceId = 'active_device_id';

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings(
      notifyLampChange: prefs.getBool(_keyLampChange) ?? true,
      notifyOfflineAlert: prefs.getBool(_keyOfflineAlert) ?? true,
      notifyDailyReport: prefs.getBool(_keyDailyReport) ?? true,
      activeDeviceId: prefs.getString(_keyActiveDeviceId) ?? 'ARD-LMP-001',
    );
  }

  Future<void> saveNotifyLampChange(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLampChange, value);
  }

  Future<void> saveNotifyOfflineAlert(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOfflineAlert, value);
  }

  Future<void> saveNotifyDailyReport(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDailyReport, value);
  }

  Future<void> saveActiveDeviceId(String deviceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyActiveDeviceId, deviceId);
  }
}
