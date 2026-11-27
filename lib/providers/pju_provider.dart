import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/app_settings.dart';
import '../models/device_state.dart';
import '../models/history_entry.dart';
import '../repositories/device_repository.dart';
import '../services/db_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/preferences_service.dart';

/// State utama aplikasi Lampu Jalan Otomatis menggunakan Provider.
/// Mengoordinasikan stream Firebase/Mock, riwayat SQLite, notifikasi lokal,
/// GPS tiang, pengecekan offline 30 detik, dan pengukuran round-trip perintah.
class PjuProvider extends ChangeNotifier {
  final DeviceRepository repository;
  final DbService dbService;
  final PreferencesService preferencesService;
  final LocationService locationService;
  final NotificationService notificationService;
  final bool isMockMode;

  StreamSubscription<DeviceData>? _deviceSub;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _offlineWatcherTimer;

  AppSettings _settings = const AppSettings();
  DeviceData? _deviceData;
  DeviceStatus? _previousRecordedStatus;

  bool _isInitializing = true;
  bool _hasInternet = true;
  bool _isCheckingStatus = false;
  bool _isUpdatingLocation = false;
  bool _offlineAlertSentForCurrentOutage = false;

  String? _errorBanner;
  SyncStatus _syncStatus = const SyncStatus.idle();
  DeviceCommand? _lastFailedCommand;

  HistoryFilter _historyFilter = HistoryFilter.today;
  HistorySummary _historySummary = const HistorySummary(
    totalOnDuration: Duration.zero,
    autoTriggerCount: 0,
    manualTriggerCount: 0,
    entries: [],
  );
  int _totalLogCount = 0;

  PjuProvider({
    required this.repository,
    required this.dbService,
    required this.preferencesService,
    required this.locationService,
    required this.notificationService,
    required this.isMockMode,
  });

  // Getters untuk UI
  AppSettings get settings => _settings;
  DeviceData? get deviceData => _deviceData;
  DeviceStatus get status =>
      _deviceData?.status ??
      DeviceStatus(
        ldrRaw: 0,
        ldrPercent: 0,
        lamp: LampState.off,
        mode: ControlMode.auto,
        threshold: 30,
        lastSeen: DateTime.fromMillisecondsSinceEpoch(0),
      );
  DeviceInfo get info => _deviceData?.info ?? DeviceInfo.fromMap(null);
  DeviceLocation get location =>
      _deviceData?.location ?? DeviceLocation.fromMap(null);

  bool get isInitializing => _isInitializing;
  bool get hasInternet => _hasInternet;
  bool get isOffline => !isMockMode && (!_hasInternet || status.isOffline);
  bool get isDeviceHeartbeatOffline => _deviceData != null && status.isOffline;
  bool get controlsDisabled =>
      _deviceData == null || isDeviceHeartbeatOffline || (!isMockMode && !_hasInternet);

  bool get isCheckingStatus => _isCheckingStatus;
  bool get isUpdatingLocation => _isUpdatingLocation;
  String? get errorBanner => _errorBanner;
  SyncStatus get syncStatus => _syncStatus;
  DeviceCommand? get lastFailedCommand => _lastFailedCommand;

  HistoryFilter get historyFilter => _historyFilter;
  HistorySummary get historySummary => _historySummary;
  int get totalLogCount => _totalLogCount;

  /// Inisialisasi seluruh service, koneksi repository, SQLite, dan listener.
  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();

