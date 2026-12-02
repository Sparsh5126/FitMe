import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

/// Screen for manually entering a food that isn't in the database.
/// The food is saved on-device to the Customs tab for immediate use.
class AddCommunityFoodScreen extends ConsumerStatefulWidget {
  const AddCommunityFoodScreen({super.key});

  static Future<void> push(BuildContext context) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddCommunityFoodScreen()),
    );
  }

  @override
  ConsumerState<AddCommunityFoodScreen> createState() =>
      _AddCommunityFoodScreenState();
}

class _AddCommunityFoodScreenState
    extends ConsumerState<AddCommunityFoodScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _servingSizeCtrl = TextEditingController(text: '100');
  final _servingUnitCtrl = TextEditingController(text: 'g');
  final _calCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _servingSizeCtrl.dispose();
    _servingUnitCtrl.dispose();
    _calCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    HapticFeedback.mediumImpact();

    try {
      final name = _nameCtrl.text.trim();
      final brand = _brandCtrl.text.trim().isEmpty ? null : _brandCtrl.text.trim();
      final servingSize = double.tryParse(_servingSizeCtrl.text) ?? 100;
      final servingUnit = _servingUnitCtrl.text.trim().isEmpty
          ? 'g'
          : _servingUnitCtrl.text.trim();
      final calories = int.tryParse(_calCtrl.text) ?? 0;
      final protein = int.tryParse(_proteinCtrl.text) ?? 0;
      final carbs = int.tryParse(_carbsCtrl.text) ?? 0;
      final fat = int.tryParse(_fatCtrl.text) ?? 0;

      final displayName = brand == null ? name : '$name ($brand)';
      final id = 'userfood_${DateTime.now().millisecondsSinceEpoch}';

      // Save to Custom Meals so the user can find it immediately.
      final customFood = FoodItem(
        id: id,
        name: displayName,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fats: fat,
        consumedAmount: servingSize,
        consumedUnit: servingUnit,
      );
      await ref.read(foodActionsProvider).saveCustomMeal(customFood);
      ref.invalidate(customMealsProvider);

      if (!mounted) return;

      _showSuccessToast();
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSuccessToast() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Saved to your Customs tab.',
          maxLines: 3,
        ),
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Add Food to Database')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.s40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionLabel('Food Info'),
              _Field(
                controller: _nameCtrl,
                label: 'Food Name *',
                hint: 'e.g. Moong Dal Khichdi',
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Name is required' : null,
              ),
              const SizedBox(height: Space.s12),
              _Field(
                controller: _brandCtrl,
                label: 'Brand (optional)',
                hint: 'e.g. Haldiram\'s — leave blank for Generic',
              ),

              const _SectionLabel('Serving'),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: _Field(
                      controller: _servingSizeCtrl,
                      label: 'Serving Size *',
                      hint: '100',
                      keyboardType: TextInputType.number,
                            validator: (v) =>
                          (v == null || double.tryParse(v) == null)
                              ? 'Enter a number'
                              : null,
                    ),
                  ),
                  const SizedBox(width: Space.s12),
                  Expanded(
                    flex: 1,
                    child: _Field(
                      controller: _servingUnitCtrl,
                      label: 'Unit *',
                      hint: 'g / ml / piece',
                            validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                  ),
                ],
              ),

              const _SectionLabel('Nutrition (per serving above)'),
              Row(
                children: [
                  Expanded(
                    child: _Field(
                      controller: _calCtrl,
                      label: 'Calories *',
                      hint: 'kcal',
                      keyboardType: TextInputType.number,
                            validator: (v) =>
                          (v == null || int.tryParse(v) == null)
                              ? 'Required'
                              : null,
                    ),
                  ),
                  const SizedBox(width: Space.s12),
                  Expanded(
                    child: _Field(
                      controller: _proteinCtrl,
                      label: 'Protein *',
                      hint: 'g',
                      keyboardType: TextInputType.number,
                            validator: (v) =>
                          (v == null || int.tryParse(v) == null)
                              ? 'Required'
                              : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.s12),
              Row(
                children: [
                  Expanded(
                    child: _Field(
                      controller: _carbsCtrl,
                      label: 'Carbs *',
                      hint: 'g',
                      keyboardType: TextInputType.number,
                            validator: (v) =>
                          (v == null || int.tryParse(v) == null)
                              ? 'Required'
                              : null,
                    ),
                  ),
                  const SizedBox(width: Space.s12),
                  Expanded(
                    child: _Field(
                      controller: _fatCtrl,
                      label: 'Fat *',
                      hint: 'g',
                      keyboardType: TextInputType.number,
                            validator: (v) =>
                          (v == null || int.tryParse(v) == null)
                              ? 'Required'
                              : null,
                    ),
                  ),
                ],
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(Space.s16, Space.s12, Space.s16, 0),
                child: Text(
                  'Your entry is saved on this phone and appears in your Customs tab right away.',
                  style: AppTheme.text.label.copyWith(height: 1.4),
                ),
              ),
              const SizedBox(height: Space.s32),
              PrimaryButton(
                label: 'Submit Food',
                loading: _isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Helper widgets ────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.s16, Space.s24, Space.s16, Space.s8),
        child: Text(text.toUpperCase(), style: AppTheme.text.overline),
      );
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;

  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType = TextInputType.text,
    this.validator,
  });

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        style: AppTheme.text.body,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: AppTheme.text.bodySecondary,
          hintStyle: AppTheme.text.label.copyWith(color: AppTheme.textDisabled),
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
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.md),
            borderSide: BorderSide(color: AppTheme.error, width: 1),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.md),
            borderSide: BorderSide(color: AppTheme.error, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
        ),
      );
}
