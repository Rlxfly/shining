import 'dart:io';
import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/riwayat_item.dart';

/// Rentang filter laporan riwayat.
enum ReportRange {
  /// Data hari ini sejak pukul 00:00.
  today,

  /// Data 7 hari terakhir termasuk hari ini.
  last7Days;

  /// Label berbahasa Indonesia untuk filter di antarmuka.
  String get labelId => this == ReportRange.today ? 'Hari ini' : '7 hari';
}

/// Statistik intensitas cahaya LDR per jam (0-23) untuk grafik batang 24 jam.
class HourlyLdrStat {
  /// Membuat data batang grafik per jam.
  const HourlyLdrStat({
    required this.hour,
    required this.averageLdr,
    required this.sampleCount,
  });

  /// Jam ke-`0` sampai `23`.
  final int hour;

  /// Rata-rata nilai LDR pada jam tersebut (`0` jika belum ada sampel).
  final double averageLdr;

  /// Jumlah catatan riwayat pada jam tersebut.
  final int sampleCount;
}

/// Ringkasan statistik laporan lampu jalan untuk periode tertentu.
class ReportSummary {
  /// Membuat objek [ReportSummary].
  const ReportSummary({
    required this.range,
    required this.totalOnDuration,
    required this.averageLdr,
    required this.hourlyStats,
    required this.peakHour,
    required this.totalEvents,
  });

  /// Rentang waktu laporan.
  final ReportRange range;

  /// Total estimasi durasi lampu dalam kondisi menyala.
  final Duration totalOnDuration;

  /// Rata-rata nilai pembacaan sensor LDR.
  final double averageLdr;

  /// 24 bucket statistik dari jam 00:00 sampai 23:00.
  final List<HourlyLdrStat> hourlyStats;

  /// Jam dengan rata-rata LDR tertinggi (puncak cahaya), atau `null` jika kosong.
  final int? peakHour;

  /// Jumlah total catatan riwayat pada periode ini.
  final int totalEvents;
}

/// Layanan analitik, pembentukan ringkasan teks, ekspor CSV, dan berbagi laporan.
class ReportService {
  /// Menghitung ringkasan statistik dan grafik 24 jam dari daftar [items].
  ReportSummary calculateSummary(
    List<RiwayatItem> items, {
    required ReportRange range,
    DateTime? now,
  }) {
    if (items.isEmpty) {
      return ReportSummary(
        range: range,
        totalOnDuration: Duration.zero,
        averageLdr: 0,
        hourlyStats: List<HourlyLdrStat>.generate(
          24,
          (hour) => HourlyLdrStat(hour: hour, averageLdr: 0, sampleCount: 0),
        ),
        peakHour: null,
        totalEvents: 0,
      );
    }

    final currentNow = now ?? DateTime.now();
    // Urutkan menaik berdasarkan waktu agar perhitungan durasi menyala akurat.
    final sorted = List<RiwayatItem>.from(items)
      ..sort((a, b) => a.waktu.compareTo(b.waktu));

    var onSeconds = 0;
    var ldrSum = 0;
    final hourSums = List<int>.filled(24, 0);
    final hourCounts = List<int>.filled(24, 0);

    for (var i = 0; i < sorted.length; i++) {
      final item = sorted[i];
      ldrSum += item.nilaiLdr;

      final hour = item.waktu.hour;
      hourSums[hour] += item.nilaiLdr;
      hourCounts[hour] += 1;

      if (item.isLampOn) {
        if (i + 1 < sorted.length) {
          final delta = sorted[i + 1].waktu.difference(item.waktu).inSeconds;
          // Batasi jeda maksimum antar log agar hari ketika alat mati lama tidak dihitung menyala terus.
          if (delta > 0) {
            onSeconds += delta > 1800 ? 300 : delta;
          }
        } else {
          // Untuk entri paling baru yang masih ON, hitung durasi berjalan hingga saat ini (maks 10 menit).
          final tailDelta = currentNow.difference(item.waktu).inSeconds;
          if (tailDelta > 0 && tailDelta <= 600) {
            onSeconds += tailDelta;
          }
        }
      }
    }

    int? peakHour;
    double highestAvg = -1;
    final hourlyStats = List<HourlyLdrStat>.generate(24, (hour) {
      final count = hourCounts[hour];
      final avg = count > 0 ? hourSums[hour] / count : 0.0;
      if (count > 0 && avg > highestAvg) {
        highestAvg = avg;
        peakHour = hour;
      }
      return HourlyLdrStat(
        hour: hour,
        averageLdr: avg,
        sampleCount: count,
      );
    });

    return ReportSummary(
      range: range,
      totalOnDuration: Duration(seconds: onSeconds),
      averageLdr: ldrSum / sorted.length,
      hourlyStats: hourlyStats,
      peakHour: peakHour,
      totalEvents: sorted.length,
    );
  }