    try {
      _settings = await preferencesService.loadSettings();

      await notificationService.initialize();
      await notificationService.requestPermissions();
      await notificationService.configureDailyReportSchedule(
        enabled: _settings.notifyDailyReport,
      );

      if (isMockMode) {
        await dbService.seedMockDataIfEmpty();
      }
      await refreshHistory();

      await _initConnectivityWatcher();
      await repository.initialize();
      _subscribeToDevice(_settings.activeDeviceId);
      _startOfflineWatcher();
      _errorBanner = null;
    } catch (e) {
      _errorBanner = e.toString();
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> _initConnectivityWatcher() async {
    final connectivity = Connectivity();
    final initial = await connectivity.checkConnectivity();
    _hasInternet = _hasConnection(initial);

    _connectivitySub?.cancel();
    _connectivitySub = connectivity.onConnectivityChanged.listen((results) {
      final connected = _hasConnection(results);
      if (connected != _hasInternet) {
        _hasInternet = connected;
        if (!connected && !isMockMode) {
          _errorBanner = 'Tidak ada koneksi internet. Menampilkan data lokal.';
        } else {
          _errorBanner = null;
        }
        notifyListeners();
      }
    });
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  void _subscribeToDevice(String deviceId) {
    _deviceSub?.cancel();
    _previousRecordedStatus = null;

    _deviceSub = repository.watchDevice(deviceId).listen(
      (data) async {
        _deviceData = data;
        _errorBanner = null;

        // Reset peringatan offline jika perangkat kembali mengirim heartbeat
        if (!data.status.isOffline) {
          if (_offlineAlertSentForCurrentOutage) {
            _offlineAlertSentForCurrentOutage = false;
            await notificationService.cancelOfflineWarning();
          }
        }

        await _recordStatusTransitionIfChanged(data.status);
        notifyListeners();
      },
      onError: (Object error) {
        _errorBanner = 'Gagal terhubung ke stream perangkat: $error';
        notifyListeners();
      },
    );
  }

  void _startOfflineWatcher() {
    _offlineWatcherTimer?.cancel();
    // Cek berkala setiap 5 detik untuk deteksi offline > 30 detik & alert > 10 menit
    _offlineWatcherTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (_deviceData == null) return;

      final currentStatus = _deviceData!.status;
      if (currentStatus.isOfflineOver10Minutes &&
          _settings.notifyOfflineAlert &&
          !_offlineAlertSentForCurrentOutage) {
        _offlineAlertSentForCurrentOutage = true;
        final mins = DateTime.now().difference(currentStatus.lastSeen).inMinutes;
        await notificationService.showOfflineWarning(
          deviceId: _settings.activeDeviceId,
          offlineMinutes: mins,
        );
      }

      notifyListeners();
    });
  }

  /// Mencatat setiap perubahan status lampu atau mode ke tabel SQLite `riwayat`
  /// dan memicu notifikasi lokal jika diaktifkan.
  Future<void> _recordStatusTransitionIfChanged(DeviceStatus next) async {
    final prev = _previousRecordedStatus;
    _previousRecordedStatus = next;

    // Abaikan snapshot pertama saat aplikasi baru dibuka
    if (prev == null) return;

    final lampChanged = prev.lamp != next.lamp;
    final modeChanged = prev.mode != next.mode;
    if (!lampChanged && !modeChanged) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final trigger = next.mode == ControlMode.manual
        ? TriggerSource.manual
        : TriggerSource.otomatis;

    if (lampChanged) {
      final isOn = next.lamp == LampState.on;
      final entry = HistoryEntry(
        waktu: nowMs,
        jenis: isOn ? HistoryEventType.menyala : HistoryEventType.padam,
        lampu: next.lamp.wireValue,
        mode: next.mode.wireValue,
        ldrPersen: next.ldrPercent,
        pemicu: trigger,
        keterangan: next.mode == ControlMode.auto
            ? (isOn
                ? 'Sensor LDR menyalakan lampu (${next.ldrPercent}% <= ${next.threshold}%)'
                : 'Sensor LDR memadamkan lampu (${next.ldrPercent}% > ${next.threshold}%)')
            : (isOn
                ? 'Lampu dinyalakan secara manual melalui aplikasi'
                : 'Lampu dipadamkan secara manual melalui aplikasi'),
      );
      await dbService.insertEntry(entry);

      if (_settings.notifyLampChange) {
        await notificationService.showLampChange(
          isLampOn: isOn,
          ldrPercent: next.ldrPercent,
          modeLabel: next.mode.label,
        );
      }
    } else if (modeChanged) {
      final entry = HistoryEntry(
        waktu: nowMs,
        jenis: HistoryEventType.mode,
        lampu: next.lamp.wireValue,
        mode: next.mode.wireValue,
        ldrPersen: next.ldrPercent,
        pemicu: TriggerSource.manual,
        keterangan: 'Mode kendali diubah menjadi ${next.mode.label}',
      );
      await dbService.insertEntry(entry);
    }

    await refreshHistory();
  }

  /// Memperbarui ringkasan dan jumlah log dari SQLite lokal.
  Future<void> refreshHistory() async {
    _historySummary = await dbService.getSummary(_historyFilter);
    _totalLogCount = await dbService.getTotalLogCount();
    notifyListeners();
  }

