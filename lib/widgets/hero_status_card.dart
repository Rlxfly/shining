import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/device_state.dart';
import '../theme/app_colors.dart';

/// Kartu status hero berwarna pastel utama (0xFF808EFF) ber-radius 28
/// dengan dua lingkaran putih transparan (13%) dekoratif di pojok kanan atas.
/// Seluruh teks dan ikon di atas warna pastel memakai 0xFF14193A.
class HeroStatusCard extends StatelessWidget {
  final DeviceStatus status;
  final bool isOffline;

  const HeroStatusCard({
    super.key,
    required this.status,
    required this.isOffline,
  });

  @override
  Widget build(BuildContext context) {
    final isLampOn = status.lamp == LampState.on;
    final formattedTime = status.lastSeen.millisecondsSinceEpoch > 0
        ? DateFormat('HH:mm', 'id_ID').format(status.lastSeen)
        : '--:--';

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.withOpacityCompat(AppColors.primary, 0.35),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Dua lingkaran putih transparan (13%) dekoratif di pojok kanan atas
            Positioned(
              top: -36,
              right: -28,
              child: Container(
                width: 136,
                height: 136,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.withOpacityCompat(Colors.white, 0.13),
                ),
              ),
            ),
            Positioned(
              top: 26,
              right: 44,
              child: Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.withOpacityCompat(Colors.white, 0.13),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Ikon lampu dalam kotak gelap
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.textOnPastel,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            isLampOn
                                ? Icons.lightbulb_rounded
                                : Icons.lightbulb_outline_rounded,
                            key: ValueKey<bool>(isLampOn),
                            color: isLampOn
                                ? AppColors.secondary
                                : const Color(0xFFA7B0D6),
                            size: 26,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Status Lampu Jalan',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.withOpacityCompat(
                                  AppColors.textOnPastel,
                                  0.78,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(opacity: anim, child: child),
                              child: Text(
                                status.lamp.label,
                                key: ValueKey<String>(status.lamp.wireValue),
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: AppColors.textOnPastel,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Pil mode aktif
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.withOpacityCompat(Colors.white, 0.42),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          status.mode.label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textOnPastel,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Bar intensitas cahaya + penanda putih di posisi ambang
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Intensitas cahaya: ${status.ldrPercent}%',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textOnPastel,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.withOpacityCompat(Colors.white, 0.35),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Ambang ${status.threshold}%',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textOnPastel,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _LightThresholdBar(
                    ldrPercent: status.ldrPercent,
                    threshold: status.threshold,
                  ),
                  const SizedBox(height: 14),

                  // Waktu pembaruan terakhir & kondisi cahaya
                  Row(
                    children: [
                      Icon(
                        isOffline
                            ? Icons.cloud_off_rounded
                            : Icons.schedule_rounded,
                        size: 16,
                        color: AppColors.textOnPastel,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isOffline
                              ? 'Terakhir aktif $formattedTime - Perangkat Offline'
                              : 'Diperbarui $formattedTime - ${status.lightConditionLabel}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textOnPastel,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LightThresholdBar extends StatelessWidget {
  final int ldrPercent;
  final int threshold;

  const _LightThresholdBar({
    required this.ldrPercent,
    required this.threshold,
  });

  @override
  Widget build(BuildContext context) {
    final lightFraction = (ldrPercent / 100).clamp(0.0, 1.0);
    final thresholdFraction = (threshold / 100).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final markerLeft = (totalWidth * thresholdFraction) - 2;

        return SizedBox(
          height: 18,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              // Track latar bar cahaya
              Container(
                height: 10,
                width: totalWidth,
                decoration: BoxDecoration(
                  color: AppColors.withOpacityCompat(AppColors.textOnPastel, 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              // Isi persentase cahaya saat ini
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                height: 10,
                width: totalWidth * lightFraction,
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              // Penanda putih pada posisi ambang batas
              Positioned(
                left: markerLeft.clamp(0.0, totalWidth - 4),
                child: Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.withOpacityCompat(
                          AppColors.textOnPastel,
                          0.28,
                        ),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
