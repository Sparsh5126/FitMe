import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fitme/core/theme/tokens.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fitme/core/theme/models/theme_config.dart';

/// FitMe Default Theme - Generated from current app styling
/// This is the base reference theme that represents the current FitMe look.
/// Future Gemini-generated themes will use this schema format.
class FitMeDefaultTheme {
  static final ThemeConfig config = ThemeConfig(
    id: 'fitme-default-amoled',
    name: 'FitMe Default',
    description: 'Original FitMe AMOLED dark theme with orange accents',
    version: '1.0.0',
    colors: ThemeColors(
      // ── Background Surfaces ──────────────────────────
      backgroundPrimary: const Color(0xFF0D0D0D), // Pure black AMOLED
      backgroundSecondary: const Color(0xFF1A1A1A), // Slightly lighter
      // ── Surface Containers ──────────────────────────
      surfacePrimary: const Color(0xFF1A1A1A),
      surfaceSecondary: const Color(0xFF242424),
      surfaceElevated: const Color(0xFF2E2E2E),
      surfaceBorder: Colors.white.withOpacity(0.06),

      // ── Text Colors ──────────────────────────────────
      textPrimary: Colors.white,
      textSecondary: const Color(0xFF888888),
      textAccent: const Color(0xFFFF9500), // Orange for call-to-action text
      textDisabled: const Color(0xFF555555),

      // ── Interactive Elements ─────────────────────────
      accent: const Color(0xFFFF9500), // Primary orange
      accentLight: const Color(0xFFFF9500).withOpacity(0.15),
      accentDark: const Color(0xFFD97600),

      // ── Semantic Colors ─────────────────────────────
      success: const Color(0xFF00E5A0), // Green
      warning: const Color(0xFFFF9500), // Orange (same as accent)
      error: const Color(0xFFFF453A), // Red
      info: const Color(0xFF00C7FF), // Cyan
      // ── Macro Colors (Nutrition) ─────────────────────
      proteinColor: const Color(0xFF4D9FFF), // Blue
      carbsColor: const Color(0xFFFF9500), // Orange
      fatsColor: const Color(0xFFAF52DE), // Purple
      waterColor: const Color(0xFF00C7FF), // Cyan
      caloriesColor: const Color(0xFFFF9500), // Orange (same as accent)
      // ── State Colors ─────────────────────────────────
      disabled: const Color(0xFF444444),
      overlay: Colors.black.withOpacity(0.54),
    ),
    typography: ThemeTypography(
      fontFamily: 'Inter',
      displayLargeSize: 57,
      displayMediumSize: 45,
      headlineLargeSize: 32,
      headlineMediumSize: 28,
      titleLargeSize: 22,
      titleMediumSize: 16,
      titleSmallSize: 14,
      bodyLargeSize: 16,
      bodyMediumSize: 14,
      bodySmallSize: 12,
      labelLargeSize: 14,
      labelMediumSize: 12,
    ),
    spacing: const ThemeSpacing(xs: 4, sm: 8, md: 16, lg: 24, xl: 32, xxl: 48),
    radius: const ThemeRadius(xs: 4, sm: 8, md: 12, lg: 16, xl: 24, full: 999),
    elevation: const ThemeElevation(
      none: [],
      sm: [BoxShadow(color: Color(0x00000000), blurRadius: 0, spreadRadius: 0)],
      md: [BoxShadow(color: Color(0x1F000000), blurRadius: 4, spreadRadius: 0)],
      lg: [
        BoxShadow(color: Color(0x3D000000), blurRadius: 12, spreadRadius: 2),
      ],
    ),
    gradients: const ThemeGradients(
      accentGradient: [Color(0xFFFF9500), Color(0xFFFF7200)],
      successGradient: [Color(0xFF00E5A0), Color(0xFF00B87A)],
      errorGradient: [Color(0xFFFF453A), Color(0xFFCC3629)],
    ),
    charts: const ThemeCharts(
      gridLineColor: Color(0xFFFFFFFF),
      tooltipBackground: Color(0xFF242424),
      tooltipText: Color(0xFFFFFFFF),
      gridLineWidth: 0.5,
    ),
    animations: const ThemeAnimations(
      fast: Duration(milliseconds: 150),
      normal: Duration(milliseconds: 300),
      slow: Duration(milliseconds: 500),
      standardCurve: Curves.easeInOut,
    ),
  );

  /// Export as JSON for storage/transmission to Gemini
  static Map<String, dynamic> toJson() => config.toJson();

  /// Light when the theme's ground is light.
  static Brightness brightnessOf(ThemeConfig theme) =>
      theme.colors.backgroundPrimary.computeLuminance() > 0.5
      ? Brightness.light
      : Brightness.dark;

  /// Ink placed on an accent fill. Black on orange keeps ≥ 7:1 contrast where
  /// white would fall near 2:1.
  static const Color onAccent = Color(0xFF000000);

