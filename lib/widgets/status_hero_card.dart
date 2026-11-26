import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/device_status.dart';
import '../theme/app_theme.dart';

/// Kartu status utama berwarna primary (`0xFF808EFF`) pada layar Beranda.
///
/// Seluruh teks dan ikon di dalamnya memakai biru tua `0xFF0A1E3F` agar kontras terjaga.
class StatusHeroCard extends StatelessWidget {
  /// Membuat kartu status lampu jalan dengan transisi animasi 200 ms.
  const StatusHeroCard({
    super.key,
    required this.status,
    required this.isConnected,
  });

  /// Data status Arduino terbaru (`null` bila belum pernah menerima balasan).
  final DeviceStatus? status;

  /// Apakah saat ini aplikasi terhubung ke perangkat.
  final bool isConnected;

  @override
  Widget build(BuildContext context) {
    final isLampOn = status?.isLampOn ?? false;
    final timeFormatter = DateFormat('HH:mm:ss', 'id_ID');
    final updatedLabel = status == null
        ? 'Belum ada data dari perangkat'
        : 'Diperbarui pukul ${timeFormatter.format(status!.updatedAt)}';

    final statusTitle = status == null
        ? 'Menunggu Status'
        : (isLampOn ? 'Menyala' : 'Padam');

    final modeDesc = status == null
        ? (isConnected
            ? 'Meminta pembacaan sensor LDR...'
            : 'Hubungkan Bluetooth atau aktifkan simulasi')
        : 'Mode ${status!.mode.labelId} • Cahaya ${status!.lightConditionLabel}';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Row(
        children: [
          // Lingkaran ikon lampu berwarna sekunder 0xFF80CEFF dengan ikon biru tua.
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              shape: BoxShape.circle,
              border: Border.all(
                color: isLampOn
                    ? AppColors.accent
                    : AppColors.textOnPastel.withAlpha(45),
                width: isLampOn ? 3 : 1.5,
              ),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isLampOn
                    ? Icons.lightbulb_rounded
                    : Icons.lightbulb_outline_rounded,
                key: ValueKey<bool>(isLampOn),
                size: 32,
                color: AppColors.textOnPastel,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status Lampu Jalan',
                  style: TextStyle(
                    color: AppColors.textOnPastel.withAlpha(205),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: child,
                  ),
                  child: Align(
                    key: ValueKey<String>(statusTitle),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      statusTitle,
                      style: const TextStyle(
                        color: AppColors.textOnPastel,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  modeDesc,
                  style: const TextStyle(
                    color: AppColors.textOnPastel,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  updatedLabel,
                  style: TextStyle(
                    color: AppColors.textOnPastel.withAlpha(210),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
