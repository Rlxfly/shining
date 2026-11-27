import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/history_entry.dart';

/// Layanan database SQLite lokal untuk menyimpan riwayat aktivitas PJU
/// agar tetap dapat diakses meskipun ponsel sedang offline.
class DbService {
  static const String _dbName = 'lampu_jalan_pju.db';
  static const int _dbVersion = 1;
  static const String tableRiwayat = 'riwayat';

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    return openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableRiwayat (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            waktu INTEGER NOT NULL,
            jenis TEXT NOT NULL,
            lampu TEXT NOT NULL,
            mode TEXT NOT NULL,
            ldr_persen INTEGER NOT NULL,
            pemicu TEXT NOT NULL,
            keterangan TEXT NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_riwayat_waktu ON $tableRiwayat(waktu DESC)',
        );
      },
    );
  }

  /// Menyimpan satu kejadian perubahan lampu atau mode ke SQLite.
  Future<int> insertEntry(HistoryEntry entry) async {
    final db = await database;
    return db.insert(tableRiwayat, entry.toMap());
  }

  /// Menghitung total seluruh log yang tersimpan di tabel `riwayat`.
  Future<int> getTotalLogCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as total FROM $tableRiwayat');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Menghapus seluruh isi tabel `riwayat` (opsional untuk reset data lokal).
  Future<void> clearAll() async {
    final db = await database;
    await db.delete(tableRiwayat);
  }

  /// Mengambil daftar kejadian dan ringkasan statistik berdasarkan rentang filter.
  Future<HistorySummary> getSummary(HistoryFilter filter, {DateTime? now}) async {
    final db = await database;
    final current = now ?? DateTime.now();
    final start = startOfRange(filter, current);
    final startMs = start.millisecondsSinceEpoch;
    final endMs = current.millisecondsSinceEpoch;

    final rows = await db.query(
      tableRiwayat,
      where: 'waktu >= ? AND waktu <= ?',
      whereArgs: [startMs, endMs],
      orderBy: 'waktu DESC',
    );
    final entries = rows.map(HistoryEntry.fromMap).toList();

    // Ambil 1 kejadian lampu terakhir sebelum awal rentang agar pasangan
    // MENYALA -> PADAM yang melintasi tengah malam tetap terhitung akurat.
    final prevRows = await db.query(
      tableRiwayat,
      where: "waktu < ? AND (jenis = 'MENYALA' OR jenis = 'PADAM')",
      whereArgs: [startMs],
      orderBy: 'waktu DESC',
      limit: 1,
    );
    final initialLampOn = prevRows.isNotEmpty &&
        (prevRows.first['lampu']?.toString().toUpperCase() == 'ON');

    return computeSummary(
      entries: entries,
      rangeStart: start,
      rangeEnd: current,
      initialLampOn: initialLampOn,
    );
  }

  /// Mengisi data awal realistis hanya pada mode simulasi jika tabel kosong,
  /// sehingga layar Riwayat langsung informatif saat demo tanpa hardware.
  Future<void> seedMockDataIfEmpty() async {
    final count = await getTotalLogCount();
    if (count > 0) return;

    final now = DateTime.now();
    final todayMorning = DateTime(now.year, now.month, now.day, 5, 48);
    final lastNight = todayMorning.subtract(const Duration(hours: 11, minutes: 56));
    final twoDaysAgoEvening = lastNight.subtract(const Duration(days: 1));
    final twoDaysAgoMorning = todayMorning.subtract(const Duration(days: 1));

    final samples = <HistoryEntry>[
      HistoryEntry(
        waktu: twoDaysAgoMorning.millisecondsSinceEpoch,
        jenis: HistoryEventType.padam,
        lampu: 'OFF',
        mode: 'AUTO',
        ldrPersen: 62,
        pemicu: TriggerSource.otomatis,
        keterangan: 'Cahaya pagi di atas ambang (62% > 30%)',
      ),
      HistoryEntry(
        waktu: twoDaysAgoEvening.millisecondsSinceEpoch,
        jenis: HistoryEventType.menyala,
        lampu: 'ON',
        mode: 'AUTO',
        ldrPersen: 14,
        pemicu: TriggerSource.otomatis,
        keterangan: 'Cahaya senja di bawah ambang (14% <= 30%)',
      ),
      HistoryEntry(
        waktu: lastNight.millisecondsSinceEpoch,
        jenis: HistoryEventType.menyala,
        lampu: 'ON',
        mode: 'AUTO',
        ldrPersen: 18,
        pemicu: TriggerSource.otomatis,
        keterangan: 'Sensor LDR mendeteksi kondisi gelap (18%)',
      ),
      HistoryEntry(
        waktu: todayMorning.millisecondsSinceEpoch,
        jenis: HistoryEventType.padam,
        lampu: 'OFF',
        mode: 'AUTO',
        ldrPersen: 58,
        pemicu: TriggerSource.otomatis,
        keterangan: 'Sensor LDR mendeteksi kondisi terang (58%)',
      ),
    ];

    // Jika waktu saat ini sudah malam (setelah 18:00), tambahkan sesi menyala malam ini
    if (now.hour >= 18) {
      final tonight = DateTime(now.year, now.month, now.day, 18, 4);
      if (tonight.isBefore(now)) {
        samples.add(
          HistoryEntry(
            waktu: tonight.millisecondsSinceEpoch,
            jenis: HistoryEventType.menyala,
            lampu: 'ON',
            mode: 'AUTO',
            ldrPersen: 16,
            pemicu: TriggerSource.otomatis,
            keterangan: 'Sensor LDR menyalakan lampu saat petang (16%)',
          ),
        );
      }
    }

    for (final entry in samples) {
      if (entry.waktu <= now.millisecondsSinceEpoch) {
        await insertEntry(entry);
      }
    }
  }

  /// Menghitung batas awal tanggal sesuai filter (WIB / waktu lokal perangkat).
  static DateTime startOfRange(HistoryFilter filter, DateTime current) {
    final startOfToday = DateTime(current.year, current.month, current.day);
    if (filter == HistoryFilter.today) {
      return startOfToday;
    }
    return startOfToday.subtract(Duration(days: filter.days - 1));
  }

  /// Fungsi murni (dapat diuji langsung lewat unit test) untuk menghitung
  /// total waktu menyala dari pasangan kejadian MENYALA-PADAM dan jumlah pemicu.
  static HistorySummary computeSummary({
    required List<HistoryEntry> entries,
    required DateTime rangeStart,
    required DateTime rangeEnd,
    bool initialLampOn = false,
  }) {
    // Urutkan kronologis (lama -> baru) untuk memasangkan MENYALA dan PADAM
    final chronological = List<HistoryEntry>.from(entries)
      ..sort((a, b) => a.waktu.compareTo(b.waktu));

    int totalOnMs = 0;
    int? activeOnStartMs = initialLampOn ? rangeStart.millisecondsSinceEpoch : null;

    int autoCount = 0;
    int manualCount = 0;

    for (final item in chronological) {
      if (item.pemicu == TriggerSource.otomatis) {
        autoCount++;
      } else {
        manualCount++;
      }

      if (item.jenis == HistoryEventType.menyala) {
        activeOnStartMs ??= item.waktu;
      } else if (item.jenis == HistoryEventType.padam) {
        if (activeOnStartMs != null && item.waktu >= activeOnStartMs) {
          totalOnMs += item.waktu - activeOnStartMs;
        }
        activeOnStartMs = null;
      }
    }

    // Jika lampu masih menyala sampai ujung rentang waktu saat ini
    if (activeOnStartMs != null) {
      final endMs = rangeEnd.millisecondsSinceEpoch;
      if (endMs > activeOnStartMs) {
        totalOnMs += endMs - activeOnStartMs;
      }
    }

    // Kembalikan list urut terbaru -> terlama untuk tampilan UI
    final descending = List<HistoryEntry>.from(entries)
      ..sort((a, b) => b.waktu.compareTo(a.waktu));

    return HistorySummary(
      totalOnDuration: Duration(milliseconds: totalOnMs),
      autoTriggerCount: autoCount,
      manualTriggerCount: manualCount,
      entries: descending,
    );
  }
}
