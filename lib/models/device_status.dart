/// Mode kendali lampu jalan otomatis.
enum LampMode {
  /// Lampu dikendalikan otomatis oleh Arduino berdasarkan nilai sensor LDR.
  auto,

  /// Lampu dinyalakan atau dimatikan langsung oleh pengguna dari aplikasi.
  manual;

  /// Representasi nilai mode untuk protokol serial Arduino.
  String get protocolValue => this == LampMode.auto ? 'AUTO' : 'MANUAL';

  /// Label berbahasa Indonesia untuk ditampilkan di antarmuka.
  String get labelId => this == LampMode.auto ? 'Otomatis' : 'Manual';

  /// Mengonversi teks mode dari Arduino atau database menjadi [LampMode].
  static LampMode fromProtocol(String value) {
    return value.trim().toUpperCase() == 'MANUAL'
        ? LampMode.manual
        : LampMode.auto;
  }
}

/// Snapshot kondisi terbaru dari rangkaian Arduino Uno + LDR + Relay.
class DeviceStatus {
  /// Membuat objek [DeviceStatus] yang merepresentasikan respons protokol.
  const DeviceStatus({
    required this.ldrValue,
    required this.isLampOn,
    required this.mode,
    required this.threshold,
    required this.updatedAt,
  });

  /// Nilai pembacaan analog sensor LDR (0 sampai 1023).
  final int ldrValue;

  /// Apakah lampu saat ini sedang menyala.
  final bool isLampOn;

  /// Mode operasi sistem saat ini (`AUTO` atau `MANUAL`).
  final LampMode mode;

  /// Ambang batas cahaya untuk mode otomatis (100 sampai 900).
  final int threshold;

  /// Waktu lokal saat status ini diterima.
  final DateTime updatedAt;

  /// Apakah kondisi lingkungan tergolong gelap (nilai LDR di bawah ambang batas).
  bool get isDark => ldrValue < threshold;

  /// Deskripsi kondisi cahaya dalam bahasa Indonesia.
  String get lightConditionLabel => isDark ? 'Gelap' : 'Terang';

  /// Deskripsi status lampu dalam bahasa Indonesia.
  String get lampLabel => isLampOn ? 'Menyala' : 'Padam';

  /// Representasi status lampu untuk penyimpanan SQLite/protokol (`ON`/`OFF`).
  String get lampProtocolValue => isLampOn ? 'ON' : 'OFF';

  /// Membuat salinan dengan sebagian field diperbarui.
  DeviceStatus copyWith({
    int? ldrValue,
    bool? isLampOn,
    LampMode? mode,
    int? threshold,
    DateTime? updatedAt,
  }) {
    return DeviceStatus(
      ldrValue: ldrValue ?? this.ldrValue,
      isLampOn: isLampOn ?? this.isLampOn,
      mode: mode ?? this.mode,
      threshold: threshold ?? this.threshold,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Mem-parsing satu baris protokol dari Arduino:
  /// `STATUS,LDR=312,LAMP=ON,MODE=AUTO,THR=500`.
  ///
  /// Mengembalikan `null` jika baris bukan format status yang valid.
  static DeviceStatus? tryParseProtocolLine(
    String rawLine, {
    DateTime? timestamp,
  }) {
    final cleaned = rawLine.trim();
    if (cleaned.isEmpty) return null;

    final parts = cleaned.split(',');
    if (parts.isEmpty || parts.first.trim().toUpperCase() != 'STATUS') {
      return null;
    }

    int? ldr;
    bool? lampOn;
    LampMode? mode;
    int? thr;

    for (var i = 1; i < parts.length; i++) {
      final kv = parts[i].split('=');
      if (kv.length != 2) continue;
      final key = kv[0].trim().toUpperCase();
      final val = kv[1].trim().toUpperCase();

      switch (key) {
        case 'LDR':
          ldr = int.tryParse(val);
          break;
        case 'LAMP':
          if (val == 'ON') {
            lampOn = true;
          } else if (val == 'OFF') {
            lampOn = false;
          }
          break;
        case 'MODE':
          if (val == 'AUTO' || val == 'MANUAL') {
            mode = LampMode.fromProtocol(val);
          }
          break;
        case 'THR':
          thr = int.tryParse(val);
          break;
      }
    }

    if (ldr == null || lampOn == null || mode == null || thr == null) {
      return null;
    }

    return DeviceStatus(
      ldrValue: ldr.clamp(0, 1023),
      isLampOn: lampOn,
      mode: mode,
      threshold: thr.clamp(100, 900),
      updatedAt: timestamp ?? DateTime.now(),
    );
  }
}
