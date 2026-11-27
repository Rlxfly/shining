import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/pju_provider.dart';
import 'repositories/device_repository.dart';
import 'repositories/firebase_device_repository.dart';
import 'repositories/mock_device_repository.dart';
import 'screens/main_shell.dart';
import 'services/db_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/preferences_service.dart';
import 'theme/app_theme.dart';

/// Aktifkan mode simulasi tanpa hardware dengan:
/// `flutter run --dart-define=USE_MOCK=true`
const bool kUseMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi format tanggal Bahasa Indonesia (WIB)
  await initializeDateFormatting('id_ID', null);

  if (!kUseMock) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  final DeviceRepository repository = kUseMock
      ? MockDeviceRepository()
      : FirebaseDeviceRepository();

  runApp(
    LampuJalanApp(
      repository: repository,
      isMockMode: kUseMock,
    ),
  );
}

class LampuJalanApp extends StatelessWidget {
  final DeviceRepository repository;
  final bool isMockMode;

  const LampuJalanApp({
    super.key,
    required this.repository,
    required this.isMockMode,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<PjuProvider>(
      create: (_) => PjuProvider(
        repository: repository,
        dbService: DbService(),
        preferencesService: PreferencesService(),
        locationService: LocationService(),
        notificationService: NotificationService(),
        isMockMode: isMockMode,
      )..initialize(),
      child: MaterialApp(
        title: 'Lampu Jalan Otomatis',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        home: const MainShell(),
      ),
    );
  }
}
