import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_classic_serial/flutter_bluetooth_classic.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/bluetooth_device_info.dart';
import '../models/device_status.dart';

/// Pengecualian terstruktur untuk kegagalan komunikasi dengan perangkat Arduino.
class DeviceCommunicationException implements Exception {
  /// Membuat [DeviceCommunicationException] dari objek [DeviceError].
  const DeviceCommunicationException(this.error);

  /// Rincian error untuk ditampilkan di antarmuka pengguna.
  final DeviceError error;

  @override
  String toString() => error.message;
}

/// Kelas abstrak layanan komunikasi perangkat keras Arduino Uno + LDR.
///
/// Memiliki dua implementasi:
/// 1. [BluetoothDeviceService] untuk koneksi serial Bluetooth Classic nyata (HC-05/HC-06).
/// 2. [MockDeviceService] untuk mode simulasi tanpa perangkat keras.
///
/// Catatan penting platform:
/// **Bluetooth Classic (RFCOMM/SPP untuk modul HC-05 dan HC-06) hanya untuk Android.**
/// iOS membatasi profil Serial Port Profile (SPP) non-MFi sehingga pengujian di luar
/// Android disarankan menggunakan [MockDeviceService] (Mode Simulasi).
abstract class DeviceService {
  /// Stream perubahan status koneksi perangkat.
  Stream<DeviceConnectionStatus> get connectionStream;

  /// Stream pembaruan data status Arduino (`LDR`, `LAMP`, `MODE`, `THR`).
  Stream<DeviceStatus> get statusStream;

  /// Stream error komunikasi terbaru.
  Stream<DeviceError> get errorStream;

  /// Status koneksi saat ini.
  DeviceConnectionStatus get currentConnectionStatus;

  /// Informasi perangkat yang sedang terhubung (jika ada).
  BluetoothDeviceInfo? get connectedDevice;

  /// Memeriksa dan meminta izin Bluetooth yang dibutuhkan platform.
  Future<bool> ensurePermissions();

  /// Memeriksa apakah perangkat keras Bluetooth tersedia dan aktif.
  Future<bool> isBluetoothAvailableAndEnabled();

  /// Mengambil daftar perangkat Bluetooth yang sudah dipasangkan (paired).
  Future<List<BluetoothDeviceInfo>> getPairedDevices();

  /// Membuka koneksi serial ke [device].
  Future<bool> connect(BluetoothDeviceInfo device);

  /// Memutus koneksi serial aktif secara aman.
  Future<void> disconnect();

  /// Mengirim perintah `STATUS?\n` dan menunggu balasan maksimal [timeout] (3 detik).
  Future<DeviceStatus> requestStatus({
    Duration timeout = const Duration(seconds: 3),
  });

  /// Mengirim perintah `LAMP:ON\n` atau `LAMP:OFF\n`.
  ///
  /// Sesuai protokol, perintah ini otomatis mengubah mode Arduino ke `MANUAL`.
  Future<DeviceStatus> setLamp(
    bool on, {
    Duration timeout = const Duration(seconds: 3),
  });

  /// Mengirim perintah `MODE:AUTO\n` atau `MODE:MANUAL\n`.
  Future<DeviceStatus> setMode(
    LampMode mode, {
    Duration timeout = const Duration(seconds: 3),
  });

  /// Mengirim perintah ambang batas `THR:<nilai>\n` (100 - 900).
  Future<DeviceStatus> setThreshold(
    int threshold, {
    Duration timeout = const Duration(seconds: 3),
  });

  /// Membersihkan seluruh subscription dan controller.
  void dispose();
}

/// Implementasi [DeviceService] menggunakan Bluetooth Classic Serial (`HC-05`/`HC-06`).
///
/// Catatan: Bluetooth Classic SPP untuk HC-05/HC-06 hanya didukung penuh pada Android.
class BluetoothDeviceService implements DeviceService {
  /// Membuat layanan Bluetooth Classic nyata.
  BluetoothDeviceService({FlutterBluetoothClassic? bluetooth})
      : _bluetooth = bluetooth ?? FlutterBluetoothClassic() {
    _bindNativeStreams();
  }

