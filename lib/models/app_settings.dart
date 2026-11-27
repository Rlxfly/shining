/// Pengaturan pengguna yang disimpan lokal di SharedPreferences.
class AppSettings {
  final bool notifyLampChange;
  final bool notifyOfflineAlert;
  final bool notifyDailyReport;
  final String activeDeviceId;

  const AppSettings({
    this.notifyLampChange = true,
    this.notifyOfflineAlert = true,
    this.notifyDailyReport = true,
    this.activeDeviceId = 'ARD-LMP-001',
  });

  AppSettings copyWith({
    bool? notifyLampChange,
    bool? notifyOfflineAlert,
    bool? notifyDailyReport,
    String? activeDeviceId,
  }) {
    return AppSettings(
      notifyLampChange: notifyLampChange ?? this.notifyLampChange,
      notifyOfflineAlert: notifyOfflineAlert ?? this.notifyOfflineAlert,
      notifyDailyReport: notifyDailyReport ?? this.notifyDailyReport,
      activeDeviceId: activeDeviceId ?? this.activeDeviceId,
    );
  }
}
