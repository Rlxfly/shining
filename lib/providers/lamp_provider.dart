import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/bluetooth_device_info.dart';
import '../models/device_status.dart';
import '../models/riwayat_item.dart';
import '../services/bluetooth_service.dart';
import '../services/notification_service.dart';
import 'riwayat_provider.dart';
import 'settings_provider.dart';

/// Provider utama yang mengelola koneksi perangkat, status real-time lampu jalan,
/// polling otomatis tiap 5 detik, penyimpanan riwayat tiap 5 menit, dan notifikasi.
class LampProvider extends ChangeNotifier {
  /// Membuat [LampProvider] dengan ketergantungan [SettingsProvider],
  /// [RiwayatProvider], dan opsional [DeviceService] khusus untuk pengujian.
  LampProvider({
    required SettingsProvider settingsProvider,
    required RiwayatProvider riwayatProvider,
    NotificationService? notificationService,
    DeviceService? overrideDeviceService,
  })  : _settingsProvider = settingsProvider,
        _riwayatProvider = riwayatProvider,
        _notificationService =
            notificationService ?? NotificationService.instance,
        _overrideDeviceService = overrideDeviceService;

  final SettingsProvider _settingsProvider;
  final RiwayatProvider _riwayatProvider;
  final NotificationService _notificationService;
  final DeviceService? _overrideDeviceService;

  DeviceService? _deviceService;
  StreamSubscription<DeviceConnectionStatus>? _connSub;
  StreamSubscription<DeviceStatus>? _statusSub;
  StreamSubscription<DeviceError>? _errorSub;

  Timer? _pollingTimer;
  Timer? _historyTimer;

  DeviceConnectionStatus _connectionStatus =
      DeviceConnectionStatus.disconnected;
  DeviceStatus? _latestStatus;
  DeviceError? _activeError;
  List<BluetoothDeviceInfo> _pairedDevices = const <BluetoothDeviceInfo>[];

  bool _isBusy = false;
  bool _isLoadingDevices = false;
  bool _isPollingRequest = false;
  bool _isInitialized = false;
  bool _lastDisconnectWasManual = false;

  Future<void> Function()? _lastFailedAction;

  /// Status koneksi perangkat saat ini.
  DeviceConnectionStatus get connectionStatus => _connectionStatus;

  /// Data status Arduino terbaru (LDR, lampu, mode, ambang batas, waktu pembaruan).
  DeviceStatus? get latestStatus => _latestStatus;

  /// Error terbaru untuk ditampilkan pada banner error dengan tombol "Coba lagi".
  DeviceError? get activeError => _activeError;

  /// Daftar perangkat Bluetooth yang sudah dipasangkan.
  List<BluetoothDeviceInfo> get pairedDevices => _pairedDevices;

  /// Informasi perangkat yang sedang terhubung saat ini.
  BluetoothDeviceInfo? get connectedDevice => _deviceService?.connectedDevice;

  /// Apakah proses koneksi atau perintah kontrol sedang berjalan.
  bool get isBusy => _isBusy;

  /// Apakah sedang memuat daftar perangkat yang dipasangkan.
  bool get isLoadingDevices => _isLoadingDevices;

  /// Apakah mode simulasi sedang aktif.
  bool get isSimulationMode => _settingsProvider.settings.simulationMode;

  /// Nilai ambang batas efektif (dari perangkat jika terhubung, atau dari pengaturan).
  int get effectiveThreshold =>
      _latestStatus?.threshold ?? _settingsProvider.settings.threshold;

  /// Menginisialisasi layanan perangkat dan mencoba sambung ulang otomatis.
  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;

    _attachService(
      _createServiceForMode(_settingsProvider.settings.simulationMode),
    );

