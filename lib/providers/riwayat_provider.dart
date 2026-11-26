import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../models/riwayat_item.dart';
import '../repositories/riwayat_repository.dart';
import '../services/report_service.dart';

/// Provider pengelola data laporan, grafik 24 jam, ekspor CSV, dan hapus riwayat.
class RiwayatProvider extends ChangeNotifier {
  /// Membuat [RiwayatProvider] yang terhubung ke [RiwayatRepository].
  RiwayatProvider({
    required RiwayatRepository repository,
    ReportService? reportService,
  })  : _repository = repository,
        _reportService = reportService ?? ReportService() {
    _summary = _reportService.calculateSummary(
      const <RiwayatItem>[],
      range: _range,
    );
  }

  final RiwayatRepository _repository;
  final ReportService _reportService;

  ReportRange _range = ReportRange.today;
  List<RiwayatItem> _items = const <RiwayatItem>[];
  late ReportSummary _summary;
  bool _isLoading = false;
  String? _errorMessage;

  /// Filter rentang laporan aktif (`Hari ini` atau `7 hari`).
  ReportRange get range => _range;

  /// Daftar riwayat terfilter (terbaru di atas).
  List<RiwayatItem> get items => _items;

  /// Ringkasan statistik dan data grafik 24 jam.
  ReportSummary get summary => _summary;

  /// Apakah sedang memuat atau memproses data.
  bool get isLoading => _isLoading;

  /// Pesan kesalahan apabila terjadi kegagalan baca/tulis database.
  String? get errorMessage => _errorMessage;

  /// Mengganti filter rentang laporan lalu memuat ulang data SQLite.
  Future<void> setRange(ReportRange newRange) async {
    if (_range == newRange) return;
    _range = newRange;
    await loadRiwayat();
  }

  /// Memuat ulang riwayat dari repository sesuai filter [range] aktif.
  Future<void> loadRiwayat() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final startOfToday = DateTime(now.year, now.month, now.day);
      final from = _range == ReportRange.today
          ? startOfToday
          : startOfToday.subtract(const Duration(days: 6));

      _items = await _repository.fetchRiwayat(from: from, to: now);
      _summary = _reportService.calculateSummary(
        _items,
        range: _range,
        now: now,
      );
    } catch (e) {
      _errorMessage = 'Gagal memuat riwayat dari database lokal: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menambahkan satu catatan riwayat baru dan memperbarui ringkasan.
  Future<void> addRiwayat(RiwayatItem item) async {
    try {
      await _repository.saveRiwayat(item);
      await loadRiwayat();
    } catch (e) {
      debugPrint('Gagal menyimpan riwayat: $e');
    }
  }

  /// Menghapus seluruh riwayat yang tersimpan di SQLite.
  Future<void> clearAllRiwayat() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.clearAllRiwayat();
      _items = const <RiwayatItem>[];
      _summary = _reportService.calculateSummary(_items, range: _range);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Membagikan ringkasan laporan dalam format teks melalui `share_plus`.
  Future<void> shareSummaryReport({Rect? sharePositionOrigin}) async {
    // Pastikan data paling mutakhir ikut terbawa meskipun user membagikan dari Beranda.
    if (_items.isEmpty) {
      await loadRiwayat();
    }
    await _reportService.shareTextReport(
      summary: _summary,
      recentItems: _items,
      sharePositionOrigin: sharePositionOrigin,
    );
  }

  /// Mengekspor riwayat pada filter aktif ke file CSV lalu membagikannya.
  Future<void> exportCsvAndShare({Rect? sharePositionOrigin}) async {
    final targetItems =
        _items.isNotEmpty ? _items : await _repository.fetchAllRiwayat();
    await _reportService.exportAndShareCsv(
      targetItems,
      range: _range,
      sharePositionOrigin: sharePositionOrigin,
    );
  }

  /// Membuat data contoh 24 jam untuk keperluan demo/simulasi grafik & laporan.
  Future<void> seedDemoData24Hours({int threshold = 500}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final now = DateTime.now();
      bool? previousLamp;

      for (var offsetHours = 23; offsetHours >= 0; offsetHours--) {
        final timestamp = now.subtract(Duration(hours: offsetHours));
        final hour = timestamp.hour;

        // Pola cahaya alami: gelap pada malam hari (18:00-05:00), terang di siang hari.
        final rad = ((hour - 6) / 24.0) * 2 * math.pi;
        final ldr = (500 + (math.sin(rad) * 340)).round().clamp(110, 920);
        final isLampOn = ldr < threshold;

        String eventText = 'Pembaruan berkala sistem (simulasi)';
        if (previousLamp != null && previousLamp != isLampOn) {
          eventText = isLampOn
              ? 'Lampu menyala otomatis (senja/gelap)'
              : 'Lampu padam otomatis (pagi/terang)';
        } else if (offsetHours == 23) {
          eventText = isLampOn
              ? 'Lampu menyala otomatis'
              : 'Pemantauan cahaya dimulai';
        }
        previousLamp = isLampOn;

        await _repository.saveRiwayat(
          RiwayatItem(
            waktu: timestamp,
            nilaiLdr: ldr,
            statusLampu: isLampOn ? 'ON' : 'OFF',
            mode: 'AUTO',
            kejadian: eventText,
          ),
        );
      }

      await loadRiwayat();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
