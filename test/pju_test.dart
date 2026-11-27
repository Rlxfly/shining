import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lampu_jalan_otomatis/models/device_state.dart';
import 'package:lampu_jalan_otomatis/models/history_entry.dart';
import 'package:lampu_jalan_otomatis/repositories/mock_device_repository.dart';
import 'package:lampu_jalan_otomatis/services/db_service.dart';
import 'package:lampu_jalan_otomatis/theme/app_theme.dart';
import 'package:lampu_jalan_otomatis/widgets/hero_status_card.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });
  group('Model & Protokol Serial Arduino', () {
    test('Deteksi offline aktif jika last_seen lebih dari 30 detik', () {
      final onlineStatus = DeviceStatus(
        ldrRaw: 312,
        ldrPercent: 30,
        lamp: LampState.on,
        mode: ControlMode.auto,
        threshold: 30,
        lastSeen: DateTime.now().subtract(const Duration(seconds: 10)),
      );
      final offlineStatus = onlineStatus.copyWith(
        lastSeen: DateTime.now().subtract(const Duration(seconds: 45)),
      );

      expect(onlineStatus.isOffline, isFalse);
      expect(offlineStatus.isOffline, isTrue);
    });

    test('MockDeviceRepository: perintah LAMP:ON otomatis ubah mode ke MANUAL',
        () async {
      final repo = MockDeviceRepository();
      await repo.initialize();

      final rtt = await repo.sendCommand(
        'ARD-LMP-001',
        const DeviceCommand(id: 'cmd-test-1', lamp: LampState.on),
      );
      final updated = await repo.fetchStatusOnce('ARD-LMP-001');

      expect(rtt.inMilliseconds, greaterThanOrEqualTo(300));
      expect(updated.status.lamp, LampState.on);
      expect(updated.status.mode, ControlMode.manual);
      expect(updated.ackCommandId, 'cmd-test-1');

      repo.dispose();
    });
  });

  group('Perhitungan Durasi SQLite Riwayat', () {
    test('Menghitung total durasi menyala dari pasangan MENYALA-PADAM', () {
      final start = DateTime(2026, 11, 27, 0, 0);
      final end = DateTime(2026, 11, 27, 10, 0);

      final entries = [
        HistoryEntry(
          waktu: DateTime(2026, 11, 27, 5, 56).millisecondsSinceEpoch,
          jenis: HistoryEventType.padam,
          lampu: 'OFF',
          mode: 'AUTO',
          ldrPersen: 60,
          pemicu: TriggerSource.otomatis,
          keterangan: 'Terang',
        ),
        HistoryEntry(
          waktu: DateTime(2026, 11, 27, 7, 0).millisecondsSinceEpoch,
          jenis: HistoryEventType.menyala,
          lampu: 'ON',
          mode: 'MANUAL',
          ldrPersen: 60,
          pemicu: TriggerSource.manual,
          keterangan: 'Uji nyala',
        ),
        HistoryEntry(
          waktu: DateTime(2026, 11, 27, 7, 30).millisecondsSinceEpoch,
          jenis: HistoryEventType.padam,
          lampu: 'OFF',
          mode: 'MANUAL',
          ldrPersen: 60,
          pemicu: TriggerSource.manual,
          keterangan: 'Uji padam',
        ),
      ];

      // initialLampOn = true berarti sudah menyala sejak 00:00 sampai 05:56 (5j 56m) + 30m = 6j 26m
      final summary = DbService.computeSummary(
        entries: entries,
        rangeStart: start,
        rangeEnd: end,
        initialLampOn: true,
      );

      expect(summary.totalOnDuration, const Duration(hours: 6, minutes: 26));
      expect(summary.autoTriggerCount, 1);
      expect(summary.manualTriggerCount, 2);
      expect(summary.formattedDuration, '6 j 26 m');
    });
  });

  testWidgets('HeroStatusCard menampilkan status Menyala dan label Ambang',
      (WidgetTester tester) async {
    final status = DeviceStatus(
      ldrRaw: 312,
      ldrPercent: 25,
      lamp: LampState.on,
      mode: ControlMode.auto,
      threshold: 30,
      lastSeen: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: HeroStatusCard(status: status, isOffline: false),
        ),
      ),
    );

    expect(find.text('Menyala'), findsOneWidget);
    expect(find.text('Ambang 30%'), findsOneWidget);
  });
}
