import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fitme/features/nutrition/providers/oil_level_provider.dart';
import 'package:fitme/core/theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// FULL SLIDER VARIANT  (used on quantity_selection & food_details screens)
// ─────────────────────────────────────────────────────────────────────────────
class OilLevelSelector extends StatelessWidget {
  final OilLevel value;
  final ValueChanged<OilLevel> onChanged;

  const OilLevelSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  static const _labels = ['Light', 'Normal', 'Heavy'];
  static const _descriptions = [
    'Less oil / ghee',
    'Standard recipe',
    'Extra ghee / fried',
  ];

  @override
  Widget build(BuildContext context) {
    final idx = value.index2;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        Space.s16,
        Space.s12,
        Space.s16,
        Space.s12,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row ─────────────────────────────────────────────────
          Row(
            children: [
              Icon(
                Icons.water_drop_outlined,
                size: 18,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(width: Space.s8),
              Text(
                'Richness',
                style: AppTheme.text.body.copyWith(
                  fontWeight: FontWeights.semibold,
                ),
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, anim) =>
                    FadeTransition(opacity: anim, child: child),
                child: Text(
                  _labels[idx],
                  key: ValueKey(idx),
                  style: AppTheme.text.bodySecondary.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeights.semibold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: Space.s8),

          // ── Slider (neutral control) ────────────────────────────────────
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 10,
                elevation: 2,
              ),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
              activeTrackColor: AppTheme.textPrimary,
              inactiveTrackColor: AppTheme.surfaceSecondary,
              thumbColor: AppTheme.isLight
                  ? AppTheme.surface
                  : AppTheme.textPrimary,
              overlayColor: AppTheme.textPrimary.withValues(alpha: 0.08),
              tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 3),
              activeTickMarkColor: AppTheme.surface,
              inactiveTickMarkColor: AppTheme.textDisabled,
            ),
            child: Slider(
              value: idx.toDouble(),
              min: 0,
              max: 2,
              divisions: 2,
              onChanged: (v) {
                HapticFeedback.selectionClick();
                onChanged(OilLevelExt.fromIndex(v.round()));
              },
            ),
          ),

          // ── Tick labels ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(3, (i) {
                final isActive = i == idx;
                return Text(
                  _labels[i],
                  style: AppTheme.text.caption.copyWith(
                    color: isActive
                        ? AppTheme.textPrimary
                        : AppTheme.textSecondary,
                    fontWeight:
                        isActive ? FontWeights.semibold : FontWeights.regular,
                  ),
                );
              }),
            ),
          ),

          const SizedBox(height: Space.s8),

          // ── Description ─────────────────────────────────────────────────
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              _descriptions[idx],
              key: ValueKey(idx),
              style: AppTheme.text.label,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// COMPACT SEGMENTED VARIANT  (used on Smart Logger food cards)
// ─────────────────────────────────────────────────────────────────────────────
class OilLevelPills extends StatelessWidget {
  final OilLevel value;
  final ValueChanged<OilLevel> onChanged;

  const OilLevelPills({
    super.key,
    required this.value,
    required this.onChanged,
  });

  static const _levels = [OilLevel.light, OilLevel.normal, OilLevel.heavy];
  static const _labels = ['Light', 'Normal', 'Heavy'];

  @override
  Widget build(BuildContext context) {
    final thumb = AppTheme.isLight ? AppTheme.surface : AppTheme.surfaceElevated;
    return Container(
      padding: const EdgeInsets.all(Space.s2),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSecondary,
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: Row(
        children: List.generate(3, (i) {
          final level = _levels[i];
          final isActive = value == level;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(level);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: Space.s4),
                decoration: BoxDecoration(
                  color: isActive ? thumb : Colors.transparent,
                  borderRadius: BorderRadius.circular(Radii.sm - Space.s2),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: FixedColors.shadow.withValues(alpha: 0.08),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  _labels[i],
                  textAlign: TextAlign.center,
                  style: AppTheme.text.caption.copyWith(
                    color: isActive
                        ? AppTheme.textPrimary
                        : AppTheme.textSecondary,
                    fontWeight:
                        isActive ? FontWeights.semibold : FontWeights.regular,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