  final FlutterBluetoothClassic _bluetooth;

  final StreamController<DeviceConnectionStatus> _connectionController =
      StreamController<DeviceConnectionStatus>.broadcast();
  final StreamController<DeviceStatus> _statusController =
      StreamController<DeviceStatus>.broadcast();
  final StreamController<DeviceError> _errorController =
      StreamController<DeviceError>.broadcast();

  StreamSubscription<BluetoothConnectionState>? _connectionSub;
  StreamSubscription<BluetoothData>? _dataSub;

  DeviceConnectionStatus _currentConnectionStatus =
      DeviceConnectionStatus.disconnected;
  BluetoothDeviceInfo? _connectedDevice;

  String _serialBuffer = '';
  Completer<DeviceStatus>? _pendingStatusCompleter;
  Future<void> _commandQueue = Future<void>.value();
  bool _isManualDisconnect = false;

  @override
  Stream<DeviceConnectionStatus> get connectionStream =>
      _connectionController.stream;

  @override
  Stream<DeviceStatus> get statusStream => _statusController.stream;

  @override
  Stream<DeviceError> get errorStream => _errorController.stream;

  @override
  DeviceConnectionStatus get currentConnectionStatus =>
      _currentConnectionStatus;

  @override
  BluetoothDeviceInfo? get connectedDevice => _connectedDevice;

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  void _bindNativeStreams() {
    // Dengarkan perubahan status koneksi dari plugin native.
    _connectionSub = _bluetooth.onConnectionChanged.listen(
      (state) {
        if (state.isConnected) {
          _updateConnectionStatus(DeviceConnectionStatus.connected);
        } else {
          final wasConnected =
              _currentConnectionStatus == DeviceConnectionStatus.connected;
          _connectedDevice = null;
          _failPendingCompleter(
            const DeviceError(
              type: DeviceErrorType.connectionLost,
              message: 'Koneksi Bluetooth terputus.',
            ),
          );

          if (wasConnected && !_isManualDisconnect) {
            const err = DeviceError(
              type: DeviceErrorType.connectionLost,
              message:
                  'Koneksi ke modul HC-05/HC-06 terputus. Pastikan jarak dan daya perangkat aman.',
            );
            _emitError(err);
            _updateConnectionStatus(DeviceConnectionStatus.error);
          } else {
            _updateConnectionStatus(DeviceConnectionStatus.disconnected);
          }
          _isManualDisconnect = false;
        }
      },
      onError: (Object error) {
        _emitError(
          DeviceError(
            type: DeviceErrorType.connectionLost,
            message: 'Gangguan koneksi Bluetooth: $error',
          ),
        );
        _updateConnectionStatus(DeviceConnectionStatus.error);
      },
    );

    // Kumpulkan potongan data serial masuk hingga bertemu newline `\n`.
    _dataSub = _bluetooth.onDataReceived.listen(
      (BluetoothData data) {
        final chunk = data.asString();
        if (chunk.isEmpty) return;

        _serialBuffer += chunk;
        while (_serialBuffer.contains('\n')) {
          final newlineIndex = _serialBuffer.indexOf('\n');
          final line = _serialBuffer.substring(0, newlineIndex).trim();
          _serialBuffer = _serialBuffer.substring(newlineIndex + 1);
          _handleIncomingLine(line);
        }
      },
      onError: (Object error) {
        _emitError(
          DeviceError(
            type: DeviceErrorType.connectionLost,
            message: 'Gagal membaca data serial: $error',
          ),
        );
      },
    );
  }

