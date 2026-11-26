import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/riwayat_item.dart';

/// Layanan akses database SQLite lokal untuk tabel `riwayat`.
class DbService {
  DbService._internal();

  /// Singleton instance [DbService].
  static final DbService instance = DbService._internal();

  static const String _dbName = 'lampu_jalan_otomatis.db';
  static const int _dbVersion = 1;

  /// Nama tabel riwayat sesuai spesifikasi.
  static const String tableRiwayat = 'riwayat';

  Database? _database;

  /// Mengambil instance [Database] yang sudah terinisialisasi.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        // Kolom tabel riwayat: id, waktu (ISO8601), nilai_ldr, status_lampu, mode, kejadian.
        await db.execute('''
          CREATE TABLE $tableRiwayat (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            waktu TEXT NOT NULL,
            nilai_ldr INTEGER NOT NULL,
            status_lampu TEXT NOT NULL,
            mode TEXT NOT NULL,
            kejadian TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE INDEX idx_riwayat_waktu ON $tableRiwayat(waktu DESC)
        ''');
      },
    );
  }

  /// Menyimpan satu baris riwayat baru ke SQLite.
  Future<int> insertRiwayat(RiwayatItem item) async {
    final db = await database;
    return db.insert(
      tableRiwayat,
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Mengambil daftar riwayat dalam rentang waktu `[from, to]` diurutkan terbaru dahulu.
  Future<List<RiwayatItem>> getRiwayatByRange({
    required DateTime from,
    required DateTime to,
  }) async {
    final db = await database;
    final rows = await db.query(
      tableRiwayat,
      where: 'waktu >= ? AND waktu <= ?',
      whereArgs: <Object?>[from.toIso8601String(), to.toIso8601String()],
      orderBy: 'waktu DESC, id DESC',
    );
    return rows.map(RiwayatItem.fromMap).toList();
  }

  /// Mengambil seluruh riwayat yang tersimpan di database lokal.
  Future<List<RiwayatItem>> getAllRiwayat() async {
    final db = await database;
    final rows = await db.query(
      tableRiwayat,
      orderBy: 'waktu DESC, id DESC',
    );
    return rows.map(RiwayatItem.fromMap).toList();
  }

  /// Menghapus seluruh isi tabel riwayat.
  Future<void> deleteAllRiwayat() async {
    final db = await database;
    await db.delete(tableRiwayat);
  }
}
