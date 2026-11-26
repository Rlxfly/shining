import 'package:flutter/material.dart';

import '../models/bluetooth_device_info.dart';
import '../theme/app_theme.dart';

/// Chip status koneksi Bluetooth / Simulasi di bagian atas Beranda.
class ConnectionChip extends StatelessWidget {
  /// Membuat chip status koneksi dengan aksi ketuk untuk memilih perangkat.
  const ConnectionChip({
    super.key,
    required this.status,
    required this.deviceName,
    required this.isSimulationMode,
    required this.onTap,
  });

  /// Status koneksi aktif saat ini.
  final DeviceConnectionStatus status;

  /// Nama perangkat yang terhubung atau terakhir dipakai.
  final String? deviceName;

  /// Apakah aplikasi sedang berjalan pada mode simulasi.
  final bool isSimulationMode;

  /// Callback saat chip ditekan (membuka pemilih perangkat).
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final isConnected = status == DeviceConnectionStatus.connected;
    final isConnecting = status == DeviceConnectionStatus.connecting;
    final isError = status == DeviceConnectionStatus.error;

    final Color bgColor;
    final Color borderColor;
    final Color contentColor;
    final IconData icon;
    final String label;

    if (isConnected) {
      // Chip status koneksi saat terhubung memakai biru langit 0xFF80CEFF + teks biru tua.
      bgColor = AppColors.secondary;
      borderColor = AppColors.secondary;
      contentColor = AppColors.textOnPastel;
      icon = isSimulationMode
          ? Icons.memory_rounded
          : Icons.bluetooth_connected_rounded;
      final name = deviceName ?? 'Arduino';
      label = isSimulationMode ? 'Simulasi • $name' : 'Terhubung • $name';
    } else if (isConnecting) {
      bgColor = tokens.subtleSurface;
      borderColor = AppColors.primary;
      contentColor = tokens.textPrimary;
      icon = Icons.bluetooth_searching_rounded;
      label = 'Menghubungkan perangkat...';
    } else if (isError) {
      bgColor = AppColors.error.withAlpha(24);
      borderColor = AppColors.error;
      contentColor = tokens.textPrimary;
      icon = Icons.bluetooth_disabled_rounded;
      label = 'Koneksi bermasalah • Ketuk untuk pilih';
    } else {
      bgColor = tokens.cardBackground;
      borderColor = tokens.cardBorder;
      contentColor = tokens.textSecondary;
      icon = Icons.bluetooth_rounded;
      label = 'Belum terhubung • Ketuk untuk sambungkan';
    }

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor, width: 1.2),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isConnecting)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: contentColor,
                    ),
                  )
                else
                  Icon(icon, size: 18, color: contentColor),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: contentColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: contentColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
