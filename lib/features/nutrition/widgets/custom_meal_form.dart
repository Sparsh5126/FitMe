import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/models/custom_meal_ingredient.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/nutrition/services/custom_meal_service.dart';
import 'package:fitme/features/nutrition/services/food_search_service.dart';
import 'package:fitme/features/nutrition/widgets/barcode_scanner_screen.dart';

class CustomMealFormScreen extends ConsumerStatefulWidget {
  final FoodItem? existing;
  final String? draftName;
  final List<CustomMealIngredient>? draftIngredients;

  const CustomMealFormScreen({
    super.key,
    this.existing,
    this.draftName,
    this.draftIngredients,
  });

  static Future<bool?> push(
    BuildContext context, {
    FoodItem? existing,
    String? draftName,
    List<CustomMealIngredient>? draftIngredients,
  }) => Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => CustomMealFormScreen(
        existing: existing,
        draftName: draftName,
        draftIngredients: draftIngredients,
      ),
      fullscreenDialog: true,
    ),
  );

  @override
  ConsumerState<CustomMealFormScreen> createState() =>
      _CustomMealFormScreenState();
}

class _CustomMealFormScreenState extends ConsumerState<CustomMealFormScreen> {
  final _nameCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _servingsCtrl = TextEditingController(text: '1');

  List<CustomMealIngredient> _ingredients = [];
  List<FoodItem> _searchResults = [];
  bool _isSearching = false;
  bool _searchActive = false;
  bool _saving = false;
  Timer? _debounce;

  bool get _isEdit => widget.existing != null;