  void _handleIncomingLine(String line) {
    final parsed = DeviceStatus.tryParseProtocolLine(line);
    if (parsed == null) return;

    _statusController.add(parsed);
    final pending = _pendingStatusCompleter;
    if (pending != null && !pending.isCompleted) {
      pending.complete(parsed);
    }
  }

  void _updateConnectionStatus(DeviceConnectionStatus next) {
    _currentConnectionStatus = next;
    if (!_connectionController.isClosed) {
      _connectionController.add(next);
    }
  }

  void _emitError(DeviceError error) {
    if (!_errorController.isClosed) {
      _errorController.add(error);
    }
  }

  void _failPendingCompleter(DeviceError error) {
    final pending = _pendingStatusCompleter;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(DeviceCommunicationException(error));
    }
    _pendingStatusCompleter = null;
  }

  @override
  Future<bool> ensurePermissions() async {
    if (!_isAndroid) {
      const err = DeviceError(
        type: DeviceErrorType.unsupportedPlatform,
        message:
            'Bluetooth Classic (HC-05/HC-06) hanya didukung di Android. Aktifkan Mode Simulasi di Pengaturan.',
      );
      _emitError(err);
      _updateConnectionStatus(DeviceConnectionStatus.error);
      return false;
    }

    // Minta izin Bluetooth Scan & Connect (Android 12+ / API 31+).
    // Pada Android 11 ke bawah, izin ini otomatis berstatus granted.
    final statuses = await <Permission>[
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
    ].request();

    final connectStatus =
        statuses[Permission.bluetoothConnect] ?? PermissionStatus.denied;
    final scanStatus =
        statuses[Permission.bluetoothScan] ?? PermissionStatus.denied;

    if (connectStatus.isPermanentlyDenied || scanStatus.isPermanentlyDenied) {
      const err = DeviceError(
        type: DeviceErrorType.permissionPermanentlyDenied,
        message:
            'Izin Bluetooth ditolak permanen. Buka Pengaturan Aplikasi untuk mengaktifkan izin Perangkat Sekitar.',
        canOpenSettings: true,
      );
      _emitError(err);
      _updateConnectionStatus(DeviceConnectionStatus.error);
      return false;
    }

    if (!connectStatus.isGranted || !scanStatus.isGranted) {
      const err = DeviceError(
        type: DeviceErrorType.permissionDenied,
        message:
            'Izin Bluetooth diperlukan untuk mencari dan menghubungkan modul HC-05/HC-06.',
      );
      _emitError(err);
      _updateConnectionStatus(DeviceConnectionStatus.error);
      return false;
    }

    return true;
  }

  @override
  Future<bool> isBluetoothAvailableAndEnabled() async {
    if (!_isAndroid) return false;
    try {
      final supported = await _bluetooth.isBluetoothSupported();
      if (!supported) {
        _emitError(
          const DeviceError(
            type: DeviceErrorType.unsupportedPlatform,
            message: 'Perangkat ini tidak mendukung Bluetooth Classic.',
            canRetry: false,
          ),
        );
        return false;
      }

      final enabled = await _bluetooth.isBluetoothEnabled();
      if (!enabled) {
        _emitError(
          const DeviceError(
            type: DeviceErrorType.bluetoothOff,
            message:
                'Bluetooth pada ponsel sedang mati. Nyalakan Bluetooth lalu tekan Coba lagi.',
          ),
        );
        _updateConnectionStatus(DeviceConnectionStatus.error);
      }
      return enabled;
    } catch (e) {
      _emitError(
        DeviceError(
          type: DeviceErrorType.unknown,
          message: 'Tidak dapat memeriksa status Bluetooth: $e',
        ),
      );
      return false;
    }
  }

  @override
  Future<List<BluetoothDeviceInfo>> getPairedDevices() async {
    final granted = await ensurePermissions();
    if (!granted) {
      throw const DeviceCommunicationException(
        DeviceError(
          type: DeviceErrorType.permissionDenied,
          message: 'Izin Bluetooth belum diberikan.',
        ),
      );
    }

    final enabled = await isBluetoothAvailableAndEnabled();
    if (!enabled) {
      throw const DeviceCommunicationException(
        DeviceError(
          type: DeviceErrorType.bluetoothOff,
          message: 'Bluetooth belum diaktifkan.',
        ),
      );
    }

    final rawDevices = await _bluetooth.getPairedDevices();
    return rawDevices
        .map(
          (d) => BluetoothDeviceInfo(
            name: d.name.trim().isEmpty ? 'Perangkat Bluetooth' : d.name,
            address: d.address,
            isPaired: d.paired,
          ),
        )
        .toList();
  }

  @override
  Future<bool> connect(BluetoothDeviceInfo device) async {
    final granted = await ensurePermissions();
    if (!granted) return false;

    final enabled = await isBluetoothAvailableAndEnabled();
    if (!enabled) return false;

    _isManualDisconnect = false;
    _serialBuffer = '';
    _updateConnectionStatus(DeviceConnectionStatus.connecting);

    try {
      final connected = await _bluetooth.connect(device.address);
      if (connected) {
        _connectedDevice = device;
        _updateConnectionStatus(DeviceConnectionStatus.connected);
        return true;
      }

      _connectedDevice = null;
      const err = DeviceError(
        type: DeviceErrorType.connectionLost,
        message:
            'Gagal terhubung ke ${device.name}. Pastikan modul HC-05/HC-06 aktif dan tidak terhubung ke ponsel lain.',
      );
      _emitError(err);
      _updateConnectionStatus(DeviceConnectionStatus.error);
      return false;
    } catch (e) {
      _connectedDevice = null;
      _emitError(
        DeviceError(
          type: DeviceErrorType.connectionLost,
          message: 'Gagal menyambung ke ${device.name}: $e',
        ),
      );
      _updateConnectionStatus(DeviceConnectionStatus.error);
      return false;
    }
  }

  @override
  Future<void> disconnect() async {
    _isManualDisconnect = true;
    _failPendingCompleter(
      const DeviceError(
        type: DeviceErrorType.connectionLost,
        message: 'Koneksi diputus oleh pengguna.',
      ),
    );
    try {
      await _bluetooth.disconnect();
    } catch (_) {
      // Abaikan error saat socket memang sudah tertutup.
    }
    _connectedDevice = null;
    _serialBuffer = '';
    _updateConnectionStatus(DeviceConnectionStatus.disconnected);
  }

  @override
  Future<DeviceStatus> requestStatus({
    Duration timeout = const Duration(seconds: 3),
  }) {
    return _sendAndWait('STATUS?', timeout: timeout);
  }

  @override
  Future<DeviceStatus> setLamp(
    bool on, {
    Duration timeout = const Duration(seconds: 3),
  }) {
    return _sendAndWait(on ? 'LAMP:ON' : 'LAMP:OFF', timeout: timeout);
  }

  @override
  Future<DeviceStatus> setMode(
    LampMode mode, {
    Duration timeout = const Duration(seconds: 3),
  }) {
    return _sendAndWait('MODE:${mode.protocolValue}', timeout: timeout);
  }

  @override
  Future<DeviceStatus> setThreshold(
    int threshold, {
    Duration timeout = const Duration(seconds: 3),
  }) {
    final safeValue = threshold.clamp(100, 900);
    return _sendAndWait('THR:$safeValue', timeout: timeout);
  }

  Future<DeviceStatus> _sendAndWait(
    String command, {
    required Duration timeout,
  }) {
    // Antrekan perintah serial agar tidak saling bertabrakan di port RFCOMM.
    final completer = Completer<DeviceStatus>();
    _commandQueue = _commandQueue.then((_) async {
      try {
        final result = await _executeSingleCommand(command, timeout: timeout);
        if (!completer.isCompleted) {
          completer.complete(result);
        }
      } catch (e, st) {
        if (!completer.isCompleted) {
          completer.completeError(e, st);
        }
      }
    });
    return completer.future;
  }

  Future<DeviceStatus> _executeSingleCommand(
    String command, {
    required Duration timeout,
  }) async {
    if (_currentConnectionStatus != DeviceConnectionStatus.connected) {
      const err = DeviceError(
        type: DeviceErrorType.connectionLost,
        message: 'Perangkat belum terhubung. Silakan sambungkan Bluetooth.',
      );
      _emitError(err);
      throw const DeviceCommunicationException(err);
    }

    final responseCompleter = Completer<DeviceStatus>();
    _pendingStatusCompleter = responseCompleter;

    try {
      // Setiap perintah protokol wajib diakhiri karakter newline "\n".
      final sent = await _bluetooth.sendString('$command\n');
      if (!sent) {
        _pendingStatusCompleter = null;
        const err = DeviceError(
          type: DeviceErrorType.connectionLost,
          message: 'Perintah gagal dikirim. Periksa sambungan Bluetooth.',
        );
        _emitError(err);
        _updateConnectionStatus(DeviceConnectionStatus.error);
        throw const DeviceCommunicationException(err);
      }
    } catch (e) {
      if (e is DeviceCommunicationException) rethrow;
      _pendingStatusCompleter = null;
      final err = DeviceError(
        type: DeviceErrorType.connectionLost,
        message: 'Gagal mengirim perintah ke Arduino: $e',
      );
      _emitError(err);
      _updateConnectionStatus(DeviceConnectionStatus.error);
      throw DeviceCommunicationException(err);
    }

    try {
      return await responseCompleter.future.timeout(timeout);
    } on TimeoutException {
      _pendingStatusCompleter = null;
      const err = DeviceError(
        type: DeviceErrorType.responseTimeout,
        message:
            'Tidak ada balasan dari Arduino dalam 3 detik. Periksa kabel serial TX/RX dan daya alat.',
      );
      _emitError(err);
      throw const DeviceCommunicationException(err);
    }
  }

  @override
  void dispose() {
    _connectionSub?.cancel();
    _dataSub?.cancel();
    _connectionController.close();
    _statusController.close();
    _errorController.close();
  }
}