  /// Memformat [Duration] menjadi teks ringkas bahasa Indonesia (mis. `2 jam 15 mnt`).
  static String formatDuration(Duration duration) {
    final totalMinutes = duration.inMinutes;
    if (totalMinutes <= 0) {
      final seconds = duration.inSeconds;
      return seconds > 0 ? '$seconds dtk' : '0 mnt';
    }
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours == 0) return '$minutes mnt';
    if (minutes == 0) return '$hours jam';
    return '$hours jam $minutes mnt';
  }

  /// Membentuk ringkasan laporan dalam format teks siap bagikan lewat WhatsApp/Email.
  String buildTextReport({
    required ReportSummary summary,
    required List<RiwayatItem> recentItems,
    DateTime? generatedAt,
  }) {
    final now = generatedAt ?? DateTime.now();
    final dateFmt = DateFormat('EEEE, d MMMM yyyy HH:mm', 'id_ID');
    final timeFmt = DateFormat('dd/MM HH:mm', 'id_ID');

    final buffer = StringBuffer()
      ..writeln('=== LAPORAN LAMPU JALAN OTOMATIS ===')
      ..writeln('Tanggal Laporan : ${dateFmt.format(now)}')
      ..writeln('Periode Data    : ${summary.range.labelId}')
      ..writeln(
        'Total Menyala   : ${formatDuration(summary.totalOnDuration)}',
      )
      ..writeln(
        'Rata-rata LDR   : ${summary.averageLdr.round()} / 1023',
      );

    if (summary.peakHour != null) {
      final hourLabel = summary.peakHour!.toString().padLeft(2, '0');
      buffer.writeln('Puncak Cahaya   : Pukul $hourLabel:00');
    }

    buffer
      ..writeln('Total Catatan   : ${summary.totalEvents} kejadian')
      ..writeln('')
      ..writeln('Kejadian Terbaru:');

    if (recentItems.isEmpty) {
      buffer.writeln('- Belum ada catatan riwayat pada periode ini.');
    } else {
      final limit = recentItems.length > 8 ? 8 : recentItems.length;
      for (var i = 0; i < limit; i++) {
        final item = recentItems[i];
        final lampLabel = item.isLampOn ? 'Menyala' : 'Padam';
        buffer.writeln(
          '- [${timeFmt.format(item.waktu)}] $lampLabel (${item.mode}) '
          '| LDR: ${item.nilaiLdr} | ${item.kejadian}',
        );
      }
    }

    return buffer.toString().trim();
  }

  /// Membagikan ringkasan laporan teks melalui `share_plus`.
  Future<void> shareTextReport({
    required ReportSummary summary,
    required List<RiwayatItem> recentItems,
    Rect? sharePositionOrigin,
  }) async {
    final text = buildTextReport(
      summary: summary,
      recentItems: recentItems,
    );

    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: 'Laporan Lampu Jalan Otomatis (${summary.range.labelId})',
        title: 'Bagikan Laporan Lampu Jalan',
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  /// Menghasilkan isi CSV dari daftar riwayat.
  String buildCsvContent(List<RiwayatItem> items) {
    final buffer = StringBuffer()
      ..writeln('id,waktu_iso8601,nilai_ldr,status_lampu,mode,kejadian');

    for (final item in items) {
      final escapedEvent = '"${item.kejadian.replaceAll('"', '""')}"';
      buffer.writeln(
        '${item.id ?? ''},'
        '${item.waktu.toIso8601String()},'
        '${item.nilaiLdr},'
        '${item.statusLampu},'
        '${item.mode},'
        '$escapedEvent',
      );
    }
    return buffer.toString();
  }

  /// Mengekspor daftar riwayat ke file `.csv` sementara lalu membagikannya lewat `share_plus`.
  Future<File> exportAndShareCsv(
    List<RiwayatItem> items, {
    required ReportRange range,
    Rect? sharePositionOrigin,
  }) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final filePath = p.join(dir.path, 'riwayat_lampu_jalan_$stamp.csv');

    final file = File(filePath);
    await file.writeAsString(buildCsvContent(items));

    await SharePlus.instance.share(
      ShareParams(
        text:
            'Ekspor data riwayat Lampu Jalan Otomatis (${range.labelId}, ${items.length} baris).',
        subject: 'Data CSV Lampu Jalan Otomatis',
        files: <XFile>[XFile(file.path, mimeType: 'text/csv')],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );

    return file;
  }
}
