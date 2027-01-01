import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Tema Material 3 terpusat untuk seluruh ekosistem Matrix Sphere:
/// - [darkTheme]: hitam kehijauan yang menyala (Neon Emerald Cyber).
/// - [lightTheme]: putih kebiruan yang menyala (Luminous Ice-Blue).
class AppTheme {
  AppTheme._();

  /// Mode gelap: hitam kehijauan dengan aksen hijau neon menyala.
  static ThemeData get darkTheme {
    const ColorScheme scheme = ColorScheme.dark(
      primary: kGlowDarkPrimary,
      onPrimary: kGlowDarkOnPrimary,
      primaryContainer: kGlowDarkPrimaryContainer,
      onPrimaryContainer: kGlowDarkOnPrimaryContainer,
      secondary: kGlowDarkSecondary,
      onSecondary: kGlowDarkOnPrimary,
      secondaryContainer: Color(0xFF0B3F2D),
      onSecondaryContainer: Color(0xFFB5FFE0),
      tertiary: kGlowDarkTertiary,
      onTertiary: Color(0xFF002026),
      tertiaryContainer: Color(0xFF00404D),
      onTertiaryContainer: Color(0xFFA8F3FF),
      error: Color(0xFFFF5E7A),
      onError: Color(0xFF2B000A),
      surface: kGlowDarkSurface,
      onSurface: kGlowDarkTextPrimary,
      onSurfaceVariant: kGlowDarkTextSecondary,
      surfaceContainerLowest: kGlowDarkSurfaceLowest,
      surfaceContainerLow: kGlowDarkSurfaceLow,
      surfaceContainer: kGlowDarkSurfaceContainer,
      surfaceContainerHigh: kGlowDarkSurfaceHigh,
      surfaceContainerHighest: kGlowDarkSurfaceHighest,
      outline: kGlowDarkBorder,
      outlineVariant: kGlowDarkBorderSoft,
      shadow: Color(0x6600FF9C),
      surfaceTint: kGlowDarkPrimary,
    );

    final baseText = ThemeData(brightness: Brightness.dark).textTheme.apply(
          bodyColor: kGlowDarkTextPrimary,
          displayColor: kGlowDarkTextPrimary,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: kGlowDarkBackground,
      primaryColor: kGlowDarkPrimary,
      canvasColor: kGlowDarkSurface,
      shadowColor: kGlowDarkPrimary.withValues(alpha: 0.25),
      dividerColor: kGlowDarkBorderSoft,
      textTheme: baseText,
      appBarTheme: AppBarTheme(
        backgroundColor: kGlowDarkSurface,
        foregroundColor: kGlowDarkTextPrimary,
        surfaceTintColor: kGlowDarkPrimary.withValues(alpha: 0.08),
        elevation: 0,
        scrolledUnderElevation: 2,
        shadowColor: kGlowDarkPrimary.withValues(alpha: 0.28),
        iconTheme: const IconThemeData(color: kGlowDarkPrimary),
        titleTextStyle: baseText.titleLarge?.copyWith(
          color: kGlowDarkTextPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: kGlowDarkSurfaceLow,
        elevation: 0,
        shadowColor: kGlowDarkPrimary.withValues(alpha: 0.22),
        surfaceTintColor: kGlowDarkPrimary.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: kGlowDarkBorderSoft),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: kGlowDarkBorderSoft,
        thickness: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: kGlowDarkPrimary,
          foregroundColor: kGlowDarkOnPrimary,
          shadowColor: kGlowDarkPrimary.withValues(alpha: 0.45),
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: kGlowDarkPrimaryContainer,
          foregroundColor: kGlowDarkPrimary,
          shadowColor: kGlowDarkPrimary.withValues(alpha: 0.35),
          elevation: 2,
          side: const BorderSide(color: kGlowDarkBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: kGlowDarkPrimary,
          side: const BorderSide(color: kGlowDarkBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: kGlowDarkPrimary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: kGlowDarkPrimary,
        foregroundColor: kGlowDarkOnPrimary,
        elevation: 6,
        focusElevation: 8,
        hoverElevation: 8,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: kGlowDarkSurfaceLowest,
        labelStyle: const TextStyle(color: kGlowDarkTextSecondary),
        hintStyle: TextStyle(
          color: kGlowDarkTextSecondary.withValues(alpha: 0.72),
        ),
        prefixIconColor: kGlowDarkPrimary,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGlowDarkBorderSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGlowDarkPrimary, width: 1.6),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGlowDarkBorderSoft),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: kGlowDarkSurfaceContainer,
        selectedColor: kGlowDarkPrimaryContainer,
        secondarySelectedColor: kGlowDarkPrimaryContainer,
        labelStyle: const TextStyle(color: kGlowDarkTextPrimary),
        side: const BorderSide(color: kGlowDarkBorderSoft),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: kGlowDarkSurface,
        surfaceTintColor: kGlowDarkPrimary.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: kGlowDarkBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: kGlowDarkSurfaceHigh,
        contentTextStyle: const TextStyle(color: kGlowDarkTextPrimary),
        actionTextColor: kGlowDarkPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: kGlowDarkBorder),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: kGlowDarkPrimary,
        linearTrackColor: kGlowDarkSurfaceContainer,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return kGlowDarkOnPrimary;
          return kGlowDarkTextSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return kGlowDarkPrimary;
          return kGlowDarkSurfaceContainer;
        }),
      ),
    );
  }

  /// Mode terang: putih kebiruan dengan aksen biru elektrik menyala.
  static ThemeData get lightTheme {
    const ColorScheme scheme = ColorScheme.light(
      primary: kGlowLightPrimary,
      onPrimary: kGlowLightOnPrimary,
      primaryContainer: kGlowLightPrimaryContainer,
      onPrimaryContainer: kGlowLightOnPrimaryContainer,
      secondary: kGlowLightSecondary,
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFD6F3FF),
      onSecondaryContainer: Color(0xFF003247),
      tertiary: kGlowLightTertiary,
      onTertiary: Color(0xFFFFFFFF),
      tertiaryContainer: Color(0xFFDCE4FF),
      onTertiaryContainer: Color(0xFF0A1D5C),
      error: Color(0xFFE53955),
      onError: Color(0xFFFFFFFF),
      surface: kGlowLightSurface,
      onSurface: kGlowLightTextPrimary,
      onSurfaceVariant: kGlowLightTextSecondary,
      surfaceContainerLowest: kGlowLightSurfaceLowest,
      surfaceContainerLow: kGlowLightSurfaceLow,
      surfaceContainer: kGlowLightSurfaceContainer,
      surfaceContainerHigh: kGlowLightSurfaceHigh,
      surfaceContainerHighest: kGlowLightSurfaceHighest,
      outline: kGlowLightBorder,
      outlineVariant: kGlowLightBorderSoft,
      shadow: Color(0x3D0088FF),
      surfaceTint: kGlowLightPrimary,
    );

    final baseText = ThemeData(brightness: Brightness.light).textTheme.apply(
          bodyColor: kGlowLightTextPrimary,
          displayColor: kGlowLightTextPrimary,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: kGlowLightBackground,
      primaryColor: kGlowLightPrimary,
      canvasColor: kGlowLightSurface,
      shadowColor: kGlowLightPrimary.withValues(alpha: 0.22),
      dividerColor: kGlowLightBorderSoft,
      textTheme: baseText,
      appBarTheme: AppBarTheme(
        backgroundColor: kGlowLightSurfaceLowest,
        foregroundColor: kGlowLightTextPrimary,
        surfaceTintColor: kGlowLightPrimary.withValues(alpha: 0.08),
        elevation: 0,
        scrolledUnderElevation: 2,
        shadowColor: kGlowLightPrimary.withValues(alpha: 0.24),
        iconTheme: const IconThemeData(color: kGlowLightPrimary),
        titleTextStyle: baseText.titleLarge?.copyWith(
          color: kGlowLightTextPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: kGlowLightSurfaceLowest,
        elevation: 0,
        shadowColor: kGlowLightPrimary.withValues(alpha: 0.16),
        surfaceTintColor: kGlowLightPrimary.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: kGlowLightBorderSoft),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: kGlowLightBorderSoft,
        thickness: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: kGlowLightPrimary,
          foregroundColor: kGlowLightOnPrimary,
          shadowColor: kGlowLightPrimary.withValues(alpha: 0.40),
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: kGlowLightPrimaryContainer,
          foregroundColor: kGlowLightOnPrimaryContainer,
          shadowColor: kGlowLightPrimary.withValues(alpha: 0.28),
          elevation: 2,
          side: const BorderSide(color: kGlowLightBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: kGlowLightPrimary,
          side: const BorderSide(color: kGlowLightBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: kGlowLightPrimary),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: kGlowLightPrimary,
        foregroundColor: kGlowLightOnPrimary,
        elevation: 6,
        focusElevation: 8,
        hoverElevation: 8,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: kGlowLightSurfaceLowest,
        labelStyle: const TextStyle(color: kGlowLightTextSecondary),
        hintStyle: TextStyle(
          color: kGlowLightTextSecondary.withValues(alpha: 0.72),
        ),
        prefixIconColor: kGlowLightPrimary,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGlowLightBorderSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGlowLightPrimary, width: 1.6),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGlowLightBorderSoft),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: kGlowLightSurfaceLow,
        selectedColor: kGlowLightPrimaryContainer,
        secondarySelectedColor: kGlowLightPrimaryContainer,
        labelStyle: const TextStyle(color: kGlowLightTextPrimary),
        side: const BorderSide(color: kGlowLightBorderSoft),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: kGlowLightSurfaceLowest,
        surfaceTintColor: kGlowLightPrimary.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: kGlowLightBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: kGlowLightTextPrimary,
        contentTextStyle: const TextStyle(color: kGlowLightSurfaceLowest),
        actionTextColor: kGlowLightSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: kGlowLightPrimary),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: kGlowLightPrimary,
        linearTrackColor: kGlowLightPrimaryContainer,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return kGlowLightOnPrimary;
          return kGlowLightTextSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return kGlowLightPrimary;
          return kGlowLightSurfaceContainer;
        }),
      ),
    );
  }
}

