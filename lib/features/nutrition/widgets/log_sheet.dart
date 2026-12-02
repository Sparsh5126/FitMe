import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/nutrition/services/food_search_service.dart';
import 'package:fitme/features/nutrition/screens/quantity_selection_screen.dart';
import 'package:fitme/features/nutrition/screens/add_community_food_screen.dart';
import 'package:fitme/features/nutrition/widgets/barcode_scanner_screen.dart';
import 'package:fitme/features/nutrition/widgets/custom_meal_form.dart';
import 'package:fitme/core/widgets/grouped.dart';

class LogSheet extends ConsumerStatefulWidget {
  /// When true the search fills a page (the Search tab) instead of a sheet.
  final bool embedded;
  const LogSheet({super.key, this.embedded = false});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const LogSheet(),
    );
  }

  @override
  ConsumerState<LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends ConsumerState<LogSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<FoodItem> _searchResults = [];
  bool _isSearching = false;
  bool _hasSearched = false;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Set<String> _favNames(List<FoodItem> favs) =>
      favs.map((f) => f.name.toLowerCase()).toSet();

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
        _hasSearched = false;
      });
      return;
    }
    setState(() => _isSearching = true);
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final recents = ref.read(recentsProvider).value ?? [];
      final favorites = ref.read(favoritesProvider).value ?? [];
      final customs = ref.read(customMealsProvider).value ?? [];
      final commonFoods = ref.read(commonFoodsProvider).value ?? [];

      final result = await FoodSearchService.logSheetSearch(
        query: query,
        favorites: favorites,
        recents: recents,
        customMeals: customs,
        commonFoods: commonFoods,
      );

      if (mounted) {
        setState(() {
          _searchResults = result.foods;
          _isSearching = false;
          _hasSearched = true;
        });
      }
    });
  }

  void _onFoodTapped(FoodItem food) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuantitySelectionScreen(baseFood: food),
      ),
    );
  }

  void _toggleFav(FoodItem food) {
    HapticFeedback.lightImpact();
    ref.read(foodActionsProvider).toggleFavorite(food);
  }

  Future<void> _openBarcodeScanner() async {
    HapticFeedback.lightImpact();
    final food = await BarcodeScannerScreen.scan(context);
    if (!mounted) return;
    if (food != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuantitySelectionScreen(baseFood: food),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final embedded = widget.embedded;
    final height = embedded ? null : MediaQuery.of(context).size.height * 0.92;
    final recentFoods = ref.watch(recentsProvider).value ?? [];
    final favs = ref.watch(favoritesProvider).value ?? [];
    final customFoods = ref.watch(customMealsProvider).value ?? [];
    final favNamesSet = _favNames(favs);
    final isSearchActive = _searchController.text.isNotEmpty;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: embedded
            ? null
            : const BorderRadius.vertical(top: Radius.circular(Radii.xxl)),
      ),
      child: Column(
        children: [
          if (!embedded) ...[
            const SizedBox(height: Space.s8),
            Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: AppTheme.textDisabled,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
            ),
          ],
          SizedBox(height: embedded ? Space.s8 : Space.s16),

          // ── Search bar ────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.page),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              autofocus: true,
              style: AppTheme.text.body,
              decoration: InputDecoration(
                hintText: 'Search food…',
                hintStyle: AppTheme.text.body.copyWith(color: AppTheme.textDisabled),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppTheme.textSecondary,
                ),
                // Loading shows once, in the results area.
                suffixIcon: IconButton(
                  icon: Icon(
                    Icons.qr_code_scanner_rounded,
                    color: _linkColor,
                  ),
                  onPressed: _openBarcodeScanner,
                  tooltip: 'Scan barcode',
                ),
                filled: true,
                fillColor: AppTheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.md),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.md),
                  borderSide: BorderSide(color: AppTheme.accent, width: 1.5),
                ),
              ),
            ),
          ),

          // ── Add food to database row ──────────────────────────────────────
          if (!isSearchActive) ...[
            const SizedBox(height: Space.s16),
            InsetGroup(
              children: [
                GroupRow(
                  leading: Icon(
                    Icons.add_circle_outline_rounded,
                    color: _linkColor,
                    size: 22,
                  ),
                  title: 'Add food to database',
                  chevron: true,
                  onTap: () => AddCommunityFoodScreen.push(context),
                ),
              ],
            ),
          ],

          // ── Tabs ─────────────────────────────────────────────────────────
          if (!isSearchActive)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                Space.s16,
                Space.page,
                0,
              ),
              child: RepaintBoundary(
                child: _TabSegmented(
                  controller: _tabController,
                  labels: const ['Recents', 'Customs', 'Favorites'],
                ),
              ),
            ),

          Expanded(
            child: isSearchActive
                ? RepaintBoundary(
                    child: _SearchResults(
                      results: _searchResults,
                      isLoading: _isSearching,
                      hasSearched: _hasSearched,
                      favNames: favNamesSet,
                      onTap: _onFoodTapped,
                      onFavToggle: _toggleFav,
                    ),
                  )
                : RepaintBoundary(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _RecentsTab(
                          foods: recentFoods,
                          favNames: favNamesSet,
                          onTap: _onFoodTapped,
                          onFavToggle: _toggleFav,
                          onCopyYesterday: () {
                            ref.read(foodActionsProvider).copyYesterdayMeals();
                            if (!embedded) Navigator.pop(context);
                          },
                        ),
                        _CustomsTab(
                          customFoods: customFoods,
                          favNames: favNamesSet,
                          onTap: _onFoodTapped,
                          onFavToggle: _toggleFav,
                        ),
                        _FavoritesTab(
                          favoriteFoods: favs,
                          favNames: favNamesSet,
                          onTap: _onFoodTapped,
                          onFavToggle: _toggleFav,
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

/// Orange text/icons that sit on a light surface use the darker accent.
Color get _linkColor => AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent;

/// "3g protein · 26g carbs · 2g fat"
String _macroLine(FoodItem f) =>
    '${f.protein}g protein · ${f.carbs}g carbs · ${f.fats}g fat';

const _listPadding = EdgeInsets.only(top: Space.s16, bottom: 88);

// ─────────────────────────────────────────────
// TAB SEGMENTED CONTROL (drives the TabController)
// ─────────────────────────────────────────────
class _TabSegmented extends StatelessWidget {
  final TabController controller;
  final List<String> labels;
  const _TabSegmented({required this.controller, required this.labels});

  @override
  Widget build(BuildContext context) {
    final thumb = AppTheme.isLight ? AppTheme.surface : AppTheme.surfaceElevated;
    return AnimatedBuilder(
      animation: controller.animation ?? controller,
      builder: (context, _) {
        final current = (controller.animation?.value ?? controller.index.toDouble())
            .round();
        return Container(
          padding: const EdgeInsets.all(Space.s2),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSecondary,
            borderRadius: BorderRadius.circular(Radii.sm + Space.s2),
          ),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => controller.animateTo(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(vertical: Space.s8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == current ? thumb : Colors.transparent,
                        borderRadius: BorderRadius.circular(Radii.sm),
                        boxShadow: i == current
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
                        labels[i],
                        style: AppTheme.text.label.copyWith(
                          color: i == current
                              ? AppTheme.textPrimary
                              : AppTheme.textSecondary,
                          fontWeight: i == current
                              ? FontWeights.semibold
                              : FontWeights.medium,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// EMPTY STATE
// ─────────────────────────────────────────────
class _EmptyText extends StatelessWidget {
  final String text;
  const _EmptyText(this.text);

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Space.s24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTheme.text.bodySecondary,
      ),
    ),
  );
}

// ─────────────────────────────────────────────
// SEARCH RESULTS
// ─────────────────────────────────────────────
class _SearchResults extends StatelessWidget {
  final List<FoodItem> results;
  final bool isLoading, hasSearched;
  final Set<String> favNames;
  final ValueChanged<FoodItem> onTap;
  final ValueChanged<FoodItem> onFavToggle;

  const _SearchResults({
    required this.results,
    required this.isLoading,
    required this.hasSearched,
    required this.favNames,
    required this.onTap,
    required this.onFavToggle,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(child: CircularProgressIndicator(color: AppTheme.textSecondary));
    }
    if (hasSearched && results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Nothing found.',
              style: AppTheme.text.body.copyWith(fontWeight: FontWeights.semibold),
            ),
            const SizedBox(height: Space.s4),
            Text(
              'Try Smart Logger for home-cooked meals.',
              style: AppTheme.text.bodySecondary,
            ),
          ],
        ),
      );
    }
    if (results.isEmpty) return const SizedBox.shrink();
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: Space.s16, bottom: Space.s24),
      children: [
        InsetGroup(
          children: [
            for (final f in results)
              _FoodResultTile(
                food: f,
                isFavorite: favNames.contains(f.name.toLowerCase()),
                onTap: () => onTap(f),
                onFavToggle: () => onFavToggle(f),
              ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// RECENTS TAB
// ─────────────────────────────────────────────
class _RecentsTab extends StatelessWidget {
  final List<FoodItem> foods;
  final Set<String> favNames;
  final ValueChanged<FoodItem> onTap;
  final ValueChanged<FoodItem> onFavToggle;
  final VoidCallback onCopyYesterday;

  const _RecentsTab({
    required this.foods,
    required this.favNames,
    required this.onTap,
    required this.onFavToggle,
    required this.onCopyYesterday,
  });

  @override
  Widget build(BuildContext context) {
    final nonFavFoods = foods
        .where((f) => !favNames.contains(f.name.toLowerCase()))
        .toList();

    return Stack(
      children: [
        nonFavFoods.isEmpty
            ? const _EmptyText('No recent foods yet.\nFoods you log show up here.')
            : ListView(
                physics: const BouncingScrollPhysics(),
                padding: _listPadding,
                children: [
                  InsetGroup(
                    children: [
                      for (final f in nonFavFoods)
                        _FoodResultTile(
                          food: f,
                          isFavorite: false,
                          onTap: () => onTap(f),
                          onFavToggle: () => onFavToggle(f),
                        ),
                    ],
                  ),
                ],
              ),
        Positioned(
          bottom: Space.s16,
          left: 0,
          right: 0,
          child: Center(
            child: TextButton.icon(
              onPressed: onCopyYesterday,
              icon: const Icon(Icons.copy_outlined, size: 16),
              label: const Text("Copy Yesterday's Meals"),
              style: TextButton.styleFrom(
                foregroundColor: _linkColor,
                backgroundColor: AppTheme.accent.withValues(alpha: 0.14),
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.s16,
                  vertical: Space.s8,
                ),
                textStyle: AppTheme.text.label.copyWith(
                  fontWeight: FontWeights.semibold,
                ),
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// CUSTOMS TAB
// ─────────────────────────────────────────────
class _CustomsTab extends StatelessWidget {
  final List<FoodItem> customFoods;
  final Set<String> favNames;
  final ValueChanged<FoodItem> onTap;
  final ValueChanged<FoodItem> onFavToggle;

  const _CustomsTab({
    required this.customFoods,
    required this.favNames,
    required this.onTap,
    required this.onFavToggle,
  });

  @override
  Widget build(BuildContext context) {
    final nonFavCustoms = customFoods
        .where((f) => !favNames.contains(f.name.toLowerCase()))
        .toList();

    return Stack(
      children: [
        nonFavCustoms.isEmpty
            ? const _EmptyText('No custom meals yet.\nTap + to create one.')
            : ListView(
                physics: const BouncingScrollPhysics(),
                padding: _listPadding,
                children: [
                  InsetGroup(
                    children: [
                      for (final f in nonFavCustoms)
                        _CustomMealTile(
                          food: f,
                          isFavorite: false,
                          onTap: () => onTap(f),
                          onFavToggle: () => onFavToggle(f),
                          onEdit: () =>
                              CustomMealFormScreen.push(context, existing: f),
                        ),
                    ],
                  ),
                ],
              ),
        Positioned(
          bottom: Space.s16,
          left: 0,
          right: 0,
          child: Center(
            child: FloatingActionButton.extended(
              onPressed: () => CustomMealFormScreen.push(context),
              backgroundColor: AppTheme.accent,
              foregroundColor: AppTheme.onAccent,
              elevation: 2,
              highlightElevation: 4,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                'New Meal',
                style: AppTheme.text.body.copyWith(
                  color: AppTheme.onAccent,
                  fontWeight: FontWeights.semibold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// FAVORITES TAB (Item 10)
// ─────────────────────────────────────────────
class _FavoritesTab extends StatelessWidget {
  final List<FoodItem> favoriteFoods;
  final Set<String> favNames;
  final ValueChanged<FoodItem> onTap;
  final ValueChanged<FoodItem> onFavToggle;

  const _FavoritesTab({
    required this.favoriteFoods,
    required this.favNames,
    required this.onTap,
    required this.onFavToggle,
  });

  @override
  Widget build(BuildContext context) {
    if (favoriteFoods.isEmpty) {
      return const _EmptyText(
        'No favourites yet.\nTap the heart on any food to save it here.',
      );
    }
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: _listPadding,
      children: [
        InsetGroup(
          children: [
            for (final f in favoriteFoods)
              _FoodResultTile(
                food: f,
                isFavorite: true,
                onTap: () => onTap(f),
                onFavToggle: () => onFavToggle(f),
              ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// TRAILING KCAL
// ─────────────────────────────────────────────
class _Kcal extends StatelessWidget {
  final int kcal;
  const _Kcal(this.kcal);

  @override
  Widget build(BuildContext context) => Text(
    '${formatCount(kcal)} kcal',
    // Same treatment as the Logged list on Home.
    style: AppTheme.text.body.copyWith(
      color: AppTheme.textSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

// ─────────────────────────────────────────────
// CUSTOM MEAL TILE
// ─────────────────────────────────────────────
class _CustomMealTile extends StatelessWidget {
  final FoodItem food;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavToggle;
  final VoidCallback onEdit;

  const _CustomMealTile({
    required this.food,
    required this.isFavorite,
    required this.onTap,
    required this.onFavToggle,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: GroupRow(
      title: displayName(food.name),
      subtitle: _macroLine(food),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Kcal(food.calories),
          const SizedBox(width: Space.s4),
          _HeartButton(isFavorite: isFavorite, onTap: onFavToggle),
          _IconAction(
            icon: Icons.edit_outlined,
            tooltip: 'Edit',
            onTap: onEdit,
          ),
        ],
      ),
      onTap: onTap,
    ),
  );
}

// ─────────────────────────────────────────────
// FOOD RESULT TILE
// ─────────────────────────────────────────────
class _FoodResultTile extends StatelessWidget {
  final FoodItem food;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavToggle;

  const _FoodResultTile({
    required this.food,
    required this.isFavorite,
    required this.onTap,
    required this.onFavToggle,
  });

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: GroupRow(
      title: displayName(food.name),
      subtitle: _macroLine(food),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Kcal(food.calories),
          const SizedBox(width: Space.s4),
          _HeartButton(isFavorite: isFavorite, onTap: onFavToggle),
        ],
      ),
      onTap: onTap,
    ),
  );
}

// ─────────────────────────────────────────────
// SMALL NEUTRAL ICON ACTION
// ─────────────────────────────────────────────
class _IconAction extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final String tooltip;
  final VoidCallback onTap;
  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(Space.s8),
        child: Icon(icon, size: 20, color: color ?? AppTheme.textSecondary),
      ),
    ),
  );
}

// ─────────────────────────────────────────────
// HEART BUTTON (reusable)
// ─────────────────────────────────────────────
class _HeartButton extends StatelessWidget {
  final bool isFavorite;
  final VoidCallback onTap;
  const _HeartButton({required this.isFavorite, required this.onTap});

  @override
  Widget build(BuildContext context) => _IconAction(
    icon: isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
    color: isFavorite ? AppTheme.error : AppTheme.textSecondary,
    tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
    onTap: onTap,
  );
}