/// Implementasi simulasi [DeviceService] tanpa perangkat keras Arduino/HC-05.
///
/// Berguna untuk demo aplikasi, pengujian UI, maupun penggunaan di platform non-Android.
class MockDeviceService implements DeviceService {
  /// Membuat simulator Arduino Uno + LDR dengan ambang batas awal [initialThreshold].
  MockDeviceService({int initialThreshold = 500})
      : _threshold = initialThreshold.clamp(100, 900);

  final StreamController<DeviceConnectionStatus> _connectionController =
      StreamController<DeviceConnectionStatus>.broadcast();
  final StreamController<DeviceStatus> _statusController =
      StreamController<DeviceStatus>.broadcast();
  final StreamController<DeviceError> _errorController =
      StreamController<DeviceError>.broadcast();

  DeviceConnectionStatus _currentConnectionStatus =
      DeviceConnectionStatus.disconnected;
  BluetoothDeviceInfo? _connectedDevice;

  int _threshold;
  int _ldrValue = 365;
  LampMode _mode = LampMode.auto;
  bool _isLampOn = true;
  double _phase = 0.0;

  @override
  Stream<DeviceConnectionStatus> get connectionStream =>
      _connectionController.stream;

  @override
  Stream<DeviceStatus> get statusStream => _statusController.stream;

