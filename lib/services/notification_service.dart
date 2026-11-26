import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/device_status.dart';

/// Layanan notifikasi lokal untuk memberi tahu status lampu dan kondisi koneksi.
class NotificationService {
  NotificationService._internal();

  /// Singleton instance [NotificationService].
  static final NotificationService instance = NotificationService._internal();

  static const String _channelId = 'lampu_jalan_status_channel';
  static const String _channelName = 'Status Lampu Jalan';
  static const String _channelDesc =
      'Pemberitahuan saat lampu jalan menyala, padam, atau koneksi terputus.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  int _nextNotificationId = 1;

  /// Menginisialisasi plugin notifikasi lokal.
  Future<void> init() async {
    if (_initialized || kIsWeb) return;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );

      await _plugin.initialize(initSettings);

      if (Platform.isAndroid) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDesc,
            importance: Importance.high,
          ),
        );
      }

      _initialized = true;
    } catch (e) {
      debugPrint('Gagal inisialisasi notifikasi: $e');
    }
  }

  /// Meminta izin notifikasi pada Android 13+ (API 33+) dan platform terkait.
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      if (Platform.isAndroid) {
        final status = await Permission.notification.request();
        return status.isGranted;
      }
      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Menampilkan notifikasi perubahan status lampu (menyala/padam).
  Future<void> showLampStatusNotification({
    required bool isLampOn,
    required LampMode mode,
    required int ldrValue,
  }) async {
    if (!_initialized || kIsWeb) return;

    final title = isLampOn ? 'Lampu Jalan Menyala' : 'Lampu Jalan Padam';
    final modeText = mode == LampMode.auto ? 'Mode Otomatis' : 'Mode Manual';
    final condition = isLampOn ? 'kondisi gelap' : 'kondisi terang';
    final body = '$modeText • Nilai LDR: $ldrValue ($condition)';

    await _show(title: title, body: body);
  }

  /// Menampilkan notifikasi saat koneksi Bluetooth ke modul HC-05/HC-06 terputus.
  Future<void> showDisconnectedNotification(String deviceName) async {
    if (!_initialized || kIsWeb) return;

    await _show(
      title: 'Koneksi Bluetooth Terputus',
      body: 'Perangkat $deviceName tidak lagi terhubung ke aplikasi.',
    );
  }

  Future<void> _show({
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    try {
      await _plugin.show(
        _nextNotificationId++,
        title,
        body,
        details,
      );
    } catch (e) {
      debugPrint('Gagal menampilkan notifikasi: $e');
    }
  }
}
