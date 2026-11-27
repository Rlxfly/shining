/// Status nyala/padam lampu jalan.
enum LampState {
  on('ON', 'Menyala'),
  off('OFF', 'Padam');

  final String wireValue;
  final String label;
  const LampState(this.wireValue, this.label);

  static LampState fromWire(dynamic value) {
    final s = value?.toString().toUpperCase().trim();
    return s == 'ON' ? LampState.on : LampState.off;
  }
}

/// Mode kendali sistem PJU.
enum ControlMode {
  auto('AUTO', 'Otomatis'),
  manual('MANUAL', 'Manual');

  final String wireValue;
  final String label;
  const ControlMode(this.wireValue, this.label);

  static ControlMode fromWire(dynamic value) {
    final s = value?.toString().toUpperCase().trim();
    return s == 'MANUAL' ? ControlMode.manual : ControlMode.auto;
  }
}

/// Status sinkronisasi perintah round-trip aplikasi <-> Firebase <-> ESP8266 <-> Arduino.
enum SyncPhase {
  idle,
  sending,
  success,
  timeout,
  error,
}

class SyncStatus {
  final SyncPhase phase;
  final String message;
  final Duration? roundTrip;
  final String? commandId;

  const SyncStatus({
    required this.phase,
    required this.message,
    this.roundTrip,
    this.commandId,
  });

  const SyncStatus.idle()
      : phase = SyncPhase.idle,
        message = 'Siap mengirim perintah ke Arduino melalui Firebase.',
        roundTrip = null,
        commandId = null;
}

/// Representasi node `/devices/{id}/status`.
class DeviceStatus {
  final int ldrRaw; // 0 - 1023
  final int ldrPercent; // 0 - 100 (0 = gelap, 100 = terang)
  final LampState lamp;
  final ControlMode mode;
  final int threshold; // 0 - 100
  final DateTime lastSeen;

  const DeviceStatus({
    required this.ldrRaw,
    required this.ldrPercent,
    required this.lamp,
    required this.mode,
    required this.threshold,
    required this.lastSeen,
  });

  /// Menganggap perangkat offline jika `last_seen` lebih dari 30 detik yang lalu.
  bool get isOffline =>
      DateTime.now().difference(lastSeen).inSeconds > 30;

  /// Menganggap perangkat offline parah (> 10 menit) untuk notifikasi peringatan.
  bool get isOfflineOver10Minutes =>
      DateTime.now().difference(lastSeen).inMinutes >= 10;

  /// Deskripsi kondisi cahaya terhadap ambang.
  String get lightConditionLabel =>
      ldrPercent <= threshold ? 'Kondisi gelap' : 'Kondisi terang';

  factory DeviceStatus.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) {
      return DeviceStatus(
        ldrRaw: 0,
        ldrPercent: 0,
        lamp: LampState.off,
        mode: ControlMode.auto,
        threshold: 30,
        lastSeen: DateTime.fromMillisecondsSinceEpoch(0),
      );
    }

    final rawLastSeen = map['last_seen'];
    int epochMs = 0;
    if (rawLastSeen is int) {
      // Antisipasi apabila ESP8266 menulis detik atau milidetik.
      epochMs = rawLastSeen < 1000000000000 ? rawLastSeen * 1000 : rawLastSeen;
    } else if (rawLastSeen is double) {
      final intVal = rawLastSeen.toInt();
      epochMs = intVal < 1000000000000 ? intVal * 1000 : intVal;
    }

    return DeviceStatus(
      ldrRaw: _parseInt(map['ldr_raw'], fallback: 0).clamp(0, 1023),
      ldrPercent: _parseInt(map['ldr_percent'], fallback: 0).clamp(0, 100),
      lamp: LampState.fromWire(map['lamp']),
      mode: ControlMode.fromWire(map['mode']),
      threshold: _parseInt(map['threshold'], fallback: 30).clamp(0, 100),
      lastSeen: epochMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(epochMs)
          : DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  DeviceStatus copyWith({
    int? ldrRaw,
    int? ldrPercent,
    LampState? lamp,
    ControlMode? mode,
    int? threshold,
    DateTime? lastSeen,
  }) {
    return DeviceStatus(
      ldrRaw: ldrRaw ?? this.ldrRaw,
      ldrPercent: ldrPercent ?? this.ldrPercent,
      lamp: lamp ?? this.lamp,
      mode: mode ?? this.mode,
      threshold: threshold ?? this.threshold,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  static int _parseInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }
}

/// Representasi node `/devices/{id}/info`.
class DeviceInfo {
  final String board;
  final String sensor;
  final String ssid;
  final int rssi;

  const DeviceInfo({
    required this.board,
    required this.sensor,
    required this.ssid,
    required this.rssi,
  });

  factory DeviceInfo.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) {
      return const DeviceInfo(
        board: 'Arduino Uno + ESP8266',
        sensor: 'LDR GL5528 + Relay 5V',
        ssid: '-',
        rssi: -99,
      );
    }
    return DeviceInfo(
      board: map['board']?.toString() ?? 'Arduino Uno (ATmega328P) + ESP8266',
      sensor: map['sensor']?.toString() ?? 'Sensor LDR + Modul Relay',
      ssid: map['ssid']?.toString() ?? '-',
      rssi: (map['rssi'] is num) ? (map['rssi'] as num).toInt() : -70,
    );
  }

  String get signalQualityLabel {
    if (rssi >= -60) return 'Sangat kuat';
    if (rssi >= -70) return 'Baik';
    if (rssi >= -80) return 'Cukup';
    return 'Lemah';
  }
}

