import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/riwayat_item.dart';
import '../theme/app_theme.dart';

/// Baris daftar kejadian riwayat yang tersimpan di SQLite.
class RiwayatListTile extends StatelessWidget {
  /// Membuat kartu kecil untuk satu item [RiwayatItem].
  const RiwayatListTile({
    super.key,
    required this.item,
  });

  /// Entri riwayat yang akan ditampilkan.
  final RiwayatItem item;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final dateFmt = DateFormat('dd MMM, HH:mm', 'id_ID');
    final isLampOn = item.isLampOn;
    final modeText = item.mode == 'AUTO' ? 'Otomatis' : 'Manual';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: tokens.cardBorder, width: 1.1),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isLampOn ? AppColors.secondary : tokens.subtleSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isLampOn
                  ? Icons.lightbulb_rounded
                  : Icons.lightbulb_outline_rounded,
              size: 22,
              color: isLampOn ? AppColors.textOnPastel : tokens.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.kejadian,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${dateFmt.format(item.waktu)} • LDR ${item.nilaiLdr} • $modeText',
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isLampOn
                  ? AppColors.primary.withAlpha(80)
                  : tokens.subtleSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              isLampOn ? 'Menyala' : 'Padam',
              style: TextStyle(
                color: isLampOn ? AppColors.textOnPastel : tokens.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
