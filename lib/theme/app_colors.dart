import 'package:flutter/material.dart';

/// Palet warna pastel dan netral untuk aplikasi Lampu Jalan Otomatis.
/// Catatan kontras: seluruh teks dan ikon di atas warna pastel
/// wajib menggunakan [textOnPastel] (0xFF14193A), bukan warna putih.
class AppColors {
  AppColors._();

  // Warna pastel utama, sekunder, dan aksen
  static const Color primary = Color(0xFF808EFF);
  static const Color secondary = Color(0xFF80CEFF);
  static const Color accent = Color(0xFFB180FF);

  // Warna teks wajib di atas latar pastel agar kontras tetap tinggi
  static const Color textOnPastel = Color(0xFF14193A);

  // Warna netral mode terang
  static const Color backgroundLight = Color(0xFFF4F6FF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFDDE2F5);
  static const Color textPrimaryLight = Color(0xFF14193A);
  static const Color textSecondaryLight = Color(0xFF4B5478);

  // Warna netral mode gelap
  static const Color backgroundDark = Color(0xFF0F1326);
  static const Color cardDark = Color(0xFF1A1F38);
  static const Color borderDark = Color(0xFF2D3559);
  static const Color textPrimaryDark = Color(0xFFF1F4FF);
  static const Color textSecondaryDark = Color(0xFFB2BBE0);

  // Warna semantik lembut
  static const Color danger = Color(0xFFE05260);
  static const Color dangerSoft = Color(0xFFFFE5E8);
  static const Color successSoft = Color(0xFFDCFCE7);

  /// Helper untuk mengatur opasitas warna tanpa peringatan deprecation
  /// lintas versi Flutter.
  static Color withOpacityCompat(Color color, double opacity) {
    final alpha = (opacity.clamp(0.0, 1.0) * 255).round();
    return color.withAlpha(alpha);
  }
}

/// Helper ekstensi Theme untuk akses cepat warna adaptif terang/gelap.
extension AppThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get bgColor =>
      isDark ? AppColors.backgroundDark : AppColors.backgroundLight;

  Color get cardColor => isDark ? AppColors.cardDark : AppColors.cardLight;

  Color get borderColor =>
      isDark ? AppColors.borderDark : AppColors.borderLight;

  Color get textPrimary =>
      isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

  Color get textSecondary =>
      isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

  Color get softNeutralSurface =>
      isDark ? const Color(0xFF232946) : const Color(0xFFEEF1FC);
}