  int get _totalCal => _ingredients.fold(0, (s, i) => s + i.calories);
  int get _totalPro => _ingredients.fold(0, (s, i) => s + i.protein);
  int get _totalCarb => _ingredients.fold(0, (s, i) => s + i.carbs);
  int get _totalFat => _ingredients.fold(0, (s, i) => s + i.fats);
  int get _servings => int.tryParse(_servingsCtrl.text) ?? 1;
  int get _calPerServing =>
      _servings > 0 ? (_totalCal / _servings).round() : _totalCal;
  int get _proPerServing =>
      _servings > 0 ? (_totalPro / _servings).round() : _totalPro;
  int get _carbPerServing =>
      _servings > 0 ? (_totalCarb / _servings).round() : _totalCarb;
  int get _fatPerServing =>
      _servings > 0 ? (_totalFat / _servings).round() : _totalFat;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _nameCtrl.text = widget.existing!.name;
      _loadIngredients();
    } else if (widget.draftName != null && widget.draftIngredients != null) {
      _nameCtrl.text = widget.draftName!;
      _ingredients = List.from(widget.draftIngredients!);
    }
    _servingsCtrl.addListener(() => setState(() {}));
  }

  Future<void> _loadIngredients() async {
    final items = await CustomMealService.fetchIngredients(widget.existing!.id);
    if (mounted) setState(() => _ingredients = items);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _searchCtrl.dispose();
    _notesCtrl.dispose();
    _servingsCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
        _searchActive = false;
      });
      return;
    }
    setState(() {
      _isSearching = true;
      _searchActive = true;
    });
    _debounce = Timer(const Duration(milliseconds: 400), () async {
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
        });
      }
    });
  }

  void _addFromSearch(FoodItem food) {
    _searchCtrl.clear();
    setState(() {
      _searchResults = [];
      _searchActive = false;
    });
    _showQuantityPicker(food);
  }

  Future<void> _openBarcodeScanner() async {
    HapticFeedback.lightImpact();
    final food = await BarcodeScannerScreen.scan(context);
    if (!mounted || food == null) return;
    _showQuantityPicker(food);
  }

  void _showQuantityPicker(FoodItem food, {int? editIndex}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QuantityPickerSheet(
        food: food,
        existing: editIndex != null ? _ingredients[editIndex] : null,
        onConfirm: (ingredient) {
          setState(() {
            if (editIndex != null) {
              _ingredients[editIndex] = ingredient;
            } else {
              _ingredients.add(ingredient);
            }
          });
        },
      ),
    );
  }

  Future<void> _save() async {
    String baseName = _nameCtrl.text.trim();
    if (baseName.isEmpty) {
      _snack('Please enter a meal name');
      return;
    }
    if (_ingredients.isEmpty) {
      _snack('Add at least one ingredient');
      return;
    }

    setState(() => _saving = true);

    final customs = ref.read(customMealsProvider).value ?? [];
    String finalName = baseName;

    if (!_isEdit ||
        widget.existing!.name.toLowerCase() != baseName.toLowerCase()) {
      int counter = 1;
      while (customs.any(
        (c) => c.name.toLowerCase() == finalName.toLowerCase(),
      )) {
        finalName = '$baseName ($counter)';
        counter++;
      }
    }

    final draft = CustomMealDraft(
      name: finalName,
      servings: _servings,
      ingredients: _ingredients,
      notes: _notesCtrl.text.trim(),
    );

    try {
      if (_isEdit) {
        await CustomMealService.update(widget.existing!.id, draft);
      } else {
        await CustomMealService.create(draft);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _saving = false);
      _snack('Error: $e', error: true);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('Delete meal?', style: AppTheme.text.subheading),
        content: Text(
          'Permanently delete "${_nameCtrl.text}"?',
          style: AppTheme.text.bodySecondary,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: AppTheme.text.body.copyWith(color: AppTheme.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Delete',
              style: AppTheme.text.body.copyWith(
                color: AppTheme.error,
                fontWeight: FontWeights.semibold,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await CustomMealService.delete(widget.existing!.id);
    if (mounted) Navigator.pop(context, true);
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppTheme.error : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Meal' : 'New Custom Meal'),
        actions: [
          if (_isEdit)
            IconButton(
              icon: Icon(
                Icons.delete_outline_rounded,
                color: AppTheme.error,
              ),
              tooltip: 'Delete',
              onPressed: _delete,
            ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.textSecondary,
                    ),
                  )
                : Text(
                    'Save',
                    style: AppTheme.text.body.copyWith(
                      color: _linkColor,
                      fontWeight: FontWeights.semibold,
                      fontSize: TypeScale.title,
                    ),
                  ),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.s40),
          children: [
            const _Label('Meal Name'),
            _textField(_nameCtrl, 'e.g. Mum\'s Dal Tadka'),

            if (_ingredients.isNotEmpty)
              _MacroCard(
                totalCal: _totalCal,
                calPerServing: _calPerServing,
                proPerServing: _proPerServing,
                carbPerServing: _carbPerServing,
                fatPerServing: _fatPerServing,
                servings: _servings,
              ),

            const _Label('Recipe makes (servings)'),
            Row(
              children: [
                SizedBox(
                  width: 80,
                  child: TextFormField(
                    controller: _servingsCtrl,
                    style: AppTheme.text.body.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _dec('1'),
                  ),
                ),
                const SizedBox(width: Space.s12),
                Text('serving(s)', style: AppTheme.text.bodySecondary),
              ],
            ),

            const _Label('Ingredients'),
            TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              style: AppTheme.text.body,
              decoration: _dec('Search to add ingredient…').copyWith(
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppTheme.textSecondary,
                ),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isSearching)
                      Padding(
                        padding: const EdgeInsets.all(Space.s12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    IconButton(
                      icon: Icon(
                        Icons.qr_code_scanner_rounded,
                        color: _linkColor,
                      ),
                      onPressed: _openBarcodeScanner,
                      tooltip: 'Scan barcode',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Space.s8),

            if (_searchActive && _searchResults.isNotEmpty)
              _SearchDropdown(results: _searchResults, onTap: _addFromSearch),

            if (_searchActive && !_isSearching && _searchResults.isEmpty)
              InsetGroup(
                inset: false,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(Space.s16),
                    child: Text(
                      'No results found',
                      style: AppTheme.text.bodySecondary,
                    ),
                  ),
                ],
              ),

            const SizedBox(height: Space.s12),

            if (_ingredients.isEmpty)
              InsetGroup(
                inset: false,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.s32),
                    child: Center(
                      child: Text(
                        'Search above to add ingredients',
                        style: AppTheme.text.bodySecondary,
                      ),
                    ),
                  ),
                ],
              )
            else
              InsetGroup(
                inset: false,
                children: [
                  for (final e in _ingredients.asMap().entries)
                    _IngredientTile(
                      ingredient: e.value,
                      onEdit: () {
                        final idx = e.key;
                        final ing = e.value;
                        final food = FoodItem(
                          id: ing.foodId,
                          name: ing.name,
                          calories: ing.baseCal,
                          protein: ing.basePro,
                          carbs: ing.baseCarb,
                          fats: ing.baseFat,
                          consumedAmount: ing.baseAmount,
                          consumedUnit: ing.unit,
                        );
                        _showQuantityPicker(food, editIndex: idx);
                      },
                      onRemove: () =>
                          setState(() => _ingredients.removeAt(e.key)),
                    ),
                ],
              ),

            const _Label('Notes (optional)'),
            _textField(_notesCtrl, 'Cooking tips, source, etc.', maxLines: 3),
          ],
        ),
      ),
    );
  }

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: AppTheme.text.body.copyWith(color: AppTheme.textDisabled),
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
    contentPadding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
  );

  Widget _textField(
    TextEditingController ctrl,
    String hint, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: ctrl,
      style: AppTheme.text.body,
      maxLines: maxLines,
      decoration: _dec(hint),
    );
  }
}

