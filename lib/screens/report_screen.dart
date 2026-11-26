import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/riwayat_provider.dart';
import '../providers/settings_provider.dart';
import '../services/report_service.dart';
import '../theme/app_theme.dart';
import '../widgets/light_chart_card.dart';
import '../widgets/metric_small_card.dart';
import '../widgets/riwayat_list_tile.dart';

/// Halaman Laporan: dua kartu ringkasan, grafik batang 24 jam, daftar riwayat SQLite,
/// ekspor CSV, hapus riwayat, serta tombol bagikan laporan.
class ReportScreen extends StatelessWidget {
  /// Membuat halaman [ReportScreen].
  const ReportScreen({super.key});

  Rect? _shareOrigin(BuildContext context) {
    final renderObject = context.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      return renderObject.localToGlobal(Offset.zero) & renderObject.size;
    }
    return null;
  }

  Future<void> _confirmDeleteAll(
    BuildContext context,
    RiwayatProvider riwayat,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Hapus Semua Riwayat?'),
        content: const Text(
          'Seluruh catatan riwayat lampu dan sensor LDR di database lokal akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await riwayat.clearAllRiwayat();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seluruh riwayat telah dihapus.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final riwayat = context.watch<RiwayatProvider>();
    final settings = context.watch<SettingsProvider>().settings;
    final summary = riwayat.summary;

    final avgLdr = summary.averageLdr.round();
    final avgCondition = summary.totalEvents == 0
        ? 'Belum ada sampel'
        : (avgLdr < settings.threshold ? 'Dominan gelap' : 'Dominan terang');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan & Riwayat'),
        actions: [
          Builder(
            builder: (btnCtx) => IconButton(
              tooltip: 'Ekspor CSV & Bagikan',
              onPressed: riwayat.items.isEmpty
                  ? null
                  : () async {
                      await riwayat.exportCsvAndShare(
                        sharePositionOrigin: _shareOrigin(btnCtx),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('File CSV siap dibagikan.'),
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.file_download_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Hapus seluruh riwayat',
            onPressed: riwayat.items.isEmpty
                ? null
                : () => _confirmDeleteAll(context, riwayat),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => riwayat.loadRiwayat(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Filter Hari ini / 7 hari
                    SegmentedButton<ReportRange>(
                      showSelectedIcon: false,
                      segments: const <ButtonSegment<ReportRange>>[
                        ButtonSegment<ReportRange>(
                          value: ReportRange.today,
                          label: Text('Hari ini'),
                        ),
                        ButtonSegment<ReportRange>(
                          value: ReportRange.last7Days,
                          label: Text('7 hari'),
                        ),
                      ],
                      selected: <ReportRange>{riwayat.range},
                      onSelectionChanged: (selected) {
                        riwayat.setRange(selected.first);
                      },
                    ),

                    const SizedBox(height: 16),

                    // Dua kartu ringkasan
                    Row(
                      children: [
                        Expanded(
                          child: MetricSmallCard(
                            icon: Icons.schedule_rounded,
                            label: 'Durasi Menyala',
                            value: ReportService.formatDuration(
                              summary.totalOnDuration,
                            ),
                            subtitle: '${summary.totalEvents} catatan tersimpan',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: MetricSmallCard(
                            icon: Icons.wb_twilight_rounded,
                            label: 'Rata-rata LDR',
                            value:
                                summary.totalEvents == 0 ? '--' : '$avgLdr',
                            subtitle: avgCondition,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Grafik batang intensitas cahaya 24 jam (fl_chart)
                    LightChartCard(summary: summary),

                    const SizedBox(height: 16),

                    // Tombol Bagikan Laporan
                    Builder(
                      builder: (btnCtx) => FilledButton.icon(
                        onPressed: () async {
                          await riwayat.shareSummaryReport(
                            sharePositionOrigin: _shareOrigin(btnCtx),
                          );
                        },
                        icon: const Icon(Icons.share_rounded),
                        label: const Text('Bagikan laporan'),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Daftar Kejadian (${riwayat.range.labelId})',
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (riwayat.items.isNotEmpty)
                          Builder(
                            builder: (btnCtx) => TextButton.icon(
                              onPressed: () async {
                                await riwayat.exportCsvAndShare(
                                  sharePositionOrigin: _shareOrigin(btnCtx),
                                );
                              },
                              icon: const Icon(Icons.table_chart_outlined, size: 18),
                              label: const Text('Ekspor CSV'),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (riwayat.isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (riwayat.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          riwayat.errorMessage!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      )
                    else if (riwayat.items.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: tokens.cardBackground,
                          borderRadius:
                              BorderRadius.circular(AppTheme.cardRadius),
                          border:
                              Border.all(color: tokens.cardBorder, width: 1.1),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.history_toggle_off_rounded,
                              size: 38,
                              color: tokens.textSecondary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Belum ada riwayat pada rentang ${riwayat.range.labelId.toLowerCase()}.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Riwayat otomatis tercatat saat status lampu atau mode berubah, serta setiap 5 menit saat terhubung.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: tokens.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                            if (settings.simulationMode) ...[
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                onPressed: () => riwayat.seedDemoData24Hours(
                                  threshold: settings.threshold,
                                ),
                                icon: const Icon(Icons.auto_graph_rounded),
                                label: const Text('Buat Data Contoh 24 Jam'),
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: riwayat.items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, index) => RiwayatListTile(
                          item: riwayat.items[index],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
