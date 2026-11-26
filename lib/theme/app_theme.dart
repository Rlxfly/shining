import 'package:flutter/material.dart';

/// Palet warna resmi aplikasi Lampu Jalan Otomatis.
///
/// Ketiga warna utama (primary, secondary, accent) bernuansa pastel terang,
/// sehingga seluruh teks dan ikon di atasnya wajib memakai biru tua [textOnPastel].
abstract final class AppColors {
  /// Biru keunguan (utama): kartu status, tombol utama, segmen/tab aktif, slider, saklar.
  static const Color primary = Color(0xFF808EFF);

  /// Biru langit (sekunder): lingkaran ikon lampu, chip koneksi, tombol daya menyala, batang grafik.
  static const Color secondary = Color(0xFF80CEFF);

  /// Ungu (aksen): cincin tombol daya menyala, penanda jam puncak grafik, ikon kecil.
  static const Color accent = Color(0xFFB180FF);

  /// Warna biru tua wajib untuk teks/ikon di atas permukaan pastel terang.
  static const Color textOnPastel = Color(0xFF0A1E3F);

  /// Warna netral mode terang.
  static const Color backgroundLight = Color(0xFFF6F8FF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFDCE2F5);
  static const Color textPrimaryLight = Color(0xFF0A1E3F);
  static const Color textSecondaryLight = Color(0xFF4A5B80);

  /// Warna netral mode gelap.
  static const Color backgroundDark = Color(0xFF0C1324);
  static const Color cardDark = Color(0xFF162038);
  static const Color borderDark = Color(0xFF283759);
  static const Color textPrimaryDark = Color(0xFFF0F4FF);
  static const Color textSecondaryDark = Color(0xFFA7B5D6);

  /// Warna status error.
  static const Color error = Color(0xFFE5484D);
}

/// Token warna adaptif (terang/gelap) agar widget tetap konsisten tanpa duplikasi logika.
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  /// Membuat kumpulan token warna untuk tema terang atau gelap.
  const AppThemeTokens({
    required this.cardBackground,
    required this.cardBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.subtleSurface,
  });

  /// Latar kartu netral.
  final Color cardBackground;

  /// Garis tepi kartu netral.
  final Color cardBorder;

  /// Warna teks utama di atas latar netral.
  final Color textPrimary;

  /// Warna teks sekunder di atas latar netral.
  final Color textSecondary;

  /// Latar lembut untuk elemen netral non-aktif.
  final Color subtleSurface;

  /// Mengambil [AppThemeTokens] dari [BuildContext].
  static AppThemeTokens of(BuildContext context) {
    return Theme.of(context).extension<AppThemeTokens>() ?? light;
  }

  /// Token default mode terang.
  static const AppThemeTokens light = AppThemeTokens(
    cardBackground: AppColors.cardLight,
    cardBorder: AppColors.borderLight,
    textPrimary: AppColors.textPrimaryLight,
    textSecondary: AppColors.textSecondaryLight,
    subtleSurface: Color(0xFFEDF1FD),
  );

  /// Token default mode gelap.
  static const AppThemeTokens dark = AppThemeTokens(
    cardBackground: AppColors.cardDark,
    cardBorder: AppColors.borderDark,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    subtleSurface: Color(0xFF1E2B4A),
  );

  @override
  AppThemeTokens copyWith({
    Color? cardBackground,
    Color? cardBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? subtleSurface,
  }) {
    return AppThemeTokens(
      cardBackground: cardBackground ?? this.cardBackground,
      cardBorder: cardBorder ?? this.cardBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      subtleSurface: subtleSurface ?? this.subtleSurface,
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
    );
  }
}

/// Konfigurasi Material 3 untuk tema terang dan tema gelap aplikasi.
abstract final class AppTheme {
  /// Radius sudut standar kartu dan tombol (rentang 14-18).
  static const double cardRadius = 16.0;
  static const double buttonRadius = 14.0;

  /// Tema mode terang sesuai palet pastel.
  static ThemeData get lightTheme => _buildTheme(isDark: false);

  /// Tema mode gelap yang tetap menjaga kontras teks di atas elemen pastel.
  static ThemeData get darkTheme => _buildTheme(isDark: true);

  static ThemeData _buildTheme({required bool isDark}) {
    final tokens = isDark ? AppThemeTokens.dark : AppThemeTokens.light;
    final scaffoldBg =
        isDark ? AppColors.backgroundDark : AppColors.backgroundLight;

    final colorScheme = ColorScheme(
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.textOnPastel,
      primaryContainer: AppColors.primary.withAlpha(55),
      onPrimaryContainer:
          isDark ? AppColors.textPrimaryDark : AppColors.textOnPastel,
      secondary: AppColors.secondary,
      onSecondary: AppColors.textOnPastel,
      secondaryContainer: AppColors.secondary.withAlpha(55),
      onSecondaryContainer:
          isDark ? AppColors.textPrimaryDark : AppColors.textOnPastel,
      tertiary: AppColors.accent,
      onTertiary: AppColors.textOnPastel,
      error: AppColors.error,
      onError: Colors.white,
      surface: tokens.cardBackground,
      onSurface: tokens.textPrimary,
      onSurfaceVariant: tokens.textSecondary,
      outline: tokens.cardBorder,
      outlineVariant: tokens.cardBorder,
    );

    final baseTextTheme = ThemeData(
      brightness: colorScheme.brightness,
      useMaterial3: true,
    ).textTheme;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      extensions: [tokens],
      textTheme: baseTextTheme.apply(
        bodyColor: tokens.textPrimary,
        displayColor: tokens.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: tokens.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.cardBorder,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPastel,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: tokens.cardBackground,
          foregroundColor: tokens.textPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor:
              isDark ? AppColors.secondary : AppColors.textOnPastel,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(buttonRadius),
            ),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: tokens.cardBorder, width: 1.2),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.primary;
            }
            return tokens.cardBackground;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              // Teks/ikon di atas segmen aktif 0xFF808EFF wajib biru tua.
              return AppColors.textOnPastel;
            }
            return tokens.textSecondary;
          }),
          iconColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.textOnPastel;
            }
            return tokens.textSecondary;
          }),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: tokens.cardBorder,
        thumbColor: AppColors.textOnPastel,
        overlayColor: AppColors.primary.withAlpha(50),
        valueIndicatorColor: AppColors.primary,
        valueIndicatorTextStyle: const TextStyle(
          color: AppColors.textOnPastel,
          fontWeight: FontWeight.w700,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.textOnPastel;
          }
          return tokens.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return tokens.subtleSurface;
        }),
        trackOutlineColor: WidgetStatePropertyAll(tokens.cardBorder),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.cardBackground,
        elevation: 0,
        height: 76,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primary,
        indicatorShape: const StadiumBorder(),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            // Ikon di dalam pil 0xFF808EFF selalu biru tua 0xFF0A1E3F.
            return const IconThemeData(
              color: AppColors.textOnPastel,
              size: 24,
            );
          }
          return IconThemeData(
            color: tokens.textSecondary,
            size: 24,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textOnPastel,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            );
          }
          return TextStyle(
            color: tokens.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textOnPastel,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
