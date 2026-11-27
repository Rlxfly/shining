import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Konfigurasi Material 3 Theme (mode terang dan mode gelap)
/// dengan tipografi Plus Jakarta Sans dan palet pastel.
class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.backgroundLight,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.textOnPastel,
        secondary: AppColors.secondary,
        onSecondary: AppColors.textOnPastel,
        tertiary: AppColors.accent,
        onTertiary: AppColors.textOnPastel,
        surface: AppColors.cardLight,
        onSurface: AppColors.textPrimaryLight,
        outline: AppColors.borderLight,
      ),
    );

    return _applySharedStyling(
      base: base,
      textPrimary: AppColors.textPrimaryLight,
      textSecondary: AppColors.textSecondaryLight,
      cardColor: AppColors.cardLight,
      borderColor: AppColors.borderLight,
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.backgroundDark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: AppColors.textOnPastel,
        secondary: AppColors.secondary,
        onSecondary: AppColors.textOnPastel,
        tertiary: AppColors.accent,
        onTertiary: AppColors.textOnPastel,
        surface: AppColors.cardDark,
        onSurface: AppColors.textPrimaryDark,
        outline: AppColors.borderDark,
      ),
    );

    return _applySharedStyling(
      base: base,
      textPrimary: AppColors.textPrimaryDark,
      textSecondary: AppColors.textSecondaryDark,
      cardColor: AppColors.cardDark,
      borderColor: AppColors.borderDark,
    );
  }

  static ThemeData _applySharedStyling({
    required ThemeData base,
    required Color textPrimary,
    required Color textSecondary,
    required Color cardColor,
    required Color borderColor,
  }) {
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    return base.copyWith(
      textTheme: textTheme.copyWith(
        // Judul layar 26 px bold dengan letter-spacing sedikit rapat
        headlineMedium: textTheme.headlineMedium?.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          color: textPrimary,
        ),
        titleMedium: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        bodyMedium: textTheme.bodyMedium?.copyWith(
          color: textPrimary,
        ),
        bodySmall: textTheme.bodySmall?.copyWith(
          color: textSecondary,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.withOpacityCompat(textSecondary, 0.25);
        }),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.textOnPastel;
          }
          return Colors.white;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.withOpacityCompat(AppColors.primary, 0.22),
        thumbColor: AppColors.primary,
        overlayColor: AppColors.withOpacityCompat(AppColors.primary, 0.16),
        trackHeight: 6,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimaryLight,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
