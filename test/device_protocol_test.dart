import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lampu_jalan_otomatis/models/bluetooth_device_info.dart';
import 'package:lampu_jalan_otomatis/models/device_status.dart';
import 'package:lampu_jalan_otomatis/models/riwayat_item.dart';
import 'package:lampu_jalan_otomatis/services/bluetooth_service.dart';
import 'package:lampu_jalan_otomatis/services/report_service.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('DeviceStatus protocol parser', () {
    test('berhasil mem-parsing format STATUS valid dari Arduino', () {
      final parsed = DeviceStatus.tryParseProtocolLine(
        'STATUS,LDR=312,LAMP=ON,MODE=AUTO,THR=500\r\n',
      );

      expect(parsed, isNotNull);
      expect(parsed!.ldrValue, 312);
      expect(parsed.isLampOn, isTrue);
      expect(parsed.mode, LampMode.auto);
      expect(parsed.threshold, 500);
      expect(parsed.isDark, isTrue);
      expect(parsed.lightConditionLabel, 'Gelap');
    });

    test('mengembalikan null untuk baris serial tidak lengkap atau acak', () {
      expect(DeviceStatus.tryParseProtocolLine('OK'), isNull);
      expect(DeviceStatus.tryParseProtocolLine('STATUS,LDR=abc'), isNull);
      expect(DeviceStatus.tryParseProtocolLine(''), isNull);
    });
  });

  group('MockDeviceService', () {
    late MockDeviceService mockService;

    setUp(() async {
      mockService = MockDeviceService(initialThreshold: 500);
      await mockService.connect(
        const BluetoothDeviceInfo(name: 'Mock', address: '00:11:22:33:44:55'),
      );
    });

    tearDown(() {
      mockService.dispose();
    });

    test('LAMP:ON dan LAMP:OFF otomatis mengubah mode ke MANUAL', () async {
      final onStatus = await mockService.setLamp(true);
      expect(onStatus.isLampOn, isTrue);
      expect(onStatus.mode, LampMode.manual);

      final offStatus = await mockService.setLamp(false);
      expect(offStatus.isLampOn, isFalse);
      expect(offStatus.mode, LampMode.manual);
    });

    test('MODE:AUTO menyalakan lampu ketika LDR di bawah ambang batas', () async {
      mockService.setSimulatedLdr(250);
      final status = await mockService.setMode(LampMode.auto);
      expect(status.mode, LampMode.auto);
      expect(status.isLampOn, isTrue);
    });
  });

  group('ReportService analytics', () {
    final reportService = ReportService();

    test('menghitung durasi menyala, rata-rata LDR, dan jam puncak', () {
      final base = DateTime(2026, 11, 27, 18, 0);
      final items = <RiwayatItem>[
        RiwayatItem(
          id: 1,
          waktu: base,
          nilaiLdr: 200,
          statusLampu: 'ON',
          mode: 'AUTO',
          kejadian: 'Lampu menyala otomatis',
        ),
        RiwayatItem(
          id: 2,
          waktu: base.add(const Duration(minutes: 30)),
          nilaiLdr: 240,
          statusLampu: 'ON',
          mode: 'AUTO',
          kejadian: 'Pembaruan berkala',
        ),
        RiwayatItem(
          id: 3,
          waktu: base.add(const Duration(minutes: 45)),
          nilaiLdr: 760,
          statusLampu: 'OFF',
          mode: 'AUTO',
          kejadian: 'Lampu padam otomatis',
        ),
      ];

      final summary = reportService.calculateSummary(
        items,
        range: ReportRange.today,
        now: base.add(const Duration(minutes: 60)),
      );

      expect(summary.totalOnDuration, const Duration(minutes: 45));
      expect(summary.averageLdr, closeTo(400.0, 0.01));
      expect(summary.peakHour, 18);

      final text = reportService.buildTextReport(
        summary: summary,
        recentItems: items.reversed.toList(),
        generatedAt: base.add(const Duration(hours: 1)),
      );
      expect(text, contains('LAPORAN LAMPU JALAN OTOMATIS'));
      expect(text, contains('45 mnt'));

      final csv = reportService.buildCsvContent(items);
      expect(csv, contains('id,waktu_iso8601,nilai_ldr,status_lampu,mode,kejadian'));
      expect(csv, contains('"Lampu menyala otomatis"'));
    });
  });
}
