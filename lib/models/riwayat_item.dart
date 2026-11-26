/// Model baris tabel `riwayat` di SQLite.
///
/// Menyimpan catatan waktu, pembacaan LDR, status lampu, mode, dan kejadian.
class RiwayatItem {
  /// Membuat entri riwayat baru.
  const RiwayatItem({
    this.id,
    required this.waktu,
    required this.nilaiLdr,
    required this.statusLampu,
    required this.mode,
    required this.kejadian,
  });

  /// Primary key autoincrement di SQLite (`null` sebelum disimpan).
  final int? id;

  /// Waktu kejadian (disimpan sebagai string ISO8601 di SQLite).
  final DateTime waktu;

  /// Nilai sensor cahaya LDR (0 sampai 1023).
  final int nilaiLdr;

  /// Status lampu (`ON` atau `OFF`).
  final String statusLampu;

  /// Mode saat kejadian (`AUTO` atau `MANUAL`).
  final String mode;

  /// Penjelasan singkat kejadian dalam bahasa Indonesia.
  final String kejadian;

  /// Apakah pada entri ini lampu dalam keadaan menyala.
  bool get isLampOn => statusLampu.toUpperCase() == 'ON';

  /// Mengubah objek menjadi map kolom SQLite.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'waktu': waktu.toIso8601String(),
      'nilai_ldr': nilaiLdr,
      'status_lampu': statusLampu.toUpperCase(),
      'mode': mode.toUpperCase(),
      'kejadian': kejadian,
    };
  }

  /// Membentuk [RiwayatItem] dari baris hasil query SQLite.
  factory RiwayatItem.fromMap(Map<String, dynamic> map) {
    return RiwayatItem(
      id: map['id'] as int?,
      waktu: DateTime.parse(map['waktu'] as String),
      nilaiLdr: (map['nilai_ldr'] as num).toInt(),
      statusLampu: (map['status_lampu'] as String).toUpperCase(),
      mode: (map['mode'] as String).toUpperCase(),
      kejadian: map['kejadian'] as String,
    );
  }
}
