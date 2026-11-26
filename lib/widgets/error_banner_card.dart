import 'package:flutter/material.dart';

import '../models/bluetooth_device_info.dart';
import '../theme/app_theme.dart';

/// Banner ringkas untuk menampilkan error Bluetooth/timeout dengan tombol "Coba lagi".
class ErrorBannerCard extends StatelessWidget {
  /// Membuat kartu pesan kesalahan dengan aksi pemulihan yang jelas.
  const ErrorBannerCard({
    super.key,
    required this.error,
    required this.onRetry,
    this.onOpenSettings,
    this.onDismiss,
  });

  /// Objek error yang ingin dijelaskan kepada pengguna.
  final DeviceError error;

  /// Callback untuk tombol "Coba lagi".
  final VoidCallback onRetry;

  /// Callback opsional untuk membuka pengaturan izin sistem.
  final VoidCallback? onOpenSettings;

  /// Callback opsional untuk menutup banner.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withAlpha(20),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppColors.error, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.error,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  error.message,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
              if (onDismiss != null)
                IconButton(
                  onPressed: onDismiss,
                  tooltip: 'Tutup pesan',
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: tokens.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (error.canRetry)
                FilledButton.icon(
                  onPressed: onRetry,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba lagi'),
                ),
              if (error.canOpenSettings && onOpenSettings != null)
                OutlinedButton.icon(
                  onPressed: onOpenSettings,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.error),
                    foregroundColor: tokens.textPrimary,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.settings_rounded, size: 18),
                  label: const Text('Pengaturan HP'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
