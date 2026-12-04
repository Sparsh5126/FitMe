import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
// FitMe design tokens: the one place for spacing, radii, type and fixed colors.
//
// Two layers:
// * Structural tokens below (spacing, radius, type scale, font family) are the
//   same in every theme, so they are compile-time constants usable in `const`
//   widgets.
// * Theme colors (background, text, accent, macro colors…) change with the
//   selected theme. They live in each ThemeConfig (themes/*.dart) and are read
//   through `AppTheme.*` (app_theme.dart). Never hard-code `Colors.*` or
//   `Color(0x…)` in feature code; add a role here or to ThemeColors instead.
// ─────────────────────────────────────────────────────────────────────────────

/// Spacing on a 4-pt grid. Use for padding, margins and gaps.
/// Tight groups use s4–s8; separation between sections uses s24+.
abstract final class Space {
  static const double s2 = 2;
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;

  /// Horizontal page gutter.
  static const double page = s16;
}

/// Corner radii.
abstract final class Radii {
  /// Small badges, progress bars.
  static const double xs = 4;

  /// Chips, small buttons.
  static const double sm = 8;

  /// Inputs, list tiles, buttons.
  static const double md = 12;

  /// Cards and panels.
  static const double lg = 16;

  /// Large cards, segmented controls.
  static const double xl = 20;

  /// Bottom sheets, hero cards.
  static const double xxl = 24;

  /// Fully rounded (pills, avatars, drag handles).
  static const double pill = 999;
}

/// Type scale (logical pixels). Pair a size with a weight from [FontWeights].
abstract final class TypeScale {
  /// Smallest allowed size (HIG minimum is 11 pt): tab labels, tiny hints.
  static const double micro = 11;

  /// Captions, metadata, nav labels.
  static const double caption = 11;

  /// Labels, chips, secondary lines (HIG footnote).
  static const double label = 13;

  /// Secondary body, list subtitles (HIG subheadline).
  static const double bodySm = 14;

  /// Body text, inputs, buttons. One step under HIG's 17 to suit Android
  /// density while staying readable one-handed in bright light.
  static const double body = 16;

  /// Card and list titles (HIG headline).
  static const double title = 17;

  /// Section titles, dialog titles.
  static const double titleLg = 18;

  /// Screen headings.
  static const double heading = 22;

  /// Big numbers inside rings and stat cards.
  static const double stat = 28;

  /// Onboarding / hero headings.
  static const double display = 32;

  /// Tab-root page titles and the one key number per screen (HIG large title).
  static const double largeTitle = 34;

  /// Hero numbers (streak count, year recap).
  static const double hero = 40;
  static const double heroLg = 48;

  /// The single giant number on the streak screen.
  static const double giant = 72;
}

abstract final class FontWeights {
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
  static const FontWeight heavy = FontWeight.w800;
  static const FontWeight black = FontWeight.w900;
}

abstract final class Fonts {
  /// App-wide typeface, applied through ThemeData (see FitMeDefaultTheme).
  static const String family = 'Inter';
}

/// Colors that do NOT change with the theme.
abstract final class FixedColors {
  /// Foreground on camera / photo surfaces (scan, barcode), which are always
  /// dark regardless of theme.
  static const Color mediaForeground = Colors.white;
  static const Color mediaForegroundMuted = Colors.white70;
  static const Color mediaControl = Colors.white24;
  static const Color mediaBackground = Colors.black;
  static const Color mediaScrim = Colors.black54;

  /// Base for drop shadows; apply alpha at the call site.
  static const Color shadow = Colors.black;

  /// 3D streak model. Each efficiency level is cast in the material it is
  /// named after: Bronze and Silver dumbbells, a Gold bar, then Platinum,
  /// Diamond and Obsidian plates. Collars carry the FitMe orange.
  static const Color steelLight = Color(0xFFF5F5F5); // chrome sleeves, bar
  static const Color collar = Color(0xFFFF9500);
  static const Color bronze = Color(0xFFC07A3E);
  static const Color silver = Color(0xFFB4B9C1);
  static const Color gold = Color(0xFFFFC433);
  static const Color platinum = Color(0xFFF1F3F6);
  static const Color diamond = Color(0xFFCDF3FC);
  static const Color diamondDeep = Color(0xFF9FE4F6);
  static const Color obsidian = Color(0xFF2B2234);
  static const Color obsidianSheen = Color(0xFF3D3050);
  static const Color plateLabel = Color(0xE6FFFFFF); // "FITME" on dark plates
  static const Color plateLabelDark = Color(0xCC1C1C1E); // on light plates
}

/// Fills for row icon tiles (the small rounded squares in grouped lists, as
/// in system Settings). Each section keeps one hue so color means "kind of
/// thing", never "pressable". The glyph on top is always white.
abstract final class TileColors {
  static const Color red = Color(0xFFFF3B30);
  static const Color orange = Color(0xFFFF9500);
  static const Color yellow = Color(0xFFFFB800);
  static const Color green = Color(0xFF34C759);
  static const Color teal = Color(0xFF30B0C7);
  static const Color blue = Color(0xFF007AFF);
  static const Color indigo = Color(0xFF5856D6);
  static const Color purple = Color(0xFFAF52DE);
  static const Color pink = Color(0xFFFF2D55);
  static const Color gray = Color(0xFF8E8E93);
  static const Color glyph = Colors.white;
}