    if (_settingsProvider.settings.simulationMode) {
      await _connectSimulatedDevice();
    } else {
      await tryAutoReconnect();
    }
  }

  DeviceService _createServiceForMode(bool simulation) {
    if (_overrideDeviceService != null) {
      return _overrideDeviceService;
    }
    if (simulation) {
      return MockDeviceService(
        initialThreshold: _settingsProvider.settings.threshold,
      );
    }
    return BluetoothDeviceService();
  }

  void _attachService(DeviceService service) {
    _stopTimers();
    _connSub?.cancel();
    _statusSub?.cancel();
    _errorSub?.cancel();
    if (_deviceService != null && _deviceService != _overrideDeviceService) {
      _deviceService!.dispose();
    }

    _deviceService = service;
    _connectionStatus = service.currentConnectionStatus;

    _connSub = service.connectionStream.listen((status) {
      final previous = _connectionStatus;
      _connectionStatus = status;

      if (status == DeviceConnectionStatus.connected) {
        _activeError = null;
        _startTimers();
      } else {
        _stopTimers();
        if (previous == DeviceConnectionStatus.connected &&
            !_lastDisconnectWasManual &&
            _settingsProvider.settings.notificationsEnabled) {
          final name = _settingsProvider.settings.lastDeviceName ?? 'HC-05';
          _notificationService.showDisconnectedNotification(name);
        }
        _lastDisconnectWasManual = false;
      }
      notifyListeners();
    });

    _statusSub = service.statusStream.listen(_handleIncomingStatus);

    _errorSub = service.errorStream.listen((error) {
      _activeError = error;
      notifyListeners();
    });
  }

  /// Mengganti layanan antara mode nyata (Bluetooth Classic) dan mode simulasi.
  Future<void> setSimulationMode(bool enabled) async {
    await _settingsProvider.setSimulationMode(enabled);
    _lastDisconnectWasManual = true;
    await _deviceService?.disconnect();

    _latestStatus = null;
    _activeError = null;
    _pairedDevices = const <BluetoothDeviceInfo>[];

    _attachService(_createServiceForMode(enabled));
    notifyListeners();

    if (enabled) {
      await _connectSimulatedDevice();
    }
  }

  Future<void> _connectSimulatedDevice() async {
    final devices = await loadPairedDevices();
    if (devices.isNotEmpty) {
      await connectToDevice(devices.first, saveAsLastDevice: false);
    }
  }

  /// Menyambung ulang otomatis ke perangkat Bluetooth terakhir yang pernah dipakai.
  Future<void> tryAutoReconnect() async {
    final settings = _settingsProvider.settings;
    if (settings.simulationMode) return;
    if (settings.lastDeviceAddress == null ||
        settings.lastDeviceAddress!.isEmpty) {
      return;
    }

    final service = _deviceService;
    if (service == null) return;

    final hasPermissions = await service.ensurePermissions();
    if (!hasPermissions) {
      _lastFailedAction = tryAutoReconnect;
      return;
    }

    final enabled = await service.isBluetoothAvailableAndEnabled();
    if (!enabled) {
      _lastFailedAction = tryAutoReconnect;
      return;
    }

    final target = BluetoothDeviceInfo(
      name: settings.lastDeviceName ?? 'Perangkat Terakhir',
      address: settings.lastDeviceAddress!,
    );
    await connectToDevice(target, saveAsLastDevice: false);
  }

  /// Mengambil daftar perangkat Bluetooth yang sudah dipasangkan.
  Future<List<BluetoothDeviceInfo>> loadPairedDevices() async {
    final service = _deviceService;
    if (service == null) return const <BluetoothDeviceInfo>[];

    _isLoadingDevices = true;
    _activeError = null;
    notifyListeners();

    try {
      _pairedDevices = await service.getPairedDevices();
      return _pairedDevices;
    } on DeviceCommunicationException catch (e) {
      _activeError = e.error;
      _lastFailedAction = loadPairedDevices;
      return const <BluetoothDeviceInfo>[];
    } catch (e) {
      _activeError = DeviceError(
        type: DeviceErrorType.unknown,
        message: 'Gagal memuat perangkat Bluetooth: $e',
      );
      _lastFailedAction = loadPairedDevices;
      return const <BluetoothDeviceInfo>[];
    } finally {
      _isLoadingDevices = false;
      notifyListeners();
    }
  }

  /// Menghubungkan aplikasi ke [device] lalu sinkronkan ambang batas & status awal.
  Future<bool> connectToDevice(
    BluetoothDeviceInfo device, {
    bool saveAsLastDevice = true,
  }) async {
    final service = _deviceService;
    if (service == null) return false;

    _isBusy = true;
    _activeError = null;
    _lastDisconnectWasManual = false;
    _lastFailedAction = () => connectToDevice(
          device,
          saveAsLastDevice: saveAsLastDevice,
        );
    notifyListeners();

    try {
      final ok = await service.connect(device);
      if (!ok) {
        return false;
      }

      if (saveAsLastDevice && !isSimulationMode) {
        await _settingsProvider.saveLastDevice(device);
      }

      // Sinkronkan ambang batas tersimpan ke Arduino dan ambil status awal.
      try {
        await service.setThreshold(_settingsProvider.settings.threshold);
      } on DeviceCommunicationException {
        // Jika perintah ambang batas timeout, tetap lanjutkan pengecekan status.
      }
      await refreshStatus();
      return true;
    } on DeviceCommunicationException catch (e) {
      _activeError = e.error;
      return false;
    } catch (e) {
      _activeError = DeviceError(
        type: DeviceErrorType.connectionLost,
        message: 'Gagal terhubung ke ${device.name}: $e',
      );
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Memutus koneksi perangkat secara manual.
  Future<void> disconnect() async {
    _lastDisconnectWasManual = true;
    _stopTimers();
    await _deviceService?.disconnect();
    _activeError = null;
    notifyListeners();
  }

  /// Mengirim `STATUS?` ke Arduino dan memperbarui tampilan.
  Future<bool> refreshStatus({bool fromPolling = false}) async {
    final service = _deviceService;
    if (service == null) return false;
    if (!_connectionStatus.isConnected) {
      if (!fromPolling) {
        _activeError = const DeviceError(
          type: DeviceErrorType.connectionLost,
          message: 'Perangkat belum terhubung. Pilih perangkat terlebih dahulu.',
        );
        _lastFailedAction = () => refreshStatus();
        notifyListeners();
      }
      return false;
    }

    if (fromPolling && _isPollingRequest) return false;
    _isPollingRequest = true;
    if (!fromPolling) {
      _isBusy = true;
      _activeError = null;
      notifyListeners();
    }

    try {
      await service.requestStatus(timeout: const Duration(seconds: 3));
      _activeError = null;
      return true;
    } on DeviceCommunicationException catch (e) {
      _activeError = e.error;
      _lastFailedAction = () => refreshStatus();
      return false;
    } finally {
      _isPollingRequest = false;
      if (!fromPolling) {
        _isBusy = false;
      }
      notifyListeners();
    }
  }

  /// Mengubah kondisi nyala lampu secara manual (`LAMP:ON` / `LAMP:OFF`).
  ///
  /// Sesuai protokol, perintah ini otomatis memindahkan mode ke `MANUAL`.
  Future<bool> toggleLampManual() async {
    final current = _latestStatus;
    final targetOn = current == null ? true : !current.isLampOn;
    return setLampState(targetOn);
  }

  /// Mengirim perintah menyalakan atau mematikan lampu (`LAMP:ON` / `LAMP:OFF`).
  Future<bool> setLampState(bool on) async {
    final service = _deviceService;
    if (service == null || !_connectionStatus.isConnected) {
      _activeError = const DeviceError(
        type: DeviceErrorType.connectionLost,
        message: 'Sambungkan ke perangkat terlebih dahulu untuk mengontrol lampu.',
      );
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _activeError = null;
    _lastFailedAction = () => setLampState(on);
    notifyListeners();

    try {
      await service.setLamp(on, timeout: const Duration(seconds: 3));
      return true;
    } on DeviceCommunicationException catch (e) {
      _activeError = e.error;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Mengubah mode operasi (`MODE:AUTO` atau `MODE:MANUAL`).
  Future<bool> setMode(LampMode mode) async {
    final service = _deviceService;
    if (service == null || !_connectionStatus.isConnected) {
      _activeError = const DeviceError(
        type: DeviceErrorType.connectionLost,
        message: 'Perangkat belum terhubung untuk mengganti mode.',
      );
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _activeError = null;
    _lastFailedAction = () => setMode(mode);
    notifyListeners();

    try {
      await service.setMode(mode, timeout: const Duration(seconds: 3));
      return true;
    } on DeviceCommunicationException catch (e) {
      _activeError = e.error;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Menyimpan ambang batas baru dan mengirim `THR:<nilai>` ke Arduino bila terhubung.
  Future<bool> updateThreshold(int value) async {
    final safeValue = value.clamp(100, 900);
    await _settingsProvider.setThreshold(safeValue);

    final service = _deviceService;
    if (service == null || !_connectionStatus.isConnected) {
      // Nilai tetap tersimpan di shared_preferences dan akan dikirim saat terhubung.
      if (_latestStatus != null) {
        _latestStatus = _latestStatus!.copyWith(threshold: safeValue);
        notifyListeners();
      }
      return true;
    }

    _isBusy = true;
    _activeError = null;
    _lastFailedAction = () => updateThreshold(safeValue);
    notifyListeners();

    try {
      await service.setThreshold(
        safeValue,
        timeout: const Duration(seconds: 3),
      );
      return true;
    } on DeviceCommunicationException catch (e) {
      _activeError = e.error;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Mengulang aksi terakhir yang gagal ketika pengguna menekan tombol "Coba lagi".
  Future<void> retryLastAction() async {
    _activeError = null;
    notifyListeners();

    final action = _lastFailedAction;
    if (action != null) {
      await action();
    } else if (_connectionStatus.isConnected) {
      await refreshStatus();
    } else {
      await tryAutoReconnect();
    }
  }

  /// Membuka pengaturan sistem aplikasi (dipakai jika izin Bluetooth ditolak permanen).
  Future<void> openSystemAppSettings() async {
    await openAppSettings();
  }

  /// Menghapus pesan error aktif secara manual.
  void clearError() {
    _activeError = null;
    notifyListeners();
  }

  void _handleIncomingStatus(DeviceStatus next) {
    final prev = _latestStatus;
    _latestStatus = next;

    // Sinkronkan threshold dari Arduino jika berbeda dengan cache lokal.
    if (next.threshold != _settingsProvider.settings.threshold) {
      _settingsProvider.setThreshold(next.threshold);
    }

    final lampChanged = prev == null || prev.isLampOn != next.isLampOn;
    final modeChanged = prev != null && prev.mode != next.mode;

    if ((prev != null && (lampChanged || modeChanged)) || prev == null) {
      final eventText = _describeStatusChange(prev, next);
      if (_settingsProvider.settings.autoSaveHistory) {
        _riwayatProvider.addRiwayat(
          RiwayatItem(
            waktu: next.updatedAt,
            nilaiLdr: next.ldrValue,
            statusLampu: next.lampProtocolValue,
            mode: next.mode.protocolValue,
            kejadian: eventText,
          ),
        );
      }

      if (prev != null &&
          lampChanged &&
          _settingsProvider.settings.notificationsEnabled) {
        _notificationService.showLampStatusNotification(
          isLampOn: next.isLampOn,
          mode: next.mode,
          ldrValue: next.ldrValue,
        );
      }
    }

    notifyListeners();
  }

  String _describeStatusChange(DeviceStatus? prev, DeviceStatus next) {
    if (prev == null) {
      return next.isLampOn
          ? 'Terhubung: lampu menyala (${next.mode.labelId})'
          : 'Terhubung: lampu padam (${next.mode.labelId})';
    }

    if (prev.isLampOn != next.isLampOn) {
      if (next.mode == LampMode.auto) {
        return next.isLampOn
            ? 'Lampu menyala otomatis'
            : 'Lampu padam otomatis';
      }
      return next.isLampOn
          ? 'Lampu dinyalakan manual'
          : 'Lampu dimatikan manual';
    }

    if (prev.mode != next.mode) {
      return 'Mode diubah ke ${next.mode.labelId}';
    }

    return 'Pembaruan status perangkat';
  }

  void _startTimers() {
    _stopTimers();

    // Pembaruan status otomatis setiap 5 detik saat terhubung.
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_connectionStatus.isConnected) {
        refreshStatus(fromPolling: true);
      }
    });

    // Penyimpanan riwayat berkala setiap 5 menit saat terhubung.
    _historyTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      final current = _latestStatus;
      if (_connectionStatus.isConnected &&
          current != null &&
          _settingsProvider.settings.autoSaveHistory) {
        _riwayatProvider.addRiwayat(
          RiwayatItem(
            waktu: DateTime.now(),
            nilaiLdr: current.ldrValue,
            statusLampu: current.lampProtocolValue,
            mode: current.mode.protocolValue,
            kejadian: 'Pembaruan berkala (5 menit)',
          ),
        );
      }
    });
  }

  void _stopTimers() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _historyTimer?.cancel();
    _historyTimer = null;
  }

  @override
  void dispose() {
    _stopTimers();
    _connSub?.cancel();
    _statusSub?.cancel();
    _errorSub?.cancel();
    if (_deviceService != _overrideDeviceService) {
      _deviceService?.dispose();
    }
    super.dispose();
  }
}
