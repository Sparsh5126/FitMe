import 'package:flutter/material.dart';

import 'package:fitme/core/theme/app_text_styles.dart';
import 'package:fitme/core/theme/managers/theme_manager.dart';
import 'package:fitme/core/theme/models/theme_config.dart';
import 'package:fitme/core/theme/themes/fitme_default_theme.dart';

export 'package:fitme/core/theme/tokens.dart';

/// Single entry point for styling.
///
/// * Theme colors: `AppTheme.accent`, `AppTheme.textPrimary`, … (these follow
///   the selected theme; values live in `themes/*.dart`).
/// * Text styles: `AppTheme.text.body`, `AppTheme.text.heading`, …
/// * Structural tokens (exported from tokens.dart): `Space.s16`, `Radii.md`,
///   `TypeScale.body`, `FontWeights.bold`, `FixedColors.*`.
///
/// Importing this file is enough to get all of them.
class AppTheme {
  AppTheme._();

  static ThemeColors get _c => ThemeManager.instance.activeTheme.colors;

  // ── Surfaces ──────────────────────────────
  static Color get background => _c.backgroundPrimary;
  static Color get backgroundSecondary => _c.backgroundSecondary;
  static Color get surface => _c.surfacePrimary;
  static Color get surfaceSecondary => _c.surfaceSecondary;
  static Color get surfaceElevated => _c.surfaceElevated;
  static Color get border => _c.surfaceBorder;
  static Color get overlay => _c.overlay;

  // ── Text ──────────────────────────────────
  static Color get textPrimary => _c.textPrimary;
  static Color get textSecondary => _c.textSecondary;
  static Color get textDisabled => _c.textDisabled;

  // ── Interactive ───────────────────────────
  static Color get accent => _c.accent;
  static Color get accentDark => _c.accentDark;

  /// Text/icons placed on an accent-filled surface.
  static Color get onAccent => FitMeDefaultTheme.onAccent;

  static bool get isLight =>
      FitMeDefaultTheme.brightnessOf(currentTheme) == Brightness.light;

  // ── Macro colors ──────────────────────────
  static Color get proteinColor => _c.proteinColor;
  static Color get carbsColor => _c.carbsColor;
  static Color get fatsColor => _c.fatsColor;
  static Color get waterColor => _c.waterColor;
  static Color get caloriesColor => _c.caloriesColor;

  // ── Semantic ──────────────────────────────
  static Color get success => _c.success;
  static Color get warning => _c.warning;
  static Color get error => _c.error;

  /// Informational highlights, including AI-assisted features.
  static Color get info => _c.info;

  /// [color] adjusted until it reads as text (4.5:1) on [background]
  /// (default: the group surface). Data colors like carbs green or water cyan
  /// are fine for bars and dots but too light for text in light mode; wrap
  /// them in this whenever they color words or numbers.
  static Color readable(Color color, {Color? background}) {
    final bg = background ?? surface;
    final key = (color.toARGB32(), bg.toARGB32());
    final cached = _readableCache[key];
    if (cached != null) return cached;
    var hsl = HSLColor.fromColor(color);
    final darken = bg.computeLuminance() > 0.5;
    var result = color;
    for (var i = 0; i < 40 && _contrast(result, bg) < 4.5; i++) {
      final l = (hsl.lightness + (darken ? -0.02 : 0.02)).clamp(0.0, 1.0);
      hsl = hsl.withLightness(l);
      result = hsl.toColor();
    }
    _readableCache[key] = result;
    return result;
  }

  static final Map<(int, int), Color> _readableCache = {};

  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  // ── Typography ────────────────────────────
  static AppTextStyles get text => AppTextStyles(_c);

  // ── Theme data ────────────────────────────
  static ThemeData get dark =>
      FitMeDefaultTheme.toThemeData(FitMeDefaultTheme.config);

  static ThemeConfig get currentTheme => ThemeManager.instance.activeTheme;
  static ThemeColors get currentColors => currentTheme.colors;
}
