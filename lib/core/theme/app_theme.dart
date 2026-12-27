/// Frame Material Design 3 theme (sketch page 3).
///
/// Typography scale (sketch):
/// - Display 32 Bold, Title 24 Bold, Body 16 Regular, Caption 13 Regular.
/// - Arabic: IBM Plex Sans Arabic; Latin: Inter. `fontFamilyFallback`
///   keeps Latin glyphs on Inter and Arabic glyphs on Plex.
library;

import 'package:flutter/material.dart';

import 'package:frame/core/design/app_tokens.dart';
import 'package:frame/core/theme/app_colors.dart';

class AppTheme {
  AppTheme._();

  // The approved type stack: Noto Sans Arabic for Arabic, Roboto for Latin.
  static const String arabicFont = 'NotoSansArabic';
  static const String latinFont = 'Roboto';

  static const List<String> _fontFallback = <String>[
    arabicFont,
    latinFont,
  ];

  static TextTheme _textTheme(ColorScheme scheme) {
    const TextStyle display = TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      height: 1.3,
      fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
    );
    const TextStyle title = TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      height: 1.35,
      fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
    );
    const TextStyle titleMedium = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.4,
      fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
    );
    const TextStyle body = TextStyle(
      fontSize: AppTypeSizes.body,
      fontWeight: FontWeight.w400,
      height: AppTypeSizes.bodyHeight,
      letterSpacing: AppTypeSizes.bodyLetterSpacing,
      fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
    );
    const TextStyle label = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.4,
      fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
    );
    const TextStyle caption = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      height: 1.45,
      fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
    );
    return TextTheme(
      displayLarge: display.copyWith(color: scheme.onSurface),
      displayMedium: display.copyWith(color: scheme.onSurface),
      headlineMedium: title.copyWith(color: scheme.onSurface),
      titleLarge: title.copyWith(color: scheme.onSurface),
      titleMedium: titleMedium.copyWith(color: scheme.onSurface),
      bodyLarge: body.copyWith(color: scheme.onSurface),
      bodyMedium: body.copyWith(color: scheme.onSurface),
      labelLarge: label.copyWith(color: scheme.onSurface),
      labelMedium: label.copyWith(color: scheme.onSurface),
      bodySmall: caption.copyWith(color: scheme.onSurfaceVariant),
    );
  }

  static const double _minTouchTarget = 48.0;

  static ThemeData _base({
    required ColorScheme scheme,
    required Brightness brightness,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
      textTheme: _textTheme(scheme),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
        ),
      ),
      // 48x48dp minimum touch targets (sketch + WCAG 2.2 AA).
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStateProperty.all<Size>(
            const Size(_minTouchTarget, _minTouchTarget),
          ),
          iconSize: WidgetStateProperty.all<double>(24),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStateProperty.all<Size>(
            const Size(88, _minTouchTarget),
          ),
          shape: WidgetStateProperty.all<RoundedRectangleBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.chip),
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStateProperty.all<Size>(
            const Size(88, _minTouchTarget),
          ),
          shape: WidgetStateProperty.all<RoundedRectangleBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.chip),
            ),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.chip),
        ),
        labelStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
          fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: scheme.surface,
        selectedItemColor: brightness == Brightness.light
            ? AppColors.primaryOnLight
            : AppColors.primary,
        unselectedItemColor: scheme.onSurfaceVariant,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.all<TextStyle>(
          const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            fontFamily: arabicFont,
      fontFamilyFallback: _fontFallback,
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: scheme.outlineVariant,
        thumbColor: Colors.white,
        overlayColor: AppColors.primary.withValues(alpha: 0.12),
      ),
      switchTheme: SwitchThemeData(
        // Switches read by state, not by accent: green on, neutral grey off.
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected)
                  ? Colors.white
                  : brightness == Brightness.dark
                      ? const Color(0xFFB6BEC8)
                      : const Color(0xFFF7F9FB),
        ),
        trackColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected)
                  ? AppColors.switchOnTrack(brightness)
                  : AppColors.switchOffTrack(brightness),
        ),
        trackOutlineColor: WidgetStateProperty.all<Color>(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
    );
  }

  static final ThemeData light = _base(
    brightness: Brightness.light,
    scheme: const ColorScheme.light(
      primary: AppColors.primaryOnLight,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.primaryOnLight,
      onSecondary: AppColors.onPrimary,
      secondaryContainer: Color(0x33B26A00),
      onSecondaryContainer: AppColors.lightOnBackground,
      tertiary: AppColors.primaryOnLight,
      onTertiary: AppColors.onPrimary,
      surface: AppColors.lightBackground,
      onSurface: AppColors.lightOnBackground,
      onSurfaceVariant: AppColors.lightOnSurfaceVariant,
      surfaceContainerLow: AppColors.lightSurface,
      surfaceContainerHighest: AppColors.lightSurfaceVariant,
      outline: AppColors.lightOutline,
      outlineVariant: AppColors.lightOutline,
      error: AppColors.error,
    ),
  );

  static final ThemeData dark = _base(
    brightness: Brightness.dark,
    scheme: const ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.primary,
      onSecondary: AppColors.onPrimary,
      secondaryContainer: Color(0x33E0A139),
      onSecondaryContainer: AppColors.darkOnBackground,
      tertiary: AppColors.primary,
      onTertiary: AppColors.onPrimary,
      surface: AppColors.darkBackground,
      onSurface: AppColors.darkOnBackground,
      onSurfaceVariant: AppColors.darkOnSurfaceVariant,
      surfaceContainerLow: AppColors.darkSurface,
      surfaceContainerHighest: AppColors.darkSurfaceVariant,
      outline: AppColors.darkOutline,
      outlineVariant: AppColors.darkOutline,
      error: AppColors.error,
    ),
  );
}