TextTheme textTheme(BuildContext context) => Theme.of(context).textTheme;

extension AppThemeExtensions on BuildContext {
  TextTheme get textTheme => Theme.of(this).textTheme;
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  Color get cardColor => colorScheme.surface;
  Color get primary => colorScheme.primary;
  Color get onPrimary => colorScheme.onPrimary;
  Color get secondary => colorScheme.secondary;
  Color get onSecondary => colorScheme.onSecondary;
  Color get tertiary => colorScheme.tertiary;
  Color get onTertiary => colorScheme.onTertiary;
  Color get surface => colorScheme.surface;
  Color get onSurface => colorScheme.onSurface;
  Color get outline => colorScheme.outline;
  Color get onSurfaceVariant => colorScheme.onSurfaceVariant;
  Color get background => colorScheme.surface;
  Color get onBackground => colorScheme.onSurface;
  Color get error => colorScheme.error;
  Color get onError => colorScheme.onError;
  Color get surfaceVariant => colorScheme.surfaceContainerHighest;
  Color get primaryContainer => colorScheme.primaryContainer;
  Color get onPrimaryContainer => colorScheme.onPrimaryContainer;
  Color get secondaryContainer => colorScheme.secondaryContainer;
  Color get onSecondaryContainer => colorScheme.onSecondaryContainer;
  Color get tertiaryContainer => colorScheme.tertiaryContainer;
  Color get onTertiaryContainer => colorScheme.onTertiaryContainer;
  Color get errorContainer => colorScheme.errorContainer;
  Color get onErrorContainer => colorScheme.onErrorContainer;
  Color get inversePrimary => colorScheme.inversePrimary;
  Color get inverseSurface => colorScheme.inverseSurface;
  Color get onInverseSurface => colorScheme.onInverseSurface;
  Color get scrim => colorScheme.scrim;
  Color get shadow => colorScheme.shadow;
  Color get surfaceTint => colorScheme.surfaceTint;
  Color get surfaceContainerHighest => colorScheme.surfaceContainerHighest;
  Color get surfaceContainerHigh => colorScheme.surfaceContainerHigh;
  Color get surfaceContainer => colorScheme.surfaceContainer;
  Color get surfaceContainerLow => colorScheme.surfaceContainerLow;
  Color get surfaceContainerLowest => colorScheme.surfaceContainerLowest;
  Color get surfaceBright => colorScheme.surfaceBright;
  Color get primaryColor => colorScheme.primary;
  Color get dividerColor => Theme.of(this).dividerColor;
}
