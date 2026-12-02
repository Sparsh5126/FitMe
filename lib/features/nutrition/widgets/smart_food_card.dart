import 'package:flutter/material.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

class SmartFoodCard extends StatelessWidget {
  final String id;
  final String foodName;
  final int calories;
  final int protein;
  final int carbs;
  final int fats;
  // NEW: The quantity variables
  final double consumedAmount;
  final String consumedUnit;
  final VoidCallback onDetailsTap;
  final VoidCallback onEditDoubleTap;
  final VoidCallback onDeleteSwipe;

  const SmartFoodCard({
    super.key,
    required this.id,
    required this.foodName,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.consumedAmount,
    required this.consumedUnit,
    required this.onDetailsTap,
    required this.onEditDoubleTap,
    required this.onDeleteSwipe,
  });

  static const _tabular = [FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    // Formats the number nicely (e.g., "1 serving" or "150.5 g")
    String displayAmount = consumedAmount.truncateToDouble() == consumedAmount
        ? consumedAmount.toInt().toString()
        : consumedAmount.toStringAsFixed(1);

    const margin = EdgeInsets.symmetric(
      horizontal: Space.page,
      vertical: Space.s4,
    );

    return Dismissible(
      key: Key(id),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) => onDeleteSwipe(),
      background: Container(
        margin: margin,
        padding: const EdgeInsets.only(right: Space.s20),
        decoration: BoxDecoration(
          color: AppTheme.error,
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        alignment: Alignment.centerRight,
        child: Icon(
          Icons.delete_outline_rounded,
          color: FixedColors.mediaForeground,
          size: 24,
        ),
      ),
      child: GestureDetector(
        onTap: onDetailsTap,
        onDoubleTap: onEditDoubleTap,
        child: Container(
          margin: margin,
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s16,
            vertical: Space.s12,
          ),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName(foodName),
                          style: AppTheme.text.body.copyWith(
                            fontWeight: FontWeights.semibold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: Space.s2),
                        // Displays the logged quantity
                        Text(
                          '$displayAmount $consumedUnit',
                          style: AppTheme.text.label.copyWith(
                            fontFeatures: _tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.s12),
                  Text(
                    '${formatCount(calories)} kcal',
                    style: AppTheme.text.body.copyWith(
                      fontWeight: FontWeights.semibold,
                      fontFeatures: _tabular,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.s8),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${protein}g protein',
                      style: TextStyle(color: AppTheme.readable(AppTheme.proteinColor)),
                    ),
                    TextSpan(
                      text: '  ·  ',
                      style: TextStyle(color: AppTheme.textDisabled),
                    ),
                    TextSpan(
                      text: '${carbs}g carbs',
                      style: TextStyle(color: AppTheme.readable(AppTheme.carbsColor)),
                    ),
                    TextSpan(
                      text: '  ·  ',
                      style: TextStyle(color: AppTheme.textDisabled),
                    ),
                    TextSpan(
                      text: '${fats}g fat',
                      style: TextStyle(color: AppTheme.readable(AppTheme.fatsColor)),
                    ),
                  ],
                ),
                style: AppTheme.text.label.copyWith(fontFeatures: _tabular),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
