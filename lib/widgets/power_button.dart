import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/device_status.dart';
import '../theme/app_theme.dart';

/// Tombol daya bulat besar (92 px) dengan umpan balik getar dan animasi 200 ms.
///
/// Hanya aktif pada mode Manual. Saat mode Otomatis, tombol tampak redup
/// disertai keterangan `"Dikendalikan sensor LDR"`.
class PowerButton extends StatelessWidget {
  /// Membuat tombol daya 92 px.
  const PowerButton({
    super.key,
    required this.isLampOn,
    required this.mode,
    required this.isConnected,
    required this.isBusy,
    required this.onPressed,
  });

  /// Status nyala lampu saat ini.
  final bool isLampOn;

  /// Mode operasi saat ini (`auto` atau `manual`).
  final LampMode mode;

  /// Apakah perangkat sedang terhubung.
  final bool isConnected;

  /// Apakah ada proses pengiriman perintah yang sedang berlangsung.
  final bool isBusy;

  /// Callback saat tombol daya ditekan pada mode Manual.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final isManual = mode == LampMode.manual;
    final isInteractive = isConnected && isManual && !isBusy;

    final fillColor = isLampOn ? AppColors.secondary : tokens.cardBackground;
    final ringColor = isLampOn ? AppColors.accent : tokens.cardBorder;
    final iconColor = isLampOn ? AppColors.textOnPastel : tokens.textPrimary;

    final String helperText;
    if (!isConnected) {
      helperText = 'Sambungkan perangkat untuk mengendalikan lampu';
    } else if (!isManual) {
      helperText = 'Dikendalikan sensor LDR';
    } else if (isBusy) {
      helperText = 'Mengirim perintah ke Arduino...';
    } else {
      helperText = isLampOn
          ? 'Ketuk untuk mematikan lampu'
          : 'Ketuk untuk menyalakan lampu';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          enabled: isInteractive,
          label: isLampOn ? 'Matikan lampu jalan' : 'Nyalakan lampu jalan',
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: (!isConnected || !isManual) ? 0.45 : 1.0,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: isInteractive
                    ? () {
                        // Umpan balik getar saat tombol on/off ditekan.
                        HapticFeedback.mediumImpact();
                        onPressed();
                      }
                    : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    color: fillColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: ringColor,
                      width: isLampOn ? 4 : 2,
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
                              size: 40,
                              color: iconColor,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          helperText,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: tokens.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
