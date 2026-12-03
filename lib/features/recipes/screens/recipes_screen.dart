import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/features/recipes/providers/recipes_provider.dart';
import 'package:fitme/features/recipes/models/recipe_model.dart';
import 'package:fitme/features/recipes/screens/recipe_detail_screen.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

class RecipesScreen extends ConsumerWidget {
  const RecipesScreen({super.key});

  static const _allTags = [
    'breakfast',
    'lunch',
    'dinner',
    'post-workout',
    'high-protein',
    'budget',
    'quick',
    'vegetarian',
    'non-veg',
    'high-calorie',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipes = ref.watch(filteredRecipesProvider);
    final selectedTag = ref.watch(recipeTagFilterProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Recipes')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: Space.s8),

          // ── Tag filter chips ─────────────────────────
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              children: [
                _TagChip(
                  label: 'All',
                  selected: selectedTag == null,
                  onTap: () =>
                      ref.read(recipeTagFilterProvider.notifier).setTag(null),
                ),
                ..._allTags.map(
                  (tag) => _TagChip(
                    label: tag,
                    selected: selectedTag == tag,
                    onTap: () => ref
                        .read(recipeTagFilterProvider.notifier)
                        .setTag(selectedTag == tag ? null : tag),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: Space.s16),

          // ── Recipe list ──────────────────────────────
          Expanded(
            child: recipes.isEmpty
                ? Center(
                    child: Text(
                      'No recipes found',
                      style: AppTheme.text.bodySecondary,
                    ),
                  )
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
                    ),
                    child: InsetGroup(
                      children: [
                        for (final recipe in recipes)
                          _RecipeRow(
                            recipe: recipe,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    RecipeDetailScreen(recipeId: recipe.id),
                              ),
                            ),
                            onFavoriteTap: () async {
                              // Update local UI state (heart icon)
                              ref
                                  .read(recipesProvider.notifier)
                                  .toggleFavorite(recipe.id);
                              // Sync to saved favorites collection
                              await ref
                                  .read(foodActionsProvider)
                                  .toggleFavorite(recipe.toFoodItem());
                            },
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Tag chip (neutral: ink fill when selected) ──────────
class _TagChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TagChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: Space.s8),
        padding: const EdgeInsets.symmetric(horizontal: Space.s16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.textPrimary : AppTheme.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(
          label,
          style: AppTheme.text.label.copyWith(
            color: selected ? AppTheme.background : AppTheme.textPrimary,
            fontWeight: selected ? FontWeights.semibold : FontWeights.medium,
          ),
        ),
      ),
    );
  }
}

// ── Recipe row ───────────────────────────────────────
class _RecipeRow extends StatelessWidget {
  final RecipeModel recipe;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;

  const _RecipeRow({
    required this.recipe,
    required this.onTap,
    required this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    final meta =
        '${formatCount(recipe.calories)} kcal · '
        '${recipe.protein.toInt()}g protein · '
        '${recipe.prepMinutes}m';
    final tags = recipe.tags.take(2).join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.s16,
          Space.s12,
          Space.s4,
          Space.s12,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    style: AppTheme.text.body.copyWith(
                      fontWeight: FontWeights.semibold,
                    ),
                  ),
                  const SizedBox(height: Space.s2),
                  Text(
                    meta,
                    style: AppTheme.text.label.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: Space.s2),
                    Text(tags, style: AppTheme.text.caption),
                  ],
                ],
              ),
            ),

            // Favorite
            IconButton(
              onPressed: onFavoriteTap,
              tooltip: recipe.isFavorite ? 'Remove favorite' : 'Add favorite',
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  recipe.isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  key: ValueKey(recipe.isFavorite),
                  color: recipe.isFavorite
                      ? (AppTheme.isLight
                            ? AppTheme.accentDark
                            : AppTheme.accent)
                      : AppTheme.textSecondary,
                  size: 22,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textDisabled,
              size: 20,
            ),
            const SizedBox(width: Space.s8),
          ],
        ),
      ),
    );
  }
}
