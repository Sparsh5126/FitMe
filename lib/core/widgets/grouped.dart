import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:fitme/core/theme/app_theme.dart';

// Shared building blocks for FitMe's grouped (Apple Health-style) layout:
// inset groups with hairline separators, small uppercase section headers,
// slim metric bars and one summary ring. Use these instead of ad-hoc cards.

final NumberFormat _thousands = NumberFormat.decimalPattern();

/// 1240 → "1,240".
String formatCount(num value) => _thousands.format(value.round());

/// Shows ALL-CAPS database names ("RICE", "PANEER TIKKA") in title case;
/// leaves mixed-case names untouched.
String displayName(String raw) {
  final name = raw.trim();
  if (name.isEmpty ||
      name != name.toUpperCase() ||
      !name.contains(RegExp('[A-Z]'))) {
    return name;
  }
  return name
      .toLowerCase()
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

/// Small uppercase label above an inset group.
class GroupHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const GroupHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.page + Space.s16,
        Space.s24,
        Space.page + Space.s16,
        Space.s8,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(title.toUpperCase(), style: AppTheme.text.overline),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Rounded inset group. Children are separated by hairlines that start at
/// [separatorIndent], like grouped table rows.
class InsetGroup extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double separatorIndent;
  final VoidCallback? onTap;

  /// Adds the page gutter around the group. Turn off inside screens that
  /// already pad their content.
  final bool inset;

  const InsetGroup({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.separatorIndent = Space.s16,
    this.onTap,
    this.inset = true,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
          Padding(
            padding: EdgeInsetsDirectional.only(start: separatorIndent),
            child: Container(height: 0.5, color: AppTheme.border),
          ),
        );
      }
      rows.add(children[i]);
    }
    final body = Padding(
      padding: padding,
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inset ? Space.page : 0),
      child: Material(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(Radii.md),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? body : InkWell(onTap: onTap, child: body),
      ),
    );
  }
}

/// Settings-style row icon: a white glyph on a small colored rounded square.
/// Pass it as a [GroupRow.leading]; use [separatorIndent] on the group so the
/// hairlines start at the text, not under the tile.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  const IconTile(this.icon, this.color, {super.key});

  static const double size = 29;
  static const double separatorIndent = Space.s16 + size + Space.s12;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(icon, color: TileColors.glyph, size: 18),
      ),
    );
  }
}

/// One grouped row: leading icon, title/subtitle, trailing value or chevron.
class GroupRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;

  const GroupRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.chevron = false,
  });

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s16,
          vertical: Space.s12,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: Space.s12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppTheme.text.body.copyWith(
                      fontWeight: FontWeights.medium,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: Space.s2),
                    Text(
                      subtitle!,
                      style: AppTheme.text.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Space.s12),
              trailing!,
            ],
            if (chevron) ...[
              const SizedBox(width: Space.s4),
              Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.textDisabled,
                size: 20,
              ),
            ],
          ],
        ),
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

/// Label, "current / goal unit", and a slim bar. Turns red when over goal
/// only if [overIsBad].
class MetricBar extends StatelessWidget {
  final String label;
  final num current;
  final num goal;
  final String unit;
  final Color color;
  final bool overIsBad;

  const MetricBar({
    super.key,
    required this.label,
    required this.current,
    required this.goal,
    required this.unit,
    required this.color,
    this.overIsBad = true,
  });

  @override
  Widget build(BuildContext context) {
    final pct = goal <= 0 ? 0.0 : (current / goal).clamp(0.0, 1.0).toDouble();
    final over = overIsBad && goal > 0 && current > goal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTheme.text.label.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeights.semibold,
                ),
              ),
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: formatCount(current),
                    style: TextStyle(
                      color: over ? AppTheme.error : AppTheme.textPrimary,
                      fontWeight: FontWeights.semibold,
                    ),
                  ),
                  TextSpan(text: ' / ${formatCount(goal)} $unit'),
                ],
              ),
              style: AppTheme.text.label.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.s4),
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.pill),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: pct),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 6,
              backgroundColor: AppTheme.surfaceSecondary,
              color: over ? AppTheme.error : color,
            ),
          ),
        ),
      ],
    );
  }
}

/// The one ring per screen: a big number in the middle, a caption beneath.
class SummaryRing extends StatelessWidget {
  final double progress;
  final String value;
  final String caption;
  final Color color;
  final double size;

  /// Optional quieter line under the caption, e.g. the goal.
  final String? detail;

  const SummaryRing({
    super.key,
    required this.progress,
    required this.value,
    required this.caption,
    required this.color,
    this.size = 136,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: 1,
                strokeWidth: 10,
                color: AppTheme.surfaceSecondary,
              ),
            ),
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 10,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: Colors.transparent,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  this.value,
                  // The screen's key number: the largest type on the page.
                  style: AppTheme.text.stat.copyWith(
                    fontSize: TypeScale.largeTitle,
                    fontWeight: FontWeights.bold,
                    letterSpacing: -1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(caption, style: AppTheme.text.caption),
                if (detail != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      detail!,
                      style: AppTheme.text.caption.copyWith(
                        color: AppTheme.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Large left-aligned page title for tab roots ("Insights", "Profile").
class LargeTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const LargeTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.page + Space.s4,
        Space.s8,
        Space.page,
        Space.s8,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTheme.text.display.copyWith(
                fontSize: TypeScale.largeTitle,
                fontWeight: FontWeights.bold,
                letterSpacing: -0.8,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// The one filled action on a screen ("Log Food", "Save", "Generate").
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.accent,
          foregroundColor: AppTheme.onAccent,
          disabledBackgroundColor: AppTheme.surfaceSecondary,
          disabledForegroundColor: AppTheme.textDisabled,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          textStyle: AppTheme.text.body.copyWith(
            fontWeight: FontWeights.semibold,
            fontSize: TypeScale.title,
          ),
        ),
        child: loading
            ? SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.textSecondary,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: Space.s8),
                  ],
                  Text(label),
                ],
              ),
      ),
    );
  }
}
