import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../services/report_service.dart';
import '../theme/app_theme.dart';

/// Kartu grafik batang intensitas cahaya 24 jam menggunakan `fl_chart`.
///
/// Batang normal memakai biru langit (`0xFF80CEFF`) sedangkan jam puncak cahaya
/// ditandai dengan warna aksen ungu (`0xFFB180FF`).
class LightChartCard extends StatelessWidget {
  /// Membuat kartu grafik batang 24 jam dari [summary].
  const LightChartCard({
    super.key,
    required this.summary,
  });

  /// Data ringkasan statistik berisi 24 jam pembacaan sensor LDR.
  final ReportSummary summary;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final hasAnyData = summary.hourlyStats.any((e) => e.sampleCount > 0);
    final peakHourText = summary.peakHour != null
        ? 'Puncak pukul ${summary.peakHour!.toString().padLeft(2, '0')}:00'
        : 'Belum ada puncak';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: tokens.cardBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Intensitas Cahaya 24 Jam (LDR)',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.accent.withAlpha(70),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  peakHourText,
                  style: const TextStyle(
                    color: AppColors.textOnPastel,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Nilai lebih tinggi berarti cahaya sekitar lebih terang (0 - 1023)',
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 200,
            child: hasAnyData
                ? BarChart(
                    BarChartData(
                      maxY: 1023,
                      minY: 0,
                      alignment: BarChartAlignment.spaceBetween,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 250,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: tokens.cardBorder,
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => AppColors.textOnPastel,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final hour = group.x.toInt();
                            final stat = summary.hourlyStats[hour];
                            final hourStr = hour.toString().padLeft(2, '0');
                            return BarTooltipItem(
                              'Pukul $hourStr:00\n',
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                              children: [
                                TextSpan(
                                  text: stat.sampleCount == 0
                                      ? 'Tidak ada data'
                                      : 'LDR rata-rata: ${stat.averageLdr.round()}',
                                  style: const TextStyle(
                                    color: AppColors.secondary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 36,
                            interval: 250,
                            getTitlesWidget: (value, meta) {
                              if (value > 1000) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                space: 6,
                                child: Text(
                                  value.toInt().toString(),
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              final hour = value.toInt();
                              if (hour % 4 != 0) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                space: 6,
                                child: Text(
                                  hour.toString().padLeft(2, '0'),
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: summary.hourlyStats.map((stat) {
                        final isPeak = summary.peakHour == stat.hour &&
                            stat.sampleCount > 0;
                        return BarChartGroupData(
                          x: stat.hour,
                          barRods: [
                            BarChartRodData(
                              toY: stat.averageLdr,
                              width: 8,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                              color: isPeak
                                  ? AppColors.accent
                                  : (stat.sampleCount > 0
                                      ? AppColors.secondary
                                      : tokens.subtleSurface),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  )
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bar_chart_rounded,
                          size: 40,
                          color: tokens.textSecondary.withAlpha(140),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Belum ada data grafik untuk periode ini.',
                          style: TextStyle(
                            color: tokens.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _LegendDot(
                color: AppColors.secondary,
                label: 'Rata-rata jam',
                textColor: tokens.textSecondary,
              ),
              const SizedBox(width: 16),
              _LegendDot(
                color: AppColors.accent,
                label: 'Jam paling terang',
                textColor: tokens.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.textColor,
  });

  final Color color;
  final String label;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: textColor,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
