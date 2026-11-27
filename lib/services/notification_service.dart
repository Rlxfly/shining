import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Layanan notifikasi lokal untuk:
/// 1. Perubahan status lampu menyala/padam
/// 2. Peringatan jika Arduino/ESP8266 offline lebih dari 10 menit
/// 3. Ringkasan laporan harian terjadwal pukul 07.00 WIB
class NotificationService {
  static const int _idLampChange = 101;
  static const int _idOfflineAlert = 102;
  static const int _idDailyReport = 201;

  static const String _channelAlertsId = 'pju_status_alerts';
  static const String _channelAlertsName = 'Status & Peringatan PJU';
  static const String _channelDailyId = 'pju_daily_report';
  static const String _channelDailyName = 'Ringkasan Harian PJU';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {
      // Fallback ke zona lokal bawaan jika Asia/Jakarta tidak ditemukan
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );

    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  /// Meminta izin POST_NOTIFICATIONS pada Android 13+.
  Future<bool> requestPermissions() async {
    await initialize();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      return granted ?? true;
    }
    return true;
  }

  /// Menampilkan notifikasi saat lampu menyala atau padam.
  Future<void> showLampChange({
    required bool isLampOn,
    required int ldrPercent,
    required String modeLabel,
  }) async {
    await initialize();
    final title = isLampOn ? 'Lampu Jalan Menyala' : 'Lampu Jalan Padam';
    final body = isLampOn
        ? 'Lampu aktif ($modeLabel) dengan intensitas cahaya $ldrPercent%.'
        : 'Lampu dipadamkan ($modeLabel) pada intensitas cahaya $ldrPercent%.';

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelAlertsId,
        _channelAlertsName,
        channelDescription: 'Pemberitahuan otomatis saat lampu jalan berubah status.',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(_idLampChange, title, body, details);
  }

  /// Menampilkan peringatan ketika perangkat offline lebih dari 10 menit.
  Future<void> showOfflineWarning({
    required String deviceId,
    required int offlineMinutes,
  }) async {
    await initialize();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelAlertsId,
        _channelAlertsName,
        channelDescription: 'Pemberitahuan otomatis saat perangkat PJU terputus.',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      _idOfflineAlert,
      'Perangkat $deviceId Offline',
      'Tidak ada heartbeat dari ESP8266 selama $offlineMinutes menit. Periksa Wi-Fi atau catu daya tiang.',
      details,
    );
  }

  Future<void> cancelOfflineWarning() async {
    await initialize();
    await _plugin.cancel(_idOfflineAlert);
  }

  /// Mengatur atau membatalkan jadwal pengingat laporan harian pukul 07.00.
  Future<void> configureDailyReportSchedule({required bool enabled}) async {
    await initialize();
    await _plugin.cancel(_idDailyReport);

    if (!enabled) return;

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      7,
      0,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelDailyId,
        _channelDailyName,
        channelDescription: 'Ringkasan aktivitas Lampu Jalan Otomatis setiap pukul 07.00.',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _plugin.zonedSchedule(
        _idDailyReport,
        'Ringkasan Laporan PJU Pagi Ini',
        'Buka aplikasi Lampu Jalan Otomatis untuk melihat durasi menyala semalam dan bagikan laporan harian.',
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Fallback ke penjadwalan inexact apabila izin exact alarm belum diberikan
      await _plugin.zonedSchedule(
        _idDailyReport,
        'Ringkasan Laporan PJU Pagi Ini',
        'Buka aplikasi Lampu Jalan Otomatis untuk melihat durasi menyala semalam dan bagikan laporan harian.',
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }
}