/// Representasi node `/devices/{id}/location`.
class DeviceLocation {
  final double lat;
  final double lng;
  final String label;

  const DeviceLocation({
    required this.lat,
    required this.lng,
    required this.label,
  });

  factory DeviceLocation.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) {
      return const DeviceLocation(
        lat: -6.200000,
        lng: 106.816666,
        label: 'Tiang PJU #01 (Belum disetel)',
      );
    }
    return DeviceLocation(
      lat: (map['lat'] is num) ? (map['lat'] as num).toDouble() : -6.200000,
      lng: (map['lng'] is num) ? (map['lng'] as num).toDouble() : 106.816666,
      label: map['label']?.toString() ?? 'Tiang PJU',
    );
  }

  Map<String, dynamic> toMap() => {
        'lat': lat,
        'lng': lng,
        'label': label,
      };
}

/// Perintah yang dikirim ke node `/devices/{id}/command`.
/// Hanya field yang berubah yang disertakan dalam payload JSON.
class DeviceCommand {
  final String id;
  final LampState? lamp;
  final ControlMode? mode;
  final int? threshold;

  const DeviceCommand({
    required this.id,
    this.lamp,
    this.mode,
    this.threshold,
  });

  Map<String, dynamic> toPayload() {
    final map = <String, dynamic>{'id': id};
    if (lamp != null) map['lamp'] = lamp!.wireValue;
    if (mode != null) map['mode'] = mode!.wireValue;
    if (threshold != null) map['threshold'] = threshold;
    return map;
  }

  String get humanSummary {
    if (lamp != null) {
      return lamp == LampState.on ? 'Nyalakan lampu' : 'Padamkan lampu';
    }
    if (mode != null) {
      return 'Ubah mode ke ${mode!.label}';
    }
    if (threshold != null) {
      return 'Atur ambang cahaya ke $threshold%';
    }
    return 'Perintah perangkat';
  }
}

/// Gabungan seluruh node pada `/devices/{deviceId}`.
class DeviceData {
  final String deviceId;
  final DeviceStatus status;
  final DeviceInfo info;
  final DeviceLocation location;
  final String? ackCommandId;

  const DeviceData({
    required this.deviceId,
    required this.status,
    required this.info,
    required this.location,
    this.ackCommandId,
  });

  factory DeviceData.fromMap(String deviceId, Map<dynamic, dynamic>? map) {
    final statusMap = map?['status'] as Map<dynamic, dynamic>?;
    final infoMap = map?['info'] as Map<dynamic, dynamic>?;
    final locMap = map?['location'] as Map<dynamic, dynamic>?;
    final ackMap = map?['ack'] as Map<dynamic, dynamic>?;

    return DeviceData(
      deviceId: deviceId,
      status: DeviceStatus.fromMap(statusMap),
      info: DeviceInfo.fromMap(infoMap),
      location: DeviceLocation.fromMap(locMap),
      ackCommandId: ackMap?['command_id']?.toString(),
    );
  }

  DeviceData copyWith({
    DeviceStatus? status,
    DeviceInfo? info,
    DeviceLocation? location,
    String? ackCommandId,
  }) {
    return DeviceData(
      deviceId: deviceId,
      status: status ?? this.status,
      info: info ?? this.info,
      location: location ?? this.location,
      ackCommandId: ackCommandId ?? this.ackCommandId,
    );
  }
}
