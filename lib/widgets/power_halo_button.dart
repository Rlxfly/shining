import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Tombol daya bulat 104 px dengan border 6 px (0xFFB180FF) dan
/// tiga lingkaran halo bertingkat (80CEFF 15%, 80CEFF 25%, B180FF 30%) di belakangnya.
/// Dilengkapi animasi 200 ms saat status lampu berubah.
class PowerHaloButton extends StatelessWidget {
  final bool isLampOn;
  final bool isManualMode;
  final bool isOffline;
  final bool isBusy;
  final VoidCallback onTap;

  const PowerHaloButton({
    super.key,
    required this.isLampOn,
    required this.isManualMode,
    required this.isOffline,
    required this.isBusy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isLampOn
        ? AppColors.secondary
        : (context.isDark ? const Color(0xFF252C4C) : const Color(0xFFE7EBFA));

    final iconColor =
        isLampOn ? AppColors.textOnPastel : context.textPrimary;

    final haloOpacityFactor = isOffline ? 0.25 : (isLampOn ? 1.0 : 0.55);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 176,
          height: 176,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Halo luar: 0xFF80CEFF 15%
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 174,
                height: 174,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.withOpacityCompat(
                    AppColors.secondary,
                    0.15 * haloOpacityFactor,
                  ),
                ),
              ),
              // Halo tengah: 0xFF80CEFF 25%
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 148,
                height: 148,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.withOpacityCompat(
                    AppColors.secondary,
                    0.25 * haloOpacityFactor,
                  ),
                ),
              ),
              // Halo dalam: 0xFFB180FF 30%
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 124,
                height: 124,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.withOpacityCompat(
                    AppColors.accent,
                    0.30 * haloOpacityFactor,
                  ),
                ),
              ),
              // Tombol daya inti 104 px dengan border 6 px 0xFFB180FF
              Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: isBusy ? null : onTap,
                  customBorder: const CircleBorder(),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: bgColor,
                      border: Border.all(
                        color: isOffline
                            ? AppColors.withOpacityCompat(AppColors.accent, 0.45)
                            : AppColors.accent,
                        width: 6,
                      ),
                    ),
                    child: Center(
                      child: isBusy
                          ? SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: iconColor,
                              ),
                            )
                          : AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: Icon(
                                Icons.power_settings_new_rounded,
                                key: ValueKey<bool>(isLampOn),
                                size: 38,
                                color: iconColor,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          isOffline
              ? 'Perangkat sedang offline'
              : (isManualMode
                  ? (isLampOn
                      ? 'Ketuk untuk memadamkan lampu'
                      : 'Ketuk untuk menyalakan lampu')
                  : 'Dikendalikan sensor LDR'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.textSecondary,
          ),
        ),
      ],
    );
  }
}