  /// Get Flutter ThemeData from this configuration
  static ThemeData toThemeData(ThemeConfig theme) {
    final colors = theme.colors;
    final typo = theme.typography;

    // Light or dark is derived from the theme's own ground, so any theme
    // (built-in or generated) gets correct system chrome and Material defaults.
    final brightness = brightnessOf(theme);
    final isLight = brightness == Brightness.light;

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: colors.backgroundPrimary,
      fontFamily: typo.fontFamily,
      splashFactory: NoSplash.splashFactory,
      highlightColor: colors.textPrimary.withValues(alpha: 0.04),
      // iOS-style horizontal slide (with swipe-back) on every platform.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        },
      ),
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.accent,
        secondary: colors.accent,
        surface: colors.surfacePrimary,
        error: colors.error,
        onPrimary: onAccent,
        onSecondary: onAccent,
        onSurface: colors.textPrimary,
        onError: Colors.white,
        outline: colors.surfaceBorder,
        surfaceContainerHighest: colors.surfaceSecondary,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.backgroundPrimary,
        modalBackgroundColor: colors.backgroundPrimary,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sm * 1.5)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.textSecondary),
      // iOS-style back chevron on every app bar.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) =>
            const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
      ),
      // Subtle hairline under tab bars instead of Material's bright default.
      dividerTheme: DividerThemeData(color: colors.surfaceBorder, thickness: 1),
      tabBarTheme: TabBarThemeData(
        dividerColor: colors.surfaceBorder,
        indicatorColor: colors.accent,
        labelColor: colors.accent,
        unselectedLabelColor: colors.textSecondary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.backgroundPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: isLight
            ? SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent)
            : SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        titleTextStyle: GoogleFonts.inter(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: typo.titleLargeSize,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: colors.textPrimary),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.inter(
          color: colors.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: typo.displayLargeSize,
          letterSpacing: -1.2,
          height: 1.15,
        ),
        displayMedium: GoogleFonts.inter(
          color: colors.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: typo.displayMediumSize,
          letterSpacing: -1.0,
          height: 1.15,
        ),
        displaySmall: GoogleFonts.inter(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 36,
          letterSpacing: -0.8,
          height: 1.2,
        ),
        headlineLarge: GoogleFonts.inter(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: typo.headlineLargeSize,
          letterSpacing: -0.6,
          height: 1.2,
        ),
        headlineMedium: GoogleFonts.inter(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: typo.headlineMediumSize,
          letterSpacing: -0.4,
          height: 1.25,
        ),
        headlineSmall: GoogleFonts.inter(
          color: colors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 20,
          letterSpacing: -0.2,
          height: 1.3,
        ),
        titleLarge: GoogleFonts.inter(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: typo.titleLargeSize,
          letterSpacing: -0.3,
          height: 1.3,
        ),
        titleMedium: GoogleFonts.inter(
          color: colors.textPrimary,
          fontSize: typo.titleMediumSize,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
        titleSmall: GoogleFonts.inter(
          color: colors.textPrimary,
          fontSize: typo.titleSmallSize,
          fontWeight: FontWeight.w500,
          height: 1.35,
        ),
        bodyLarge: GoogleFonts.inter(
          color: colors.textPrimary,
          fontSize: typo.bodyLargeSize,
          fontWeight: FontWeight.w400,
          height: 1.5,
        ),
        bodyMedium: GoogleFonts.inter(
          color: colors.textSecondary,
          fontSize: typo.bodyMediumSize,
          fontWeight: FontWeight.w400,
          height: 1.45,
        ),
        bodySmall: GoogleFonts.inter(
          color: colors.textSecondary,
          fontSize: typo.bodySmallSize,
          fontWeight: FontWeight.w400,
          height: 1.4,
        ),
        labelLarge: GoogleFonts.inter(
          color: colors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: typo.labelLargeSize,
          height: 1.2,
        ),
        labelMedium: GoogleFonts.inter(
          color: colors.textSecondary,
          fontSize: typo.labelMediumSize,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.accent,
          foregroundColor: onAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(theme.radius.lg),
          ),
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.textPrimary,
          side: BorderSide(color: colors.surfaceBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(theme.radius.lg),
          ),
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            letterSpacing: 0.2,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfacePrimary,
        labelStyle: GoogleFonts.inter(
          color: colors.textSecondary,
        ),
        hintStyle: GoogleFonts.inter(
          color: colors.textSecondary,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(theme.radius.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(theme.radius.md),
          borderSide: BorderSide(color: colors.accent, width: 1.5),
        ),
      ),
      // iOS-style switch: white thumb, tinted track when on.
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.accent
              : colors.surfaceSecondary,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      // Dark HUD-style toast in both appearances.
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isLight ? const Color(0xF21C1C1E) : colors.surfaceElevated,
        actionTextColor: colors.accent,
        elevation: 0,
        contentTextStyle: GoogleFonts.inter(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(theme.radius.md),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: colors.backgroundPrimary,
        selectedItemColor: colors.accent,
        unselectedItemColor: colors.textSecondary,
        selectedLabelStyle: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}
