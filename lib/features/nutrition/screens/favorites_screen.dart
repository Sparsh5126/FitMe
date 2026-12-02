import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/nutrition/screens/quantity_selection_screen.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  static void push(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FavoritesScreen()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favAsync = ref.watch(favoritesProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Favourites')),
      body: favAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: AppTheme.textSecondary),
        ),
        error: (e, _) => Center(
          child: Text(
            '$e',
            style: AppTheme.text.body.copyWith(color: AppTheme.error),
          ),
        ),
        data: (favs) {
          if (favs.isEmpty) return const _EmptyFavourites();
          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(
              top: Space.s16,
              bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
            ),
            children: [
              InsetGroup(
                children: [for (final f in favs) _FavTile(food: f)],
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
// FAVORITE TILE
// ─────────────────────────────────────────────
class _FavTile extends ConsumerWidget {
  final FoodItem food;
  const _FavTile({required this.food});

  void _openQuantity(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => QuantitySelectionScreen(baseFood: food)),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linkColor = AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent;
    return GroupRow(
      title: displayName(food.name),
      subtitle:
          '${food.protein}g protein · ${food.carbs}g carbs · ${food.fats}g fat',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${formatCount(food.calories)} kcal',
            style: AppTheme.text.body.copyWith(
              fontWeight: FontWeights.semibold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: Space.s4),
          // Remove from favourites
          _IconAction(
            icon: Icons.favorite_rounded,
            color: AppTheme.error,
            tooltip: 'Remove from favourites',
            onTap: () {
              HapticFeedback.lightImpact();
              ref.read(foodActionsProvider).removeFavorite(food.name);
            },
          ),
          // Quick log
          _IconAction(
            icon: Icons.add_circle_outline_rounded,
            color: linkColor,
            tooltip: 'Log',
            onTap: () {
              HapticFeedback.mediumImpact();
              _openQuantity(context);
            },
          ),
        ],
      ),
      onTap: () => _openQuantity(context),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;
  const _IconAction({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(Space.s8),
        child: Icon(icon, size: 20, color: color),
      ),
    ),
  );
}

// ─────────────────────────────────────────────
// EMPTY STATE
// ─────────────────────────────────────────────
class _EmptyFavourites extends StatelessWidget {
  const _EmptyFavourites();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.s32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite_border_rounded,
            color: AppTheme.textDisabled,
            size: 40,
          ),
          const SizedBox(height: Space.s16),
          Text('No favourites yet', style: AppTheme.text.subheading),
          const SizedBox(height: Space.s8),
          Text(
            'Tap the heart on any food card to save it here.',
            style: AppTheme.text.bodySecondary,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
