import 'package:flutter/material.dart';

import 'package:fitme/core/theme/models/theme_config.dart';

/// FitMe's primary look: an Apple-style grouped interface (light and dark),
/// selected automatically from the phone's appearance setting.
///
/// Colors follow Apple's system palette so the app reads as familiar and calm:
/// grouped gray grounds, inset white (or graphite) groups, hairline
/// separators. FitMe orange is the only tint and marks what can be pressed;
/// data colors (protein, carbs, fats, water) are quieter system hues.
class FitMeAppleTheme {
  FitMeAppleTheme._();

  static const lightId = 'fitme-light';
  static const darkId = 'fitme-dark';

  static ThemeConfig get light => _light;
  static ThemeConfig get dark => _dark;

  static final ThemeConfig _light = ThemeConfig(
    id: lightId,
    name: 'FitMe Light',
    description: 'Grouped light interface with FitMe orange',
    version: '2.0.0',
    colors: ThemeColors(
      backgroundPrimary: const Color(0xFFF2F2F7), // systemGroupedBackground
      backgroundSecondary: const Color(0xFFFFFFFF),
      surfacePrimary: const Color(0xFFFFFFFF), // grouped cell
      surfaceSecondary: const Color(0xFFEDEDF0), // fills, segmented track
      surfaceElevated: const Color(0xFFFFFFFF),
      surfaceBorder: const Color(0x2E3C3C43), // separator
      textPrimary: const Color(0xFF000000),
      textSecondary: const Color(0xFF6C6C70), // secondaryLabel on white, 5.3:1
      textAccent: const Color(0xFFA15E00), // orange as text: 4.6:1 on the grouped ground
      textDisabled: const Color(0xFF8E8E93), // non-text only (chevrons, disabled): 3.3:1
      accent: const Color(0xFFFF9500),
      accentLight: const Color(0x26FF9500),
      accentDark: const Color(0xFFA15E00),
      success: const Color(0xFF217E38), // 4.6:1
      warning: const Color(0xFFB25000),
      error: const Color(0xFFD70015),
      info: const Color(0xFF5856D6), // indigo: AI-assisted features
      proteinColor: const Color(0xFF007AFF),
      carbsColor: const Color(0xFF34C759),
      fatsColor: const Color(0xFFAF52DE),
      waterColor: const Color(0xFF32ADE6),
      caloriesColor: const Color(0xFF000000),
      disabled: const Color(0xFFD1D1D6),
      overlay: const Color(0x66000000),
    ),
    typography: _typography,
    spacing: const ThemeSpacing(xs: 4, sm: 8, md: 16, lg: 24, xl: 32, xxl: 48),
    radius: const ThemeRadius(xs: 4, sm: 8, md: 12, lg: 16, xl: 24, full: 999),
    elevation: const ThemeElevation(
      none: [],
      sm: [BoxShadow(color: Color(0x0A000000), blurRadius: 2, offset: Offset(0, 1))],
      md: [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4))],
      lg: [BoxShadow(color: Color(0x1F000000), blurRadius: 24, offset: Offset(0, 8))],
    ),
    gradients: const ThemeGradients(
      accentGradient: [Color(0xFFFF9500), Color(0xFFFF9500)],
      successGradient: [Color(0xFF34C759), Color(0xFF34C759)],
      errorGradient: [Color(0xFFFF3B30), Color(0xFFFF3B30)],
    ),
    charts: const ThemeCharts(
      gridLineColor: Color(0x1F3C3C43),
      tooltipBackground: Color(0xFF1C1C1E),
      tooltipText: Color(0xFFFFFFFF),
      gridLineWidth: 0.5,
    ),
    animations: _animations,
  );

  static final ThemeConfig _dark = ThemeConfig(
    id: darkId,
    name: 'FitMe Dark',
    description: 'Grouped dark interface with FitMe orange',
    version: '2.0.0',
    colors: ThemeColors(
      backgroundPrimary: const Color(0xFF000000),
      backgroundSecondary: const Color(0xFF1C1C1E),
      surfacePrimary: const Color(0xFF1C1C1E), // secondarySystemGroupedBackground
      surfaceSecondary: const Color(0xFF2C2C2E),
      surfaceElevated: const Color(0xFF2C2C2E),
      surfaceBorder: const Color(0x5C545458), // separator (dark)
      textPrimary: const Color(0xFFFFFFFF),
      textSecondary: const Color(0xFF98989F),
      textAccent: const Color(0xFFFF9F0A),
      textDisabled: const Color(0xFF76767B), // 3.8:1 on groups
      accent: const Color(0xFFFF9F0A),
      accentLight: const Color(0x33FF9F0A),
      accentDark: const Color(0xFFFFB340),
      success: const Color(0xFF30D158),
      warning: const Color(0xFFFFD60A),
      error: const Color(0xFFFF453A),
      info: const Color(0xFF7D7AFF),
      proteinColor: const Color(0xFF0A84FF),
      carbsColor: const Color(0xFF30D158),
      fatsColor: const Color(0xFFBF5AF2),
      waterColor: const Color(0xFF64D2FF),
      caloriesColor: const Color(0xFFFFFFFF),
      disabled: const Color(0xFF3A3A3C),
      overlay: const Color(0x99000000),
    ),
    typography: _typography,
    spacing: const ThemeSpacing(xs: 4, sm: 8, md: 16, lg: 24, xl: 32, xxl: 48),
    radius: const ThemeRadius(xs: 4, sm: 8, md: 12, lg: 16, xl: 24, full: 999),
    elevation: const ThemeElevation(
      none: [],
      sm: [],
      md: [],
      lg: [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 8))],
    ),
    gradients: const ThemeGradients(
      accentGradient: [Color(0xFFFF9F0A), Color(0xFFFF9F0A)],
      successGradient: [Color(0xFF30D158), Color(0xFF30D158)],
      errorGradient: [Color(0xFFFF453A), Color(0xFFFF453A)],
    ),
    charts: const ThemeCharts(
      gridLineColor: Color(0x33EBEBF5),
      tooltipBackground: Color(0xFF2C2C2E),
      tooltipText: Color(0xFFFFFFFF),
      gridLineWidth: 0.5,
    ),
    animations: _animations,
  );

  static final ThemeTypography _typography = ThemeTypography(
    fontFamily: 'Inter',
    displayLargeSize: 57,
    displayMediumSize: 45,
    headlineLargeSize: 34,
    headlineMediumSize: 28,
    titleLargeSize: 22,
    titleMediumSize: 17,
    titleSmallSize: 15,
    bodyLargeSize: 17,
    bodyMediumSize: 15,
    bodySmallSize: 13,
    labelLargeSize: 15,
    labelMediumSize: 13,
  );

  static const ThemeAnimations _animations = ThemeAnimations(
    fast: Duration(milliseconds: 150),
    normal: Duration(milliseconds: 300),
    slow: Duration(milliseconds: 450),
    standardCurve: Curves.easeOutCubic,
  );
}
