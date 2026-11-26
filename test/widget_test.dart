import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lampu_jalan_otomatis/main.dart';
import 'package:lampu_jalan_otomatis/models/riwayat_item.dart';
import 'package:lampu_jalan_otomatis/providers/lamp_provider.dart';
import 'package:lampu_jalan_otomatis/providers/riwayat_provider.dart';
import 'package:lampu_jalan_otomatis/providers/settings_provider.dart';
import 'package:lampu_jalan_otomatis/repositories/riwayat_repository.dart';
import 'package:lampu_jalan_otomatis/services/bluetooth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRiwayatRepository implements RiwayatRepository {
  final List<RiwayatItem> _items = <RiwayatItem>[];
  int _nextId = 1;

  @override
  Future<void> clearAllRiwayat() async => _items.clear();

  @override
  Future<List<RiwayatItem>> fetchAllRiwayat() async =>
      List<RiwayatItem>.from(_items.reversed);

  @override
  Future<List<RiwayatItem>> fetchRiwayat({
    required DateTime from,
    required DateTime to,
  }) async {
    return _items
        .where(
          (item) => !item.waktu.isBefore(from) && !item.waktu.isAfter(to),
        )
        .toList()
        .reversed
        .toList();
  }

  @override
  Future<int> saveRiwayat(RiwayatItem item) async {
    final id = _nextId++;
    _items.add(
      RiwayatItem(
        id: id,
        waktu: item.waktu,
        nilaiLdr: item.nilaiLdr,
        statusLampu: item.statusLampu,
        mode: item.mode,
        kejadian: item.kejadian,
      ),
    );
    return id;
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('Menampilkan 3 tab navigasi dan kontrol mode simulasi', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'mode_simulasi': true,
    });

    final settingsProvider = SettingsProvider();
    await settingsProvider.loadSettings();

    final riwayatProvider = RiwayatProvider(
      repository: _FakeRiwayatRepository(),
    );
    await riwayatProvider.loadRiwayat();

    final mockDevice = MockDeviceService(initialThreshold: 500);
    final lampProvider = LampProvider(
      settingsProvider: settingsProvider,
      riwayatProvider: riwayatProvider,
      overrideDeviceService: mockDevice,
    );

    await tester.pumpWidget(
      LampuJalanApp(
        settingsProvider: settingsProvider,
        riwayatProvider: riwayatProvider,
        lampProvider: lampProvider,
      ),
    );

    await lampProvider.initialize();
    await tester.pumpAndSettle();

    expect(find.text('Lampu Jalan Otomatis'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Dikendalikan sensor LDR'), findsOneWidget);

    // Pindah ke tab Laporan lalu Pengaturan.
    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan & Riwayat'), findsOneWidget);

    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Ambang Batas Cahaya (LDR)'), findsOneWidget);

    // Lepaskan widget tree lebih dulu sebelum dispose provider agar removeListener tidak error.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    lampProvider.dispose();
    riwayatProvider.dispose();
    settingsProvider.dispose();
    mockDevice.dispose();
  });
}
