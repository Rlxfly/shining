import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/history_entry.dart';
import '../providers/pju_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/pastel_segmented_control.dart';
import '../widgets/screen_header.dart';

/// Layar Riwayat aktivitas PJU:
/// - Segmented Hari ini / 7 hari / 30 hari
/// - Kartu ringkasan 0xFF808EFF dengan total waktu menyala & dua chip pemicu
/// - Kartu daftar kejadian (jam WIB, mode/sumber, LDR, pil Menyala/Padam)
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PjuProvider>();
    final summary = provider.historySummary;
    final filter = provider.historyFilter;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ScreenHeader(
            subtitle: 'Log Aktivitas Offline',
            title: 'Riwayat PJU',
          ),
          const SizedBox(height: 18),

          // Segmented Hari ini / 7 hari / 30 hari
          PastelSegmentedControl<HistoryFilter>(
            selectedValue: filter,
            items: const [
              SegmentedItem(value: HistoryFilter.today, label: 'Hari ini'),
              SegmentedItem(value: HistoryFilter.sevenDays, label: '7 hari'),
              SegmentedItem(value: HistoryFilter.thirtyDays, label: '30 hari'),
            ],
            onChanged: (selected) => provider.setHistoryFilter(selected),
          ),

          const SizedBox(height: 18),

          // Kartu ringkasan 0xFF808EFF
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.withOpacityCompat(AppColors.primary, 0.30),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total waktu menyala (${filter.label})',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.withOpacityCompat(
                        AppColors.textOnPastel,
                        0.82,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    summary.formattedDuration,
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      color: AppColors.textOnPastel,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SummaryChip(
                        icon: Icons.auto_awesome_outlined,
                        label:
                            'Pemicu otomatis ${summary.autoTriggerCount}x',
                      ),
                      _SummaryChip(
                        icon: Icons.touch_app_outlined,
                        label:
                            'Kendali manual ${summary.manualTriggerCount}x',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Kartu daftar kejadian
          PjuCard(
            child: summary.entries.isEmpty
                ? const _EmptyHistoryState()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daftar kejadian (${summary.entries.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      ...List.generate(summary.entries.length, (index) {
                        final entry = summary.entries[index];
                        final isLast = index == summary.entries.length - 1;
                        return Column(
                          children: [
                            _HistoryRow(
                              entry: entry,
                              showDate: filter != HistoryFilter.today,
                            ),
                            if (!isLast)
                              Divider(
                                height: 22,
                                color: context.borderColor,
                              ),
                          ],
                        );
                      }),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SummaryChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.withOpacityCompat(Colors.white, 0.42),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.textOnPastel),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textOnPastel,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final HistoryEntry entry;
  final bool showDate;

  const _HistoryRow({
    required this.entry,
    required this.showDate,
  });

  @override
  Widget build(BuildContext context) {
    final timeStr = showDate
        ? DateFormat('dd MMM, HH:mm', 'id_ID').format(entry.timestamp)
        : DateFormat('HH:mm', 'id_ID').format(entry.timestamp);

    final Color pillColor;
    final String pillText;

    switch (entry.jenis) {
      case HistoryEventType.menyala:
        pillColor = AppColors.secondary;
        pillText = 'Menyala';
        break;
      case HistoryEventType.padam:
        pillColor = AppColors.withOpacityCompat(AppColors.accent, 0.25);
        pillText = 'Padam';
        break;
      case HistoryEventType.mode:
        pillColor = AppColors.withOpacityCompat(AppColors.primary, 0.25);
        pillText = 'Mode';
        break;
    }

    final pillTextColor = context.isDark && entry.jenis != HistoryEventType.menyala
        ? context.textPrimary
        : AppColors.textOnPastel;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '$timeStr WIB',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '• LDR ${entry.ldrPersen}%',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                entry.pemicu.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                entry.keterangan,
                style: TextStyle(
                  fontSize: 12,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: pillColor,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            pillText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: pillTextColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.withOpacityCompat(AppColors.secondary, 0.35),
            ),
            child: const Icon(
              Icons.history_toggle_off_rounded,
              size: 28,
              color: AppColors.textOnPastel,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Belum ada kejadian tercatat',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Perubahan status lampu dan mode dari Arduino akan otomatis tersimpan di SQLite lokal meskipun ponsel sedang offline.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
