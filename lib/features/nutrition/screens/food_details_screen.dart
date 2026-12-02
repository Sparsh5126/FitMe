import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/oil_level_selector.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/nutrition/providers/oil_level_provider.dart';
import 'package:fitme/features/nutrition/screens/quantity_selection_screen.dart';
import 'package:fitme/core/widgets/grouped.dart';

class FoodDetailsScreen extends ConsumerStatefulWidget {
  final FoodItem food;

  const FoodDetailsScreen({super.key, required this.food});

  @override
  ConsumerState<FoodDetailsScreen> createState() => _FoodDetailsScreenState();
}

class _FoodDetailsScreenState extends ConsumerState<FoodDetailsScreen> {
  OilLevel _oilLevel = OilLevel.normal;
  late bool _isOily;
  late FoodItem _displayFood;

  @override
  void initState() {
    super.initState();
    _isOily = isOilyIndianFood(widget.food.name);
    _displayFood = widget.food;
    if (_isOily) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final saved = ref.read(oilPreferenceProvider);
        final level = saved[widget.food.name.toLowerCase()] ?? OilLevel.normal;
        if (level != _oilLevel) {
          setState(() {
            _oilLevel = level;
            _displayFood = applyOilLevel(widget.food, _oilLevel);
          });
        }
      });
    }
  }

  void _onOilLevelChanged(OilLevel level) {
    setState(() {
      _oilLevel = level;
      _displayFood = applyOilLevel(widget.food, level);
    });
    ref.read(oilPreferenceProvider.notifier).set(widget.food.name, level);
  }

  @override
  Widget build(BuildContext context) {
    final food = _displayFood;
    final favoritesAsync = ref.watch(favoritesProvider);
    final isFavorite =
        favoritesAsync.value?.any((f) => f.name == food.name) ?? false;
    final linkColor = AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent;
    final amount = food.consumedAmount % 1 == 0
        ? food.consumedAmount.toInt()
        : food.consumedAmount;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(displayName(food.name), overflow: TextOverflow.ellipsis),
        actions: [
          // Favorite heart
          IconButton(
            tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
            onPressed: () async {
              HapticFeedback.mediumImpact();
              if (isFavorite) {
                await ref.read(foodActionsProvider).removeFavorite(food.name);
              } else {
                await ref.read(foodActionsProvider).addFavorite(food);
              }
            },
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                key: ValueKey(isFavorite),
                color: isFavorite ? AppTheme.error : AppTheme.textSecondary,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: Space.s24),
                children: [
                  // ── Big calorie display + serving info ──────────
                  const SizedBox(height: Space.s16),
                  Center(
                    child: Column(
                      children: [
                        Text(
                          formatCount(food.calories),
                          style: AppTheme.text.stat.copyWith(
                            fontSize: TypeScale.largeTitle,
                            fontWeight: FontWeights.bold,
                            letterSpacing: -1,
                            height: 1.1,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text('kcal', style: AppTheme.text.bodySecondary),
                        const SizedBox(height: Space.s8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$amount ${food.consumedUnit}',
                              style: AppTheme.text.label,
                            ),
                            if (food.isAiLogged) ...[
                              const SizedBox(width: Space.s12),
                              Icon(
                                Icons.auto_awesome_outlined,
                                size: 14,
                                color: AppTheme.info,
                              ),
                              const SizedBox(width: Space.s4),
                              Text(
                                'AI Estimate',
                                style: AppTheme.text.label.copyWith(
                                  color: AppTheme.info,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ── Oil/Richness Slider ───────────────
                  if (_isOily)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.page,
                        Space.s24,
                        Space.page,
                        0,
                      ),
                      child: OilLevelSelector(
                        value: _oilLevel,
                        onChanged: _onOilLevelChanged,
                      ),
                    ),

                  // ── Calories by macro ──────────────────────
                  const GroupHeader('Calories by macro'),
                  InsetGroup(
                    children: [
                      _MacroShareRow(
                        label: 'Protein',
                        value: food.protein,
                        color: AppTheme.proteinColor,
                        total: food.calories,
                        multiplier: 4,
                      ),
                      _MacroShareRow(
                        label: 'Carbs',
                        value: food.carbs,
                        color: AppTheme.carbsColor,
                        total: food.calories,
                        multiplier: 4,
                      ),
                      _MacroShareRow(
                        label: 'Fats',
                        value: food.fats,
                        color: AppTheme.fatsColor,
                        total: food.calories,
                        multiplier: 9,
                      ),
                    ],
                  ),

                  // ── Full macro table ─────────────────
                  const GroupHeader('Nutrition Facts'),
                  _NutritionTable(food: food),

                  // ── Source note ─────────────────────
                  if (food.isAiLogged)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.page + Space.s16,
                        Space.s12,
                        Space.page + Space.s16,
                        0,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: Space.s2),
                            child: Icon(
                              Icons.auto_awesome_outlined,
                              size: 14,
                              color: AppTheme.info,
                            ),
                          ),
                          const SizedBox(width: Space.s8),
                          Expanded(
                            child: Text(
                              'Macros estimated by Gemini AI. Values may not be 100% accurate.',
                              style: AppTheme.text.label,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // ── Action buttons ───────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                Space.s8,
                Space.page,
                Space.s16,
              ),
              child: Column(
                children: [
                  // Log this food (with current oil level applied)
                  PrimaryButton(
                    label: 'Log This Food',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            QuantitySelectionScreen(baseFood: _displayFood),
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.s8),
                  // Save as custom meal
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: TextButton.icon(
                      onPressed: () async {
                        HapticFeedback.lightImpact();
                        await ref.read(foodActionsProvider).saveCustomMeal(food);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Saved to Custom Meals'),
                              behavior: SnackBarBehavior.floating,
                              duration: Duration(seconds: 1),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                      label: const Text('Save as Custom Meal'),
                      style: TextButton.styleFrom(
                        foregroundColor: linkColor,
                        textStyle: AppTheme.text.body.copyWith(
                          fontWeight: FontWeights.medium,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.md),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// MACRO SHARE ROW (grams and % of calories from macro)
// ─────────────────────────────────────────────
class _MacroShareRow extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final int total;
  final int multiplier;

  const _MacroShareRow({
    required this.label,
    required this.value,
    required this.color,
    required this.total,
    required this.multiplier,
  });

  @override
  Widget build(BuildContext context) {
    final calFromMacro = value * multiplier;
    final pct = total == 0 ? 0.0 : (calFromMacro / total).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.s16,
        vertical: Space.s12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTheme.text.body.copyWith(fontWeight: FontWeights.medium),
                ),
              ),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${value}g',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeights.semibold,
                      ),
                    ),
                    TextSpan(text: '  ${(pct * 100).round()}%'),
                  ],
                ),
                style: AppTheme.text.label.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s8),
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.pill),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: pct.toDouble()),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: AppTheme.surfaceSecondary,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// NUTRITION TABLE
// ─────────────────────────────────────────────
class _NutritionTable extends StatelessWidget {
  final FoodItem food;
  const _NutritionTable({required this.food});

  @override
  Widget build(BuildContext context) {
    final fiber = (food.carbs * 0.08).round();
    final sugar = (food.carbs * 0.25).round();
    final saturated = (food.fats * 0.35).round();

    // (label, value, isSubItem)
    final rows = [
      ('Calories', '${formatCount(food.calories)} kcal', false),
      ('Total Fat', '${food.fats}g', false),
      ('Saturated Fat', '${saturated}g', true),
      ('Total Carbohydrates', '${food.carbs}g', false),
      ('Dietary Fiber', '${fiber}g', true),
      ('Sugars', '${sugar}g', true),
      ('Protein', '${food.protein}g', false),
    ];

    return InsetGroup(
      children: [
        for (final row in rows)
          Padding(
            padding: EdgeInsets.fromLTRB(
              row.$3 ? Space.s32 : Space.s16,
              Space.s12,
              Space.s16,
              Space.s12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    row.$1,
                    style: row.$3
                        ? AppTheme.text.bodySecondary
                        : AppTheme.text.body.copyWith(
                            fontWeight: FontWeights.medium,
                          ),
                  ),
                ),
                Text(
                  row.$2,
                  style: (row.$3
                          ? AppTheme.text.bodySecondary
                          : AppTheme.text.body.copyWith(
                              fontWeight: FontWeights.semibold,
                            ))
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
