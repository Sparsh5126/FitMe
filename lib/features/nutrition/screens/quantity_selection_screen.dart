import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/oil_level_selector.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/nutrition/providers/oil_level_provider.dart';
import 'package:fitme/core/widgets/grouped.dart';

class QuantitySelectionScreen extends ConsumerStatefulWidget {
  final FoodItem baseFood;
  final String? editItemId;
  final bool popToHome;

  const QuantitySelectionScreen({
    super.key,
    required this.baseFood,
    this.editItemId,
    this.popToHome = true,
  });

  @override
  ConsumerState<QuantitySelectionScreen> createState() =>
      _QuantitySelectionScreenState();
}

class _QuantitySelectionScreenState
    extends ConsumerState<QuantitySelectionScreen> {
  late TextEditingController _amountController;
  late String _selectedUnit;
  late FoodItem _scaled;
  late List<String> _validUnits;
  bool _logging = false;
  OilLevel _oilLevel = OilLevel.normal;
  bool _isOily = false;

  List<String> _getValidUnits(FoodItem food) {
    final u = food.consumedUnit.toLowerCase();
    final isVolume = ['ml', 'l', 'cup', 'tbsp', 'tsp'].contains(u);
    if (isVolume) {
      final list = ['ml', 'l', 'cup', 'tbsp', 'tsp', 'serving'];
      if (!list.contains(u)) list.insert(0, u);
      return list;
    }
    final isCount = [
      'piece',
      'slice',
      'katori',
      'plate',
      'scoop',
      'bar',
    ].contains(u);
    if (isCount) {
      final list = [
        'g',
        'kg',
        u,
        'piece',
        'serving',
        'plate',
        'katori',
        'slice',
        'scoop',
        'bar',
      ];
      return list.toSet().toList();
    }
    final list = [
      'g',
      'kg',
      'piece',
      'serving',
      'katori',
      'plate',
      'slice',
      'scoop',
      'bar',
    ];
    if (!list.contains(u)) list.insert(0, u);
    return list;
  }

  @override
  void initState() {
    super.initState();
    _validUnits = _getValidUnits(widget.baseFood);
    _selectedUnit = widget.baseFood.consumedUnit;
    _amountController = TextEditingController(
      text: widget.baseFood.consumedAmount % 1 == 0
          ? widget.baseFood.consumedAmount.toInt().toString()
          : widget.baseFood.consumedAmount.toString(),
    );
    _scaled = widget.baseFood;
    _amountController.addListener(_onAmountChanged);
    _loadLastUsed();
    // An item being edited already carries its oil adjustment in its macros;
    // applying a level again would stack it on every edit.
    _isOily = widget.editItemId == null &&
        isOilyIndianFood(widget.baseFood.name);
    if (_isOily) {
      // Load persisted preference after first frame so ref is ready
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final saved = ref.read(oilPreferenceProvider);
        final level =
            saved[widget.baseFood.name.toLowerCase()] ?? OilLevel.normal;
        if (level != _oilLevel) {
          setState(() {
            _oilLevel = level;
            _scaled = applyOilLevel(widget.baseFood, _oilLevel);
          });
        }
      });
    }
  }

  Future<void> _loadLastUsed() async {
    final prefs = await SharedPreferences.getInstance();
    final lastUnit = prefs.getString('last_unit_${widget.baseFood.id}');
    final lastQty = prefs.getDouble('last_qty_${widget.baseFood.id}');
    if (!mounted) return;
    if (lastUnit != null && _validUnits.contains(lastUnit)) {
      setState(() {
        _selectedUnit = lastUnit;
        if (lastQty != null && lastQty > 0) {
          _amountController.text = lastQty % 1 == 0
              ? lastQty.toInt().toString()
              : lastQty.toString();
        }
      });
      _onAmountChanged();
    }
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    super.dispose();
  }

  void _onAmountChanged() {
    final val = double.tryParse(_amountController.text);
    if (val != null && val > 0) {
      final equivalent = _getEquivalentBaseAmount(val, _selectedUnit);
      final base = widget.baseFood.scaleToAmount(equivalent);
      setState(() => _scaled = applyOilLevel(base, _oilLevel));
    }
  }

  void _onOilLevelChanged(OilLevel level) {
    setState(() {
      _oilLevel = level;
      final val =
          double.tryParse(_amountController.text) ??
          widget.baseFood.consumedAmount;
      final equivalent = _getEquivalentBaseAmount(val, _selectedUnit);
      final base = widget.baseFood.scaleToAmount(equivalent);
      _scaled = applyOilLevel(base, level);
    });
    ref.read(oilPreferenceProvider.notifier).set(widget.baseFood.name, level);
  }

  /// Grams in one base unit (one katori, piece…). Uses the food's real
  /// serving weight when known; 100 g is only a last resort.
  double get _gramsPerBaseUnit {
    final w = widget.baseFood.servingWeightGrams;
    final amount = widget.baseFood.consumedAmount;
    if (w != null && w > 0) return w / (amount > 0 ? amount : 1);
    return 100.0;
  }

  double _getEquivalentBaseAmount(double inputAmount, String inputUnit) {
    if (inputUnit == widget.baseFood.consumedUnit) return inputAmount;
    final baseUnit = widget.baseFood.consumedUnit;
    bool isW(String u) => ['g', 'kg', 'ml', 'l'].contains(u);
    if (isW(baseUnit) && isW(inputUnit)) {
      if ((inputUnit == 'kg' || inputUnit == 'l') &&
          (baseUnit == 'g' || baseUnit == 'ml')) {
        return inputAmount * 1000;
      }
      if ((inputUnit == 'g' || inputUnit == 'ml') &&
          (baseUnit == 'kg' || baseUnit == 'l')) {
        return inputAmount / 1000;
      }
      return inputAmount;
    }
    if (isW(baseUnit) && !isW(inputUnit)) {
      return inputAmount * widget.baseFood.consumedAmount;
    }
    if (!isW(baseUnit) && isW(inputUnit)) {
      double grams = inputAmount;
      if (inputUnit == 'kg' || inputUnit == 'l') grams *= 1000;
      return grams / _gramsPerBaseUnit;
    }
    return inputAmount;
  }

  void _changeUnit(String newUnit) {
    if (newUnit == _selectedUnit) return;
    final oldUnit = _selectedUnit;
    final currentVal =
        double.tryParse(_amountController.text) ??
        widget.baseFood.consumedAmount;
    double newVal = currentVal;
    bool isW(String u) => ['g', 'kg', 'ml', 'l'].contains(u);
    if (isW(oldUnit) && isW(newUnit)) {
      if ((oldUnit == 'g' || oldUnit == 'ml') &&
          (newUnit == 'kg' || newUnit == 'l')) {
        newVal = currentVal / 1000;
      }
      if ((oldUnit == 'kg' || oldUnit == 'l') &&
          (newUnit == 'g' || newUnit == 'ml')) {
        newVal = currentVal * 1000;
      }
    } else if (isW(oldUnit) && !isW(newUnit)) {
      final weightPerServing = isW(widget.baseFood.consumedUnit)
          ? widget.baseFood.consumedAmount
          : _gramsPerBaseUnit;
      double grams = currentVal;
      if (oldUnit == 'kg' || oldUnit == 'l') grams *= 1000;
      newVal = grams / weightPerServing;
    } else if (!isW(oldUnit) && isW(newUnit)) {
      final weightPerServing = isW(widget.baseFood.consumedUnit)
          ? widget.baseFood.consumedAmount
          : _gramsPerBaseUnit;
      newVal = currentVal * weightPerServing;
      if (newUnit == 'kg' || newUnit == 'l') newVal /= 1000;
    }
    setState(() => _selectedUnit = newUnit);
    final display = newVal % 1 == 0
        ? newVal.toInt().toString()
        : newVal.toStringAsFixed(1);
    _amountController.removeListener(_onAmountChanged);
    _amountController.text = display;
    _amountController.selection = TextSelection.fromPosition(
      TextPosition(offset: display.length),
    );
    _amountController.addListener(_onAmountChanged);
    _onAmountChanged();
  }

  void _adjustAmount(double delta) {
    final current =
        double.tryParse(_amountController.text) ??
        widget.baseFood.consumedAmount;
    final newVal = (current + delta).clamp(0.1, 9999.0);
    final display = newVal % 1 == 0
        ? newVal.toInt().toString()
        : newVal.toStringAsFixed(1);
    _amountController.text = display;
    _amountController.selection = TextSelection.fromPosition(
      TextPosition(offset: display.length),
    );
  }

  Future<void> _logFood() async {
    setState(() => _logging = true);
    HapticFeedback.mediumImpact();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_unit_${widget.baseFood.id}', _selectedUnit);
    final parsedQty = double.tryParse(_amountController.text);
    if (parsedQty != null) {
      await prefs.setDouble('last_qty_${widget.baseFood.id}', parsedQty);
    }
    final isEdit = widget.editItemId != null;
    final food = _scaled.copyWith(
      id: isEdit
          ? widget.editItemId
          : '${widget.baseFood.id}_${DateTime.now().millisecondsSinceEpoch}',
      consumedUnit: _selectedUnit,
      dateString: FoodItem.dateFor(ref.read(selectedDateProvider)),
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    if (isEdit) {
      await ref.read(foodActionsProvider).updateFood(food);
    } else {
      await ref.read(foodActionsProvider).logFood(food);
    }
    if (mounted) {
      // Grab the messenger before popping: this screen's context is gone after.
      final messenger = ScaffoldMessenger.of(context);
      final actions = ref.read(foodActionsProvider);
      if (widget.popToHome) {
        Navigator.of(
          context,
        ).popUntil((route) => route.isFirst || route.settings.name == '/home');
      } else {
        Navigator.pop(context, true);
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${displayName(food.name)} ${isEdit ? 'updated' : 'logged'} · ${food.calories} kcal',
            ),
            duration: const Duration(seconds: 5),
            // A snackbar with an action stays up by default; let it close.
            persist: false,
            action: isEdit
                ? null
                : SnackBarAction(
                    label: 'Undo',
                    onPressed: () => actions.deleteFood(food.id),
                  ),
          ),
        );
    }
  }

  // ── Issue 3: build serving-size hint string ──────────────────────────
  String? _servingHint() {
    final food = widget.baseFood;
    // Only show for non-weight base units (i.e. custom / recipe-style meals)
    final bool isWeightBased = [
      'g',
      'kg',
      'ml',
      'l',
    ].contains(food.consumedUnit);
    if (isWeightBased) return null;

    final parts = <String>[];

    // Per-serving weight if the food carries it (custom meals often do via
    // servingWeightGrams field; fall back gracefully)
    final double? servingGrams = food.servingWeightGrams;
    if (servingGrams != null && servingGrams > 0) {
      final g = servingGrams % 1 == 0
          ? servingGrams.toInt().toString()
          : servingGrams.toStringAsFixed(0);
      parts.add('1 ${food.consumedUnit} = ${g}g');
    }

    // Recipe metadata: total servings
    final int? totalServings = food.totalServings;
    if (totalServings != null && totalServings > 1) {
      parts.add('Recipe makes $totalServings servings');
    }

    // Serving description (e.g. "1 bowl", "2 rotis", "full recipe")
    final String? desc = food.servingDescription;
    if (desc != null && desc.isNotEmpty) {
      parts.add(desc);
    }

    if (parts.isEmpty) return null;
    return parts.join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    final hint = _servingHint();
    final food = widget.baseFood;
    final hasIngredientItems =
        food.ingredientItems != null && food.ingredientItems!.isNotEmpty;
    final hasIngredients =
        hasIngredientItems ||
        (food.ingredients != null && food.ingredients!.isNotEmpty);
    const tabular = [FontFeature.tabularFigures()];

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(
          displayName(food.name),
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: Space.s24),
                children: [
                  // ── Quantity input ───────────────────────────────
                  const GroupHeader('Quantity'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.page),
                    child: Row(
                      children: [
                        _AdjustBtn(
                          icon: Icons.remove_rounded,
                          tooltip: 'Decrease',
                          onTap: () => _adjustAmount(-1),
                        ),
                        const SizedBox(width: Space.s12),
                        Expanded(
                          child: TextField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            textAlign: TextAlign.center,
                            style: AppTheme.text.stat.copyWith(
                              fontWeight: FontWeights.bold,
                              fontFeatures: tabular,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'),
                              ),
                            ],
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppTheme.surface,
                              suffixText: _selectedUnit,
                              suffixStyle: AppTheme.text.bodySecondary,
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
                            ),
                          ),
                        ),
                        const SizedBox(width: Space.s12),
                        _AdjustBtn(
                          icon: Icons.add_rounded,
                          tooltip: 'Increase',
                          onTap: () => _adjustAmount(1),
                        ),
                      ],
                    ),
                  ),

                  // ── Issue 3: Serving size hint ───────────────────
                  if (hint != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.page + Space.s16,
                        Space.s8,
                        Space.page + Space.s16,
                        0,
                      ),
                      child: Text(
                        hint,
                        style: AppTheme.text.label.copyWith(height: 1.4),
                      ),
                    ),

                  // ── Unit selector ────────────────────────────────
                  const GroupHeader('Unit'),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: Space.page),
                      itemCount: _validUnits.length,
                      separatorBuilder: (_, _) => const SizedBox(width: Space.s8),
                      itemBuilder: (_, i) {
                        final unit = _validUnits[i];
                        final isSelected = unit == _selectedUnit;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _changeUnit(unit);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: Space.s16,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.textPrimary
                                  : AppTheme.surface,
                              borderRadius: BorderRadius.circular(Radii.pill),
                            ),
                            child: Text(
                              unit,
                              style: AppTheme.text.label.copyWith(
                                color: isSelected
                                    ? AppTheme.background
                                    : AppTheme.textPrimary,
                                fontWeight: isSelected
                                    ? FontWeights.semibold
                                    : FontWeights.medium,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // ── Oil/Richness Slider (oily Indian foods only) ─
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

                  // ── Live macro preview ───────────────────────────
                  const GroupHeader('Nutrition'),
                  InsetGroup(
                    children: [
                      GroupRow(
                        title: 'Calories',
                        trailing: Text(
                          '${formatCount(_scaled.calories)} kcal',
                          style: AppTheme.text.body.copyWith(
                            fontWeight: FontWeights.semibold,
                            fontFeatures: tabular,
                          ),
                        ),
                      ),
                      _MacroRow(
                        label: 'Protein',
                        grams: _scaled.protein,
                        color: AppTheme.proteinColor,
                      ),
                      _MacroRow(
                        label: 'Carbs',
                        grams: _scaled.carbs,
                        color: AppTheme.carbsColor,
                      ),
                      _MacroRow(
                        label: 'Fats',
                        grams: _scaled.fats,
                        color: AppTheme.fatsColor,
                      ),
                    ],
                  ),

                  // ── Ingredients display (Item 9) ────────────────────────
                  if (hasIngredients) ...[
                    const GroupHeader('Ingredients'),
                    InsetGroup(
                      children: [
                        if (hasIngredientItems)
                          for (final item in food.ingredientItems!)
                            GroupRow(
                              title: item.name,
                              trailing: Text(
                                '${item.quantity} ${item.unit}',
                                style: AppTheme.text.bodySecondary.copyWith(
                                  fontFeatures: tabular,
                                ),
                              ),
                            )
                        else
                          for (final ing in food.ingredients!) GroupRow(title: ing),
                      ],
                    ),
                  ],

                  if (food.isAiLogged)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.page + Space.s16,
                        Space.s16,
                        Space.page + Space.s16,
                        0,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_outlined,
                            size: 16,
                            color: AppTheme.info,
                          ),
                          const SizedBox(width: Space.s8),
                          Expanded(
                            child: Text(
                              'AI-estimated values. Macros may vary.',
                              style: AppTheme.text.label,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // ── Log button ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                Space.s8,
                Space.page,
                Space.s16,
              ),
              child: PrimaryButton(
                label: widget.editItemId != null ? 'Save' : 'Log Food',
                loading: _logging,
                onPressed: _logFood,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdjustBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _AdjustBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(Radii.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: AppTheme.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _MacroRow extends StatelessWidget {
  final String label;
  final int grams;
  final Color color;
  const _MacroRow({
    required this.label,
    required this.grams,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      leading: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      title: label,
      trailing: Text(
        '${grams}g',
        style: AppTheme.text.body.copyWith(
          fontWeight: FontWeights.semibold,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