/// Orange text/icons on light surfaces use the darker accent.
Color get _linkColor => AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent;

const _tabular = [FontFeature.tabularFigures()];

/// One "label ··· value" row with an optional macro color dot.
class _ValueRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? dot;
  const _ValueRow(this.label, this.value, {this.dot});

  @override
  Widget build(BuildContext context) => GroupRow(
    leading: dot == null
        ? null
        : Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
    title: label,
    trailing: Text(
      value,
      style: AppTheme.text.body.copyWith(
        fontWeight: FontWeights.semibold,
        fontFeatures: _tabular,
      ),
    ),
  );
}

class _MacroCard extends StatelessWidget {
  final int totalCal,
      calPerServing,
      proPerServing,
      carbPerServing,
      fatPerServing,
      servings;
  const _MacroCard({
    required this.totalCal,
    required this.calPerServing,
    required this.proPerServing,
    required this.carbPerServing,
    required this.fatPerServing,
    required this.servings,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label(
          'Nutrition per serving',
          trailing: Text(
            'Total: ${formatCount(totalCal)} kcal',
            style: AppTheme.text.caption.copyWith(fontFeatures: _tabular),
          ),
        ),
        InsetGroup(
          inset: false,
          children: [
            _ValueRow('Calories', '${formatCount(calPerServing)} kcal'),
            _ValueRow('Protein', '${proPerServing}g', dot: AppTheme.proteinColor),
            _ValueRow('Carbs', '${carbPerServing}g', dot: AppTheme.carbsColor),
            _ValueRow('Fats', '${fatPerServing}g', dot: AppTheme.fatsColor),
          ],
        ),
      ],
    );
  }
}

class _SearchDropdown extends StatelessWidget {
  final List<FoodItem> results;
  final ValueChanged<FoodItem> onTap;
  const _SearchDropdown({required this.results, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InsetGroup(
      inset: false,
      children: [
        for (final food in results.take(6))
          GroupRow(
            title: displayName(food.name),
            subtitle:
                '${formatCount(food.calories)} kcal · '
                '${_QuantityPickerSheetState._fmt(food.consumedAmount)} ${food.consumedUnit}',
            trailing: Icon(
              Icons.add_circle_outline_rounded,
              color: _linkColor,
              size: 22,
            ),
            onTap: () => onTap(food),
          ),
      ],
    );
  }
}

class _IngredientTile extends StatelessWidget {
  final CustomMealIngredient ingredient;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  const _IngredientTile({
    required this.ingredient,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      title: displayName(ingredient.name),
      subtitle:
          '${_QuantityPickerSheetState._fmt(ingredient.amount)} '
          '${ingredient.unit} · ${formatCount(ingredient.calories)} kcal',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _IconAction(icon: Icons.edit_outlined, tooltip: 'Edit', onTap: onEdit),
          _IconAction(icon: Icons.close_rounded, tooltip: 'Remove', onTap: onRemove),
        ],
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _IconAction({
    required this.icon,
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
        child: Icon(icon, size: 20, color: AppTheme.textSecondary),
      ),
    ),
  );
}

class _QuantityPickerSheet extends StatefulWidget {
  final FoodItem food;
  final CustomMealIngredient? existing;
  final void Function(CustomMealIngredient) onConfirm;
  const _QuantityPickerSheet({
    required this.food,
    this.existing,
    required this.onConfirm,
  });

  @override
  State<_QuantityPickerSheet> createState() => _QuantityPickerSheetState();
}

class _QuantityPickerSheetState extends State<_QuantityPickerSheet> {
  late TextEditingController _amountCtrl;
  late double _amount;

  double get _base => widget.food.consumedAmount;
  String get _unit => widget.food.consumedUnit;

  int get _cal => (widget.food.calories * _amount / _base).round();
  int get _pro => (widget.food.protein * _amount / _base).round();
  int get _carb => (widget.food.carbs * _amount / _base).round();
  int get _fat => (widget.food.fats * _amount / _base).round();

