import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/device_state.dart';
import 'device_repository.dart';

/// Implementasi [DeviceRepository] berbasis Firebase Realtime Database
/// dengan autentikasi anonim (`firebase_auth`).
class FirebaseDeviceRepository implements DeviceRepository {
  final FirebaseAuth _auth;
  final FirebaseDatabase _database;

  FirebaseDeviceRepository({
    FirebaseAuth? auth,
    FirebaseDatabase? database,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _database = database ?? FirebaseDatabase.instance;

  @override
  Future<void> initialize() async {
    try {
      // Pastikan pengguna terautentikasi secara anonim sesuai aturan keamanan RTDB
      if (_auth.currentUser == null) {
        await _auth.signInAnonymously();
      }
    } on FirebaseAuthException catch (e) {
      throw DeviceRepositoryException(
        'Gagal autentikasi Firebase (${e.code}): ${e.message ?? 'Periksa koneksi.'}',
      );
    } catch (e) {
      throw DeviceRepositoryException('Gagal inisialisasi Firebase: $e');
    }
  }

  DatabaseReference _deviceRef(String deviceId) =>
      _database.ref('devices/$deviceId');

  @override
  Stream<DeviceData> watchDevice(String deviceId) {
    return _deviceRef(deviceId).onValue.map((event) {
      final raw = event.snapshot.value;
      final map = raw is Map<dynamic, dynamic> ? raw : null;
      return DeviceData.fromMap(deviceId, map);
    });
  }

  @override
  Future<DeviceData> fetchStatusOnce(String deviceId) async {
    try {
      final snapshot = await _deviceRef(deviceId)
          .get()
          .timeout(const Duration(seconds: 6));
      final raw = snapshot.value;
      final map = raw is Map<dynamic, dynamic> ? raw : null;
      return DeviceData.fromMap(deviceId, map);
    } on TimeoutException {
      throw const DeviceRepositoryException(
        'Waktu tunggu habis saat mengambil status dari Firebase.',
      );
    } catch (e) {
      throw DeviceRepositoryException('Gagal membaca status terbaru: $e');
    }
  }

  @override
  Future<Duration> sendCommand(String deviceId, DeviceCommand command) async {
    final ackRef = _deviceRef(deviceId).child('ack/command_id');
    final cmdRef = _deviceRef(deviceId).child('command');

    final completer = Completer<Duration>();
    late StreamSubscription<DatabaseEvent> ackSub;
    final sentAt = DateTime.now();

    // Dengarkan ack terlebih dahulu sebelum menulis command agar balasan cepat tidak terlewat
    ackSub = ackRef.onValue.listen(
      (event) {
        final ackId = event.snapshot.value?.toString();
        if (ackId == command.id && !completer.isCompleted) {
          completer.complete(DateTime.now().difference(sentAt));
        }
      },
      onError: (Object error) {
        if (!completer.isCompleted) {
          completer.completeError(
            DeviceRepositoryException('Gagal memantau ack perangkat: $error'),
          );
        }
      },
    );

    try {
      await cmdRef.set(command.toPayload());
      return await completer.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          throw const CommandTimeoutException(
            'Perintah tidak dibalas oleh Arduino dalam 5 detik. Periksa koneksi ESP8266.',
          );
        },
      );
    } finally {
      await ackSub.cancel();
    }
  }

  @override
  Future<void> updateLocation(String deviceId, DeviceLocation location) async {
    try {
      await _deviceRef(deviceId)
          .child('location')
          .set(location.toMap())
          .timeout(const Duration(seconds: 6));
    } catch (e) {
      throw DeviceRepositoryException('Gagal menyimpan lokasi ke Firebase: $e');
    }
  }

  @override
  void dispose() {
    // Firebase SDK mengelola lifecycle koneksi secara internal.
  }
}
