import 'package:flutter/material.dart';
import '../models/device_state.dart';
import '../theme/app_colors.dart';

/// Kartu "Status sinkronisasi" di layar Kontrol & Kalibrasi.
/// Menampilkan progres kirim, waktu round-trip ack dari Arduino, atau tombol
/// "Coba lagi" apabila perintah tidak dibalas dalam 5 detik.
class SyncStatusCard extends StatelessWidget {
  final SyncStatus syncStatus;
  final VoidCallback? onRetry;

  const SyncStatusCard({
    super.key,
    required this.syncStatus,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isError = syncStatus.phase == SyncPhase.timeout ||
        syncStatus.phase == SyncPhase.error;
    final isSending = syncStatus.phase == SyncPhase.sending;

    final bgColor = isError
        ? (context.isDark
            ? AppColors.withOpacityCompat(AppColors.danger, 0.20)
            : AppColors.dangerSoft)
        : AppColors.withOpacityCompat(AppColors.secondary, 0.18);

    final borderColor = isError
        ? AppColors.withOpacityCompat(AppColors.danger, 0.45)
        : AppColors.withOpacityCompat(AppColors.secondary, 0.55);

    final textColor =
        context.isDark && !isError ? context.textPrimary : AppColors.textOnPastel;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isError ? AppColors.danger : AppColors.secondary,
                ),
                child: isSending
                    ? const Padding(
                        padding: EdgeInsets.all(9),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.textOnPastel,
                        ),
                      )
                    : Icon(
                        isError
                            ? Icons.error_outline_rounded
                            : Icons.check_rounded,
                        size: 20,
                        color: isError ? Colors.white : AppColors.textOnPastel,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status sinkronisasi',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      syncStatus.message,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isError && onRetry != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnPastel,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text(
                  'Coba lagi',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
