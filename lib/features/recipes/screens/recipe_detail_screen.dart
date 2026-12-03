import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/managers/theme_manager.dart';
import 'package:fitme/features/recipes/providers/recipes_provider.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

class RecipeDetailScreen extends ConsumerStatefulWidget {
  final String recipeId;
  const RecipeDetailScreen({super.key, required this.recipeId});

  @override
  ConsumerState<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends ConsumerState<RecipeDetailScreen> {
  bool _logging = false;

  @override
  Widget build(BuildContext context) {
    final recipes = ref.watch(recipesProvider);
    final recipe = recipes.firstWhere((r) => r.id == widget.recipeId);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(recipe.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: recipe.isFavorite ? 'Remove favorite' : 'Add favorite',
            onPressed: () async {
              HapticFeedback.selectionClick();
              // Update local UI state (heart icon on Recipes screen)
              ref.read(recipesProvider.notifier).toggleFavorite(recipe.id);
              // Sync to favorites so it appears in the global Favorites tab
              await ref
                  .read(foodActionsProvider)
                  .toggleFavorite(recipe.toFoodItem());
            },
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                recipe.isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                key: ValueKey(recipe.isFavorite),
                color: recipe.isFavorite
                    ? (AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent)
                    : AppTheme.textSecondary,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(top: Space.s8, bottom: Space.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Macros + prep ─────────────────────
                  InsetGroup(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: Space.s16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _MacroChip(
                              'Calories',
                              formatCount(recipe.calories),
                              'kcal',
                              AppTheme.caloriesColor,
                            ),
                            _MacroChip(
                              'Protein',
                              '${recipe.protein.toInt()}',
                              'g',
                              AppTheme.proteinColor,
                            ),
                            _MacroChip(
                              'Carbs',
                              '${recipe.carbs.toInt()}',
                              'g',
                              AppTheme.carbsColor,
                            ),
                            _MacroChip(
                              'Fats',
                              '${recipe.fats.toInt()}',
                              'g',
                              AppTheme.fatsColor,
                            ),
                          ],
                        ),
                      ),
                      GroupRow(
                        leading: Icon(
                          Icons.timer_outlined,
                          color: AppTheme.textSecondary,
                          size: 20,
                        ),
                        title: '${recipe.prepMinutes} min prep',
                        subtitle: recipe.tags.isEmpty
                            ? null
                            : recipe.tags.join(' · '),
                      ),
                    ],
                  ),

                  // ── Ingredients ───────────────────────
                  const GroupHeader('Ingredients'),
                  InsetGroup(
                    children: [
                      for (final ing in recipe.ingredients)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.s16,
                            vertical: Space.s12,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  displayName(ing.name),
                                  style: AppTheme.text.body,
                                ),
                              ),
                              const SizedBox(width: Space.s12),
                              Text(
                                '${ing.amount.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')} ${ing.unit}',
                                style: AppTheme.text.body.copyWith(
                                  color: AppTheme.textSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),

                  // ── Steps ─────────────────────────────
                  const GroupHeader('Steps'),
                  InsetGroup(
                    separatorIndent: Space.s48,
                    children: [
                      for (final e in recipe.steps.asMap().entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.s16,
                            vertical: Space.s12,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: Space.s20,
                                child: Text(
                                  '${e.key + 1}',
                                  style: AppTheme.text.body.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeights.semibold,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: Space.s12),
                              Expanded(
                                child: Text(
                                  e.value,
                                  style: AppTheme.text.body.copyWith(height: 1.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Log as Meal CTA ───────────────────────
          SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: Space.s16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              child: PrimaryButton(
                label: 'Log as Meal',
                icon: Icons.add_circle_outline_rounded,
                loading: _logging,
                onPressed: () => _logMeal(context, recipe),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logMeal(BuildContext context, recipe) async {
    setState(() => _logging = true);
    HapticFeedback.mediumImpact();

    try {
      // Route through the shared nutrition pipeline:
      // → logs collection (home screen / streak / insights)
      // → custom_meals (Customs tab with ingredients for reuse)
      // → skips recents (recipes live in Customs, not Recents)
      await ref.read(foodActionsProvider).logRecipe(recipe);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${recipe.title} logged!'),
            duration: const Duration(seconds: 5),
            backgroundColor: ThemeManager.instance.activeTheme.colors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to log meal. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _logging = false);
    }
  }
}


/// One macro: value in its data color, unit and label in gray.
class _MacroChip extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color color;

  const _MacroChip(this.label, this.value, this.unit, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppTheme.text.statMedium.copyWith(
            color: AppTheme.readable(color),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(unit, style: AppTheme.text.caption),
        const SizedBox(height: Space.s2),
        Text(label, style: AppTheme.text.caption),
      ],
    );
  }
}
