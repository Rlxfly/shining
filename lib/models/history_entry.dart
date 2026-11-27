/// Jenis kejadian yang tercatat di tabel SQLite `riwayat`.
enum HistoryEventType {
  menyala('MENYALA', 'Menyala'),
  padam('PADAM', 'Padam'),
  mode('MODE', 'Ganti Mode');

  final String dbValue;
  final String label;
  const HistoryEventType(this.dbValue, this.label);

  static HistoryEventType fromDb(String value) {
    switch (value.toUpperCase()) {
      case 'MENYALA':
        return HistoryEventType.menyala;
      case 'PADAM':
        return HistoryEventType.padam;
      default:
        return HistoryEventType.mode;
    }
  }
}

/// Pemicu perubahan lampu atau mode.
enum TriggerSource {
  otomatis('OTOMATIS', 'Otomatis (Sensor LDR)'),
  manual('MANUAL', 'Manual (Remote app)');

  final String dbValue;
  final String label;
  const TriggerSource(this.dbValue, this.label);

  static TriggerSource fromDb(String value) {
    return value.toUpperCase() == 'MANUAL'
        ? TriggerSource.manual
        : TriggerSource.otomatis;
  }
}

/// Filter rentang waktu pada layar Riwayat.
enum HistoryFilter {
  today('Hari ini', 1),
  sevenDays('7 hari', 7),
  thirtyDays('30 hari', 30);

  final String label;
  final int days;
  const HistoryFilter(this.label, this.days);
}

/// Baris data pada tabel SQLite `riwayat`.
class HistoryEntry {
  final int? id;
  final int waktu; // epoch ms
  final HistoryEventType jenis;
  final String lampu; // ON / OFF
  final String mode; // AUTO / MANUAL
  final int ldrPersen;
  final TriggerSource pemicu;
  final String keterangan;

  const HistoryEntry({
    this.id,
    required this.waktu,
    required this.jenis,
    required this.lampu,
    required this.mode,
    required this.ldrPersen,
    required this.pemicu,
    required this.keterangan,
  });

  DateTime get timestamp => DateTime.fromMillisecondsSinceEpoch(waktu);

  bool get isLampOn => lampu.toUpperCase() == 'ON';

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'waktu': waktu,
        'jenis': jenis.dbValue,
        'lampu': lampu,
        'mode': mode,
        'ldr_persen': ldrPersen,
        'pemicu': pemicu.dbValue,
        'keterangan': keterangan,
      };

  factory HistoryEntry.fromMap(Map<String, dynamic> map) {
    return HistoryEntry(
      id: map['id'] as int?,
      waktu: map['waktu'] as int,
      jenis: HistoryEventType.fromDb(map['jenis'] as String),
      lampu: map['lampu'] as String,
      mode: map['mode'] as String,
      ldrPersen: map['ldr_persen'] as int,
      pemicu: TriggerSource.fromDb(map['pemicu'] as String),
      keterangan: map['keterangan'] as String,
    );
  }
}

/// Ringkasan statistik riwayat untuk kartu hero dan fitur Kirim Laporan.
class HistorySummary {
  final Duration totalOnDuration;
  final int autoTriggerCount;
  final int manualTriggerCount;
  final List<HistoryEntry> entries;

  const HistorySummary({
    required this.totalOnDuration,
    required this.autoTriggerCount,
    required this.manualTriggerCount,
    required this.entries,
  });

  String get formattedDuration {
    final hours = totalOnDuration.inHours;
    final minutes = totalOnDuration.inMinutes.remainder(60);
    return '$hours j $minutes m';
  }
}
