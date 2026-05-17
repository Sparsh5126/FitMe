import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fitme/core/theme/models/theme_config.dart';

/// Centralized premium typography system for FitMe.
/// Inspired by high-end fitness and productivity apps like Apple Fitness, Nike Training Club, and Freeletics.
/// Uses 'Sora' for large headings, logo, titles and 'Inter' for body, stats, cards, inputs, and all other text.
class AppTextStyles {
  final ThemeColors colors;

  const AppTextStyles(this.colors);

  /// Logo / Logo Text Style
  TextStyle get logo => GoogleFonts.sora(
        color: colors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.0,
        height: 1.1,
      );

  /// Large Headings (Onboarding, Hero stats, Big milestones)
  TextStyle get display => GoogleFonts.sora(
        color: colors.textPrimary,
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.2,
        height: 1.15,
      );

  /// Main Headings (Screen Titles, Dialog titles)
  TextStyle get heading => GoogleFonts.sora(
        color: colors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.2,
      );

  /// Medium / Section Headings (Card headers, Group labels)
  TextStyle get subheading => GoogleFonts.sora(
        color: colors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.3,
      );

  /// Cards, list item titles
  TextStyle get cardTitle => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
      );

  /// Big Statistics (Nutrition grams, calories, streak days)
  TextStyle get stat => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: 26,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        height: 1.1,
      );

  /// Medium stats (Macro values, mini summaries)
  TextStyle get statMedium => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.2,
      );

  /// Body text (Main description, forms)
  TextStyle get body => GoogleFonts.inter(
        color: colors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
      );

  /// Secondary Body Text (Softer color/opacity for explanations)
  TextStyle get bodySecondary => GoogleFonts.inter(
        color: colors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.45,
      );

  /// Captions, tiny metadata, time labels
  TextStyle get caption => GoogleFonts.inter(
        color: colors.textSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w400,
        height: 1.4,
      );

  /// Button Label Text
  TextStyle get button => GoogleFonts.inter(
        color: colors.backgroundPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        height: 1.2,
      );

  /// Tab bar & Bottom Nav Labels
  TextStyle get navLabel => GoogleFonts.inter(
        color: colors.textSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.2,
      );
}

/// Extension to quickly access typography styles directly from [ThemeConfig]
extension ThemeConfigTypographyExtension on ThemeConfig {
  AppTextStyles get textStyles => AppTextStyles(colors);
}