  @override
  void initState() {
    super.initState();
    _amount = widget.existing?.amount ?? _base;
    _amountCtrl = TextEditingController(text: _fmt(_amount));
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  String _getServingInfo() {
    final food = widget.food;
    if (food.servingDescription != null &&
        food.servingDescription!.isNotEmpty) {
      return food.servingDescription!;
    }
    if (food.servingWeightGrams != null && food.servingWeightGrams! > 0) {
      final g = food.servingWeightGrams! % 1 == 0
          ? food.servingWeightGrams!.toInt().toString()
          : food.servingWeightGrams!.toStringAsFixed(0);
      return '1 serving = ${g}g';
    }

    final amt = food.consumedAmount % 1 == 0
        ? food.consumedAmount.toInt().toString()
        : food.consumedAmount.toString();

    if (food.consumedUnit != 'serving') {
      return '1 serving = $amt ${food.consumedUnit}';
    }
    return '1 serving';
  }

  void _adjust(double delta) {
    setState(() {
      _amount = (_amount + delta).clamp(_step, 9999).toDouble();
      _amountCtrl.text = _fmt(_amount);
    });
  }

  void _onTyped(String v) {
    final parsed = double.tryParse(v);
    if (parsed != null && parsed > 0) {
      setState(() => _amount = parsed);
    }
  }

  void _confirm() {
    final ing = CustomMealIngredient(
      foodId: widget.food.id,
      name: widget.food.name,
      amount: _amount,
      unit: _unit,
      calories: _cal,
      protein: _pro,
      carbs: _carb,
      fats: _fat,
      baseAmount: _base,
      baseCal: widget.food.calories,
      basePro: widget.food.protein,
      baseCarb: widget.food.carbs,
      baseFat: widget.food.fats,
    );
    widget.onConfirm(ing);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(
        Space.page,
        Space.s8,
        Space.page,
        Space.s16 + bottomPad,
      ),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xxl)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: AppTheme.textDisabled,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
              ),
            ),
            const SizedBox(height: Space.s16),
            Text(
              displayName(widget.food.name),
              style: AppTheme.text.heading,
            ),
            const SizedBox(height: Space.s4),
            Text(_getServingInfo(), style: AppTheme.text.bodySecondary),
            const SizedBox(height: Space.s2),
            Text(
              'Base: ${_fmt(_base)} $_unit = '
              '${formatCount(widget.food.calories)} kcal',
              style: AppTheme.text.label,
            ),
            const SizedBox(height: Space.s24),

            Row(
              children: [
                _CircleBtn(Icons.remove_rounded, () => _adjust(-_step), 'Decrease'),
                const SizedBox(width: Space.s12),
                Expanded(
                  child: TextField(
                    controller: _amountCtrl,
                    onChanged: _onTyped,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: AppTheme.text.statMedium.copyWith(fontFeatures: _tabular),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(Radii.md),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(Radii.md),
                        borderSide: BorderSide(
                          color: AppTheme.accent,
                          width: 1.5,
                        ),
                      ),
                      suffixText: _unit,
                      suffixStyle: AppTheme.text.bodySecondary,
                    ),
                  ),
                ),
                const SizedBox(width: Space.s12),
                _CircleBtn(Icons.add_rounded, () => _adjust(_step), 'Increase'),
              ],
            ),

            const SizedBox(height: Space.s24),

            InsetGroup(
              inset: false,
              children: [
                _ValueRow('Calories', '${formatCount(_cal)} kcal'),
                _ValueRow('Protein', '${_pro}g', dot: AppTheme.proteinColor),
                _ValueRow('Carbs', '${_carb}g', dot: AppTheme.carbsColor),
                _ValueRow('Fats', '${_fat}g', dot: AppTheme.fatsColor),
              ],
            ),

            const SizedBox(height: Space.s24),

            PrimaryButton(label: 'Add Ingredient', onPressed: _confirm),
          ],
        ),
      ),
    );
  }

  // Grams/ml step in 25s or 5s; countable units (piece, katori) in halves.
  double get _step => _base >= 100 ? 25 : (_base >= 10 ? 5 : 0.5);

  /// 1 → "1", 1.5 → "1.5", 0.25 → "0.25": never rounds a real amount away.
  static String _fmt(double v) => v % 1 == 0
      ? v.toInt().toString()
      : v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  const _CircleBtn(this.icon, this.onTap, this.tooltip);
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(Radii.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: AppTheme.textPrimary, size: 24),
        ),
      ),
    ),
  );
}

/// Small uppercase label above a group of fields.
class _Label extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const _Label(this.text, {this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.s16, Space.s24, Space.s16, Space.s8),
    child: Row(
      children: [
        Expanded(child: Text(text.toUpperCase(), style: AppTheme.text.overline)),
        ?trailing,
      ],
    ),
  );
}
