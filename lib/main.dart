import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'providers/lamp_provider.dart';
import 'providers/riwayat_provider.dart';
import 'providers/settings_provider.dart';
import 'repositories/riwayat_repository.dart';
import 'screens/main_navigation_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi format tanggal Indonesia dan notifikasi lokal sebelum aplikasi berjalan.
  await initializeDateFormatting('id_ID');
  await NotificationService.instance.init();

  final settingsProvider = SettingsProvider();
  await settingsProvider.loadSettings();

  final riwayatRepository = SqliteRiwayatRepository();
  final riwayatProvider = RiwayatProvider(repository: riwayatRepository);
  await riwayatProvider.loadRiwayat();

  final lampProvider = LampProvider(
    settingsProvider: settingsProvider,
    riwayatProvider: riwayatProvider,
  );
  // Jalankan koneksi awal / auto-reconnect tanpa menghambat render frame pertama.
  lampProvider.initialize();

  runApp(
    LampuJalanApp(
      settingsProvider: settingsProvider,
      riwayatProvider: riwayatProvider,
      lampProvider: lampProvider,
    ),
  );
}

/// Root widget aplikasi mobile "Lampu Jalan Otomatis".
class LampuJalanApp extends StatelessWidget {
  /// Membuat [LampuJalanApp] dengan provider yang telah disiapkan.
  const LampuJalanApp({
    super.key,
    required this.settingsProvider,
    required this.riwayatProvider,
    required this.lampProvider,
  });

  /// Provider pengaturan aplikasi.
  final SettingsProvider settingsProvider;

  /// Provider data laporan dan SQLite riwayat.
  final RiwayatProvider riwayatProvider;

  /// Provider koneksi Bluetooth/simulasi dan status lampu jalan.
  final LampProvider lampProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settingsProvider),
        ChangeNotifierProvider<RiwayatProvider>.value(value: riwayatProvider),
        ChangeNotifierProvider<LampProvider>.value(value: lampProvider),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'Lampu Jalan Otomatis',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: settings.themeMode,
            locale: const Locale('id', 'ID'),
            supportedLocales: const <Locale>[
              Locale('id', 'ID'),
            ],
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const MainNavigationScreen(),
          );
        },
      ),
    );
  }
}