  Future<void> setHistoryFilter(HistoryFilter filter) async {
    if (_historyFilter == filter) return;
    _historyFilter = filter;
    await refreshHistory();
  }

  /// Membaca status terbaru sekali dari Firebase/Mock.
  Future<String?> checkStatusNow() async {
    if (!isMockMode && !_hasInternet) {
      return 'Tidak ada koneksi internet untuk memeriksa status.';
    }
    _isCheckingStatus = true;
    notifyListeners();

    try {
      final latest = await repository.fetchStatusOnce(_settings.activeDeviceId);
      _deviceData = latest;
      await _recordStatusTransitionIfChanged(latest.status);
      _errorBanner = null;
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      _isCheckingStatus = false;
      notifyListeners();
    }
  }

  /// Mengirim perintah ganti mode (AUTO / MANUAL).
  Future<bool> changeMode(ControlMode mode) async {
    HapticFeedback.selectionClick();
    final cmd = DeviceCommand(
      id: _generateCommandId(),
      mode: mode,
    );
    return _dispatchCommand(cmd);
  }

  /// Mengirim perintah nyala/padam lampu (dengan HapticFeedback).
  Future<bool> setLamp(LampState targetLamp) async {
    HapticFeedback.mediumImpact();
    final cmd = DeviceCommand(
      id: _generateCommandId(),
      lamp: targetLamp,
    );
    return _dispatchCommand(cmd);
  }

  /// Mengirim perintah kalibrasi ambang cahaya (0-100%) dengan HapticFeedback.
  Future<bool> sendThresholdCalibration(int threshold) async {
    HapticFeedback.mediumImpact();
    final cmd = DeviceCommand(
      id: _generateCommandId(),
      threshold: threshold.clamp(0, 100),
    );
    return _dispatchCommand(cmd);
  }

  /// Mengirim ulang perintah terakhir yang gagal atau timeout.
  Future<bool> retryLastCommand() async {
    final prev = _lastFailedCommand;
    if (prev == null) return false;
    final retried = DeviceCommand(
      id: _generateCommandId(),
      lamp: prev.lamp,
      mode: prev.mode,
      threshold: prev.threshold,
    );
    return _dispatchCommand(retried);
  }

  Future<bool> _dispatchCommand(DeviceCommand command) async {
    if (!isMockMode && !_hasInternet) {
      _lastFailedCommand = command;
      _syncStatus = SyncStatus(
        phase: SyncPhase.error,
        message: 'Tidak ada koneksi internet. Perintah gagal dikirim.',
        commandId: command.id,
      );
      notifyListeners();
      return false;
    }

    _lastFailedCommand = null;
    _syncStatus = SyncStatus(
      phase: SyncPhase.sending,
      message: 'Mengirim perintah "${command.humanSummary}" ke Arduino...',
      commandId: command.id,
    );
    notifyListeners();

    try {
      final roundTrip = await repository.sendCommand(
        _settings.activeDeviceId,
        command,
      );
      final secondsText =
          (roundTrip.inMilliseconds / 1000).toStringAsFixed(1).replaceAll('.', ',');

      _syncStatus = SyncStatus(
        phase: SyncPhase.success,
        message:
            'Perintah berhasil dikirim ke Firebase & dieksekusi oleh Arduino (respon: $secondsText detik)',
        roundTrip: roundTrip,
        commandId: command.id,
      );
      notifyListeners();
      return true;
    } on CommandTimeoutException catch (e) {
      _lastFailedCommand = command;
      _syncStatus = SyncStatus(
        phase: SyncPhase.timeout,
        message: e.message,
        commandId: command.id,
      );
      notifyListeners();
      return false;
    } catch (e) {
      _lastFailedCommand = command;
      _syncStatus = SyncStatus(
        phase: SyncPhase.error,
        message: e.toString(),
        commandId: command.id,
      );
      notifyListeners();
      return false;
    }
  }

