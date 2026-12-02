import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fitme/core/theme/models/theme_config.dart';
import 'package:fitme/core/theme/tokens.dart';

/// Named text styles built from the type scale in tokens.dart.
/// One typeface (Inter) throughout; hierarchy comes from size and weight.
/// Prefer these over ad-hoc `TextStyle(fontSize: …)`; use `.copyWith(color:)`
/// for one-off color changes.
class AppTextStyles {
  final ThemeColors colors;

  const AppTextStyles(this.colors);

  /// Logo / Logo Text Style
  TextStyle get logo => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: TypeScale.heading,
        fontWeight: FontWeights.heavy,
        letterSpacing: -0.8,
        height: 1.1,
      );

  /// Large Headings (Onboarding, Hero stats, Big milestones)
  TextStyle get display => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: TypeScale.display,
        fontWeight: FontWeights.heavy,
        letterSpacing: -1.2,
        height: 1.15,
      );

  /// Main Headings (Screen Titles, Dialog titles)
  TextStyle get heading => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: TypeScale.heading,
        fontWeight: FontWeights.bold,
        letterSpacing: -0.6,
        height: 1.2,
      );

  /// Medium / Section Headings (Card headers, Group labels)
  TextStyle get subheading => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: TypeScale.title,
        fontWeight: FontWeights.semibold,
        letterSpacing: -0.3,
        height: 1.3,
      );

  /// Cards, list item titles
  TextStyle get cardTitle => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: TypeScale.title,
        fontWeight: FontWeights.semibold,
        height: 1.35,
      );

  /// Big Statistics (Nutrition grams, calories, streak days)
  TextStyle get stat => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: TypeScale.stat,
        fontWeight: FontWeights.heavy,
        letterSpacing: -0.5,
        height: 1.1,
      );

  /// Medium stats (Macro values, mini summaries)
  TextStyle get statMedium => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: TypeScale.titleLg,
        fontWeight: FontWeights.bold,
        letterSpacing: -0.2,
        height: 1.2,
      );

  /// Body text (Main description, forms)
  TextStyle get body => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: TypeScale.body,
        fontWeight: FontWeights.regular,
        height: 1.5,
      );

  /// Secondary Body Text (Softer color/opacity for explanations)
  TextStyle get bodySecondary => GoogleFonts.inter(
        color: colors.textSecondary,
        fontSize: TypeScale.bodySm,
        fontWeight: FontWeights.regular,
        height: 1.45,
      );

  /// Captions, tiny metadata, time labels
  TextStyle get caption => GoogleFonts.inter(
        color: colors.textSecondary,
        fontSize: TypeScale.caption,
        fontWeight: FontWeights.regular,
        height: 1.4,
      );

  /// Button Label Text
  TextStyle get button => GoogleFonts.inter(
        color: colors.backgroundPrimary,
        fontSize: TypeScale.body,
        fontWeight: FontWeights.bold,
        letterSpacing: 0.2,
        height: 1.2,
      );

  /// Tab bar & Bottom Nav Labels
  TextStyle get navLabel => GoogleFonts.inter(
        color: colors.textSecondary,
        fontSize: TypeScale.caption,
        fontWeight: FontWeights.semibold,
        letterSpacing: 0.1,
        height: 1.2,
      );

  /// Labels, chips, secondary list lines
  TextStyle get label => GoogleFonts.inter(
        color: colors.textSecondary,
        fontSize: TypeScale.label,
        fontWeight: FontWeights.medium,
        height: 1.3,
      );

  /// Uppercase group labels above lists ("NOTIFICATIONS")
  TextStyle get overline => GoogleFonts.inter(
        color: colors.textSecondary,
        fontSize: TypeScale.caption,
        fontWeight: FontWeights.bold,
        letterSpacing: 1.1,
        height: 1.3,
      );
}

/// Extension to quickly access typography styles directly from [ThemeConfig]
extension ThemeConfigTypographyExtension on ThemeConfig {
  AppTextStyles get textStyles => AppTextStyles(colors);
}
