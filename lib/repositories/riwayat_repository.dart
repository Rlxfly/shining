import '../models/riwayat_item.dart';
import '../services/db_service.dart';

/// Kontrak abstrak penyimpanan riwayat lampu jalan.
///
/// Lapisan UI dan Provider hanya bergantung pada interface ini sehingga
/// implementasi cloud (misalnya Firebase Firestore / Realtime Database)
/// dapat ditambahkan atau diganti di kemudian hari tanpa mengubah UI.
abstract class RiwayatRepository {
  /// Menyimpan satu catatan riwayat dan mengembalikan ID baris yang dibuat.
  Future<int> saveRiwayat(RiwayatItem item);

  /// Mengambil daftar riwayat pada rentang waktu `[from, to]`.
  Future<List<RiwayatItem>> fetchRiwayat({
    required DateTime from,
    required DateTime to,
  });

  /// Mengambil seluruh data riwayat (misalnya untuk ekspor CSV penuh).
  Future<List<RiwayatItem>> fetchAllRiwayat();

  /// Menghapus seluruh data riwayat yang tersimpan.
  Future<void> clearAllRiwayat();
}

/// Implementasi [RiwayatRepository] menggunakan database SQLite lokal.
///
/// Contoh pengembangan lanjutan: buat `FirebaseRiwayatRepository` yang juga
/// mengimplementasikan [RiwayatRepository] atau menyinkronkan `DbService`
/// ke Firestore secara asinkron tanpa menyentuh kode screen/widget.
class SqliteRiwayatRepository implements RiwayatRepository {
  /// Membuat repositori dengan ketergantungan [DbService].
  SqliteRiwayatRepository({DbService? dbService})
      : _dbService = dbService ?? DbService.instance;

  final DbService _dbService;

  @override
  Future<int> saveRiwayat(RiwayatItem item) {
    return _dbService.insertRiwayat(item);
  }

  @override
  Future<List<RiwayatItem>> fetchRiwayat({
    required DateTime from,
    required DateTime to,
  }) {
    return _dbService.getRiwayatByRange(from: from, to: to);
  }

  @override
  Future<List<RiwayatItem>> fetchAllRiwayat() {
    return _dbService.getAllRiwayat();
  }

  @override
  Future<void> clearAllRiwayat() {
    return _dbService.deleteAllRiwayat();
  }
}