  @override
  Stream<DeviceError> get errorStream => _errorController.stream;

  @override
  DeviceConnectionStatus get currentConnectionStatus =>
      _currentConnectionStatus;

  @override
  BluetoothDeviceInfo? get connectedDevice => _connectedDevice;

  /// Mengatur nilai LDR simulasi secara langsung (berguna untuk pengujian unit).
  void setSimulatedLdr(int value) {
    _ldrValue = value.clamp(0, 1023);
    if (_mode == LampMode.auto) {
      _isLampOn = _ldrValue < _threshold;
    }
  }

  @override
  Future<bool> ensurePermissions() async => true;

  @override
  Future<bool> isBluetoothAvailableAndEnabled() async => true;

  @override
  Future<List<BluetoothDeviceInfo>> getPairedDevices() async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    return const <BluetoothDeviceInfo>[
      BluetoothDeviceInfo(
        name: 'HC-05 Lampu Jalan (Simulasi)',
        address: '00:21:13:05:AA:01',
      ),
      BluetoothDeviceInfo(
        name: 'HC-06 Tiang Utara (Simulasi)',
        address: '00:21:13:06:BB:02',
      ),
    ];
  }

  @override
  Future<bool> connect(BluetoothDeviceInfo device) async {
    _currentConnectionStatus = DeviceConnectionStatus.connecting;
    _connectionController.add(_currentConnectionStatus);

    await Future<void>.delayed(const Duration(milliseconds: 300));
    _connectedDevice = device;
    _currentConnectionStatus = DeviceConnectionStatus.connected;
    _connectionController.add(_currentConnectionStatus);
    return true;
  }

  @override
  Future<void> disconnect() async {
    _connectedDevice = null;
    _currentConnectionStatus = DeviceConnectionStatus.disconnected;
    _connectionController.add(_currentConnectionStatus);
  }

  @override
  Future<DeviceStatus> requestStatus({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    _ensureConnected();
    await Future<void>.delayed(const Duration(milliseconds: 140));

    // Simulasikan perubahan intensitas cahaya LDR secara halus seperti siang-malam.
    _phase += 0.35;
    _ldrValue = (480 + (math.sin(_phase) * 310)).round().clamp(120, 880);
    if (_mode == LampMode.auto) {
      _isLampOn = _ldrValue < _threshold;
    }

    return _emitCurrentStatus();
  }

  @override
  Future<DeviceStatus> setLamp(
    bool on, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    _ensureConnected();
    await Future<void>.delayed(const Duration(milliseconds: 120));

    // Sesuai protokol Arduino: LAMP:ON/OFF otomatis mengubah mode ke MANUAL.
    _mode = LampMode.manual;
    _isLampOn = on;
    return _emitCurrentStatus();
  }

  @override
  Future<DeviceStatus> setMode(
    LampMode mode, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    _ensureConnected();
    await Future<void>.delayed(const Duration(milliseconds: 120));

    _mode = mode;
    if (_mode == LampMode.auto) {
      _isLampOn = _ldrValue < _threshold;
    }
    return _emitCurrentStatus();
  }

  @override
  Future<DeviceStatus> setThreshold(
    int threshold, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    _ensureConnected();
    await Future<void>.delayed(const Duration(milliseconds: 120));

    _threshold = threshold.clamp(100, 900);
    if (_mode == LampMode.auto) {
      _isLampOn = _ldrValue < _threshold;
    }
    return _emitCurrentStatus();
  }

  void _ensureConnected() {
    if (_currentConnectionStatus != DeviceConnectionStatus.connected) {
      const err = DeviceError(
        type: DeviceErrorType.connectionLost,
        message: 'Perangkat simulasi belum terhubung.',
      );
      _errorController.add(err);
      throw const DeviceCommunicationException(err);
    }
  }

  DeviceStatus _emitCurrentStatus() {
    final status = DeviceStatus(
      ldrValue: _ldrValue,
      isLampOn: _isLampOn,
      mode: _mode,
      threshold: _threshold,
      updatedAt: DateTime.now(),
    );
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
    return status;
  }

  @override
  void dispose() {
    _connectionController.close();
    _statusController.close();
    _errorController.close();
  }
}