  /// Memperbarui koordinat GPS tiang PJU menggunakan posisi ponsel saat ini.
  Future<LocationFetchResult> updatePoleGpsLocation() async {
    _isUpdatingLocation = true;
    notifyListeners();

    try {
      final result = await locationService.getCurrentPoleLocation(
        fallbackLabel: location.label,
      );
      if (result.isSuccess && result.location != null) {
        if (!isMockMode && !_hasInternet) {
          return const LocationFetchResult(
            errorMessage:
                'Koordinat terbaca, namun tidak ada internet untuk menyimpan ke Firebase.',
          );
        }
        await repository.updateLocation(
          _settings.activeDeviceId,
          result.location!,
        );
      }
      return result;
    } catch (e) {
      return LocationFetchResult(
        errorMessage: 'Gagal menyimpan lokasi tiang: $e',
      );
    } finally {
      _isUpdatingLocation = false;
      notifyListeners();
    }
  }

  /// Menyimpan saklar notifikasi perubahan lampu.
  Future<void> setNotifyLampChange(bool enabled) async {
    _settings = _settings.copyWith(notifyLampChange: enabled);
    await preferencesService.saveNotifyLampChange(enabled);
    notifyListeners();
  }

  /// Menyimpan saklar notifikasi peringatan offline > 10 menit.
  Future<void> setNotifyOfflineAlert(bool enabled) async {
    _settings = _settings.copyWith(notifyOfflineAlert: enabled);
    await preferencesService.saveNotifyOfflineAlert(enabled);
    if (!enabled) {
      await notificationService.cancelOfflineWarning();
    }
    notifyListeners();
  }

  /// Menyimpan saklar notifikasi laporan harian terjadwal pukul 07.00.
  Future<void> setNotifyDailyReport(bool enabled) async {
    _settings = _settings.copyWith(notifyDailyReport: enabled);
    await preferencesService.saveNotifyDailyReport(enabled);
    await notificationService.configureDailyReportSchedule(enabled: enabled);
    notifyListeners();
  }

  /// Mengganti ID perangkat aktif (mis. jika ada beberapa tiang).
  Future<void> changeActiveDeviceId(String newDeviceId) async {
    final cleaned = newDeviceId.trim();
    if (cleaned.isEmpty || cleaned == _settings.activeDeviceId) return;
    _settings = _settings.copyWith(activeDeviceId: cleaned);
    await preferencesService.saveActiveDeviceId(cleaned);
    _subscribeToDevice(cleaned);
    notifyListeners();
  }

  /// Membuat ringkasan laporan teks dan membagikannya lewat `share_plus`.
  Future<void> shareActivityReport() async {
    final text = buildReportText();
    await Share.share(
      text,
      subject: 'Laporan Lampu Jalan Otomatis (${_settings.activeDeviceId})',
    );
  }

  String buildReportText() {
    final dateFmt = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
    final timeFmt = DateFormat('HH:mm', 'id_ID');
    final now = DateTime.now();

    final buffer = StringBuffer()
      ..writeln('LAPORAN MONITORING LAMPU JALAN OTOMATIS')
      ..writeln('Tanggal: ${dateFmt.format(now)} WIB')
      ..writeln('Perangkat: ${_settings.activeDeviceId}')
      ..writeln('Lokasi: ${location.label} (${location.lat}, ${location.lng})')
      ..writeln(
        'Status saat ini: ${status.lamp.label} | Mode: ${status.mode.label} | Cahaya: ${status.ldrPercent}% (Ambang ${status.threshold}%)',
      )
      ..writeln()
      ..writeln('RINGKASAN (${_historyFilter.label.toUpperCase()}):')
      ..writeln('- Total waktu menyala: ${_historySummary.formattedDuration}')
      ..writeln('- Pemicu otomatis: ${_historySummary.autoTriggerCount}x')
      ..writeln('- Kendali manual: ${_historySummary.manualTriggerCount}x')
      ..writeln()
      ..writeln('KEJADIAN TERBARU:');

    if (_historySummary.entries.isEmpty) {
      buffer.writeln('- Belum ada kejadian tercatat pada rentang ini.');
    } else {
      for (final entry in _historySummary.entries.take(5)) {
        buffer.writeln(
          '- ${timeFmt.format(entry.timestamp)} WIB | ${entry.jenis.label} | ${entry.pemicu.label} | LDR ${entry.ldrPersen}%',
        );
      }
    }

    return buffer.toString().trim();
  }

  String _generateCommandId() =>
      'cmd-${DateTime.now().millisecondsSinceEpoch}';

  @override
  void dispose() {
    _deviceSub?.cancel();
    _connectivitySub?.cancel();
    _offlineWatcherTimer?.cancel();
    repository.dispose();
    super.dispose();
  }
}
