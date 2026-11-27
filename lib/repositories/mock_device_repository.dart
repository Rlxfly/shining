import 'dart:async';
import 'dart:math';
import '../models/device_state.dart';
import 'device_repository.dart';

/// Implementasi simulasi [DeviceRepository] untuk mode `--dart-define=USE_MOCK=true`.
/// Mensimulasikan protokol serial Arduino Uno <-> ESP8266 + heartbeat tiap 5 detik
/// agar seluruh fitur aplikasi dapat didemokan tanpa hardware fisik.
class MockDeviceRepository implements DeviceRepository {
  final _controller = StreamController<DeviceData>.broadcast();
  final _random = Random();

  Timer? _heartbeatTimer;
  late DeviceData _current;

  MockDeviceRepository({String initialDeviceId = 'ARD-LMP-001'}) {
    final now = DateTime.now();
    // Mulai dalam kondisi gelap realistis jika malam/sore, atau terang jika siang
    final isDarkHour = now.hour >= 18 || now.hour < 6;
    final initialPct = isDarkHour ? 18 : 68;
    const initialThreshold = 30;

    _current = DeviceData(
      deviceId: initialDeviceId,
      status: DeviceStatus(
        ldrRaw: ((initialPct / 100) * 1023).round(),
        ldrPercent: initialPct,
        lamp: initialPct <= initialThreshold ? LampState.on : LampState.off,
        mode: ControlMode.auto,
        threshold: initialThreshold,
        lastSeen: now,
      ),
      info: const DeviceInfo(
        board: 'Arduino Uno R3 (ATmega328P) + ESP8266-01',
        sensor: 'Sensor LDR GL5528 + Modul Relay 1CH 5V',
        ssid: 'PJU-Gateway-Tiang01',
        rssi: -58,
      ),
      location: const DeviceLocation(
        lat: -6.208763,
        lng: 106.845599,
        label: 'Jl. Merdeka Utara No. 14, Tiang #01',
      ),
      ackCommandId: 'init-mock',
    );
  }

  @override
  Future<void> initialize() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _startHeartbeat();
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    // Simulasi heartbeat ESP8266 setiap 5 detik + fluktuasi kecil sensor LDR
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      final delta = _random.nextInt(3) - 1; // -1, 0, atau +1
      final nextPct = (_current.status.ldrPercent + delta).clamp(0, 100);
      final nextRaw = ((nextPct / 100) * 1023).round().clamp(0, 1023);

      var nextLamp = _current.status.lamp;
      if (_current.status.mode == ControlMode.auto) {
        nextLamp =
            nextPct <= _current.status.threshold ? LampState.on : LampState.off;
      }

      _current = _current.copyWith(
        status: _current.status.copyWith(
          ldrPercent: nextPct,
          ldrRaw: nextRaw,
          lamp: nextLamp,
          lastSeen: DateTime.now(),
        ),
      );
      _emit();
    });
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_current);
    }
  }

  @override
  Stream<DeviceData> watchDevice(String deviceId) async* {
    if (_current.deviceId != deviceId) {
      _current = DeviceData(
        deviceId: deviceId,
        status: _current.status.copyWith(lastSeen: DateTime.now()),
        info: _current.info,
        location: _current.location,
        ackCommandId: _current.ackCommandId,
      );
    }
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<DeviceData> fetchStatusOnce(String deviceId) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _current = _current.copyWith(
      status: _current.status.copyWith(lastSeen: DateTime.now()),
    );
    _emit();
    return _current;
  }

  @override
  Future<Duration> sendCommand(String deviceId, DeviceCommand command) async {
    final start = DateTime.now();
    // Simulasi latensi serial Arduino <-> ESP8266 <-> Firebase (~360-440 ms)
    final simulatedDelayMs = 360 + _random.nextInt(80);
    await Future<void>.delayed(Duration(milliseconds: simulatedDelayMs));

    var status = _current.status;
    var nextLamp = status.lamp;
    var nextMode = status.mode;
    var nextThreshold = status.threshold;

    // Protokol serial: LAMP:ON / LAMP:OFF otomatis mengubah mode ke MANUAL
    if (command.lamp != null) {
      nextLamp = command.lamp!;
      nextMode = ControlMode.manual;
    }
    if (command.mode != null) {
      nextMode = command.mode!;
      if (nextMode == ControlMode.auto) {
        nextLamp =
            status.ldrPercent <= nextThreshold ? LampState.on : LampState.off;
      }
    }
    if (command.threshold != null) {
      nextThreshold = command.threshold!.clamp(0, 100);
      if (nextMode == ControlMode.auto) {
        nextLamp =
            status.ldrPercent <= nextThreshold ? LampState.on : LampState.off;
      }
    }

    _current = _current.copyWith(
      status: status.copyWith(
        lamp: nextLamp,
        mode: nextMode,
        threshold: nextThreshold,
        lastSeen: DateTime.now(),
      ),
      ackCommandId: command.id,
    );
    _emit();

    return DateTime.now().difference(start);
  }

  @override
  Future<void> updateLocation(String deviceId, DeviceLocation location) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _current = _current.copyWith(location: location);
    _emit();
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _controller.close();
  }
}
