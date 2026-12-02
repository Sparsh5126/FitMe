import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/core/widgets/goal_pace_slider.dart';
import 'package:fitme/features/app_shell.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isSaving = false;

  // Step 1 - Basics
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  String _gender = 'male';

  // Step 2 - Goal
  final _goalWeightController = TextEditingController();
  String _goalPace = 'moderate';

  // Step 3 - Activity
  String _activityLevel = 'moderate';

  // Step 4 - Diet & Use
  String _dietType = 'nonveg';
  String _appUse = 'both';

  // Step 5 - Mantra
  final _mantraController = TextEditingController();

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _goalWeightController.dispose();
    _mantraController.dispose();
    super.dispose();
  }

  double get _weight => double.tryParse(_weightController.text) ?? 0;
  double get _height => double.tryParse(_heightController.text) ?? 0;
  double get _bmi =>
      (_height > 0) ? _weight / ((_height / 100) * (_height / 100)) : 0;

  String get _bmiCategory {
    if (_bmi <= 0) return '';
    if (_bmi < 18.5) return 'Underweight';
    if (_bmi < 25.0) return 'Normal';
    if (_bmi < 30.0) return 'Overweight';
    return 'Obese';
  }

  bool _canProceed() {
    switch (_currentPage) {
      case 0:
        return _nameController.text.trim().isNotEmpty &&
            (_ageController.text.isNotEmpty &&
                int.tryParse(_ageController.text) != null) &&
            _weight > 0 &&
            _height > 0;
      case 1:
        return _goalWeightController.text.isNotEmpty &&
            double.tryParse(_goalWeightController.text) != null;
      case 2:
        return true;
      case 3:
        return true;
      case 4:
        return true;
      default:
        return false;
    }
  }

  void _next() {
    if (!_canProceed()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please fill in all fields'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }
    if (_currentPage < 4) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      setState(() => _currentPage++);
    } else {
      _finish();
    }
  }

  void _back() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      setState(() => _currentPage--);
    }
  }

  Future<void> _finish() async {
    setState(() => _isSaving = true);
    try {
      final profile = UserProfile.fromOnboarding(
        uid: 'local',
        name: _nameController.text.trim(),
        age: int.parse(_ageController.text),
        weight: _weight,
        height: _height,
        gender: _gender,
        goalWeight: double.parse(_goalWeightController.text),
        activityLevel: _activityLevel,
        dietType: _dietType,
        appUse: _appUse,
        mantra: _mantraController.text.trim(),
        goalPace: _goalPace,
      );

      await ProfileRepository.save(profile);

      if (mounted) {
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Progress bar: neutral track, accent fill.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.s24,
                Space.s20,
                Space.s24,
                0,
              ),
              child: Row(
                children: List.generate(5, (i) {
                  return Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 4,
                      margin: const EdgeInsets.symmetric(
                        horizontal: Space.s4,
                      ),
                      decoration: BoxDecoration(
                        color: i <= _currentPage
                            ? AppTheme.accent
                            : AppTheme.surfaceSecondary,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: Space.s8),

            // Back button
            Align(
              alignment: Alignment.centerLeft,
              child: _currentPage > 0
                  ? IconButton(
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        color: AppTheme.textPrimary,
                        size: 28,
                      ),
                      onPressed: _back,
                    )
                  : const SizedBox(height: Space.s48),
            ),

            // Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _Step1Basics(
                    nameController: _nameController,
                    ageController: _ageController,
                    heightController: _heightController,
                    weightController: _weightController,
                    gender: _gender,
                    bmi: _bmi,
                    bmiCategory: _bmiCategory,
                    onGenderChanged: (v) => setState(() => _gender = v),
                    onFieldChanged: () => setState(() {}),
                  ),
                  _Step2Goal(
                    currentWeight: _weight,
                    goalWeightController: _goalWeightController,
                    height: _height,
                    age: int.tryParse(_ageController.text) ?? 25,
                    gender: _gender,
                    goalPace: _goalPace,
                    onPaceChanged: (p) => setState(() => _goalPace = p),
                    onFieldChanged: () => setState(() {}),
                  ),
                  _Step3Activity(
                    selected: _activityLevel,
                    onChanged: (v) => setState(() => _activityLevel = v),
                  ),
                  _Step4DietUse(
                    dietType: _dietType,
                    appUse: _appUse,
                    onDietChanged: (v) => setState(() => _dietType = v),
                    onUseChanged: (v) => setState(() => _appUse = v),
                  ),
                  _Step5Mantra(mantraController: _mantraController),
                ],
              ),
            ),

            // Next / Finish button
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.s24,
                Space.s8,
                Space.s24,
                Space.s32,
              ),
              child: PrimaryButton(
                label: _currentPage == 4 ? "Let's Go" : 'Continue',
                loading: _isSaving,
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// STEP 1: Basics
// ─────────────────────────────────────────────
class _Step1Basics extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController ageController;
  final TextEditingController heightController;
  final TextEditingController weightController;
  final String gender;
  final double bmi;
  final String bmiCategory;
  final ValueChanged<String> onGenderChanged;
  final VoidCallback onFieldChanged;

  const _Step1Basics({
    required this.nameController,
    required this.ageController,
    required this.heightController,
    required this.weightController,
    required this.gender,
    required this.bmi,
    required this.bmiCategory,
    required this.onGenderChanged,
    required this.onFieldChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: Space.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepHeading(
            title: 'The Basics',
            subtitle: "Let's start with who you are.",
          ),

          _OField(
            label: 'Your name',
            controller: nameController,
            onChanged: (_) => onFieldChanged(),
          ),
          const SizedBox(height: Space.s12),
          _OField(
            label: 'Age',
            controller: ageController,
            keyboardType: TextInputType.number,
            onChanged: (_) => onFieldChanged(),
          ),

          // Gender: neutral segmented control
          const _SectionLabel('Gender'),
          _Segmented(
            options: const [('male', 'Male'), ('female', 'Female')],
            selected: gender,
            onChanged: onGenderChanged,
          ),
          const SizedBox(height: Space.s16),

          Row(
            children: [
              Expanded(
                child: _OField(
                  label: 'Height (cm)',
                  controller: heightController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => onFieldChanged(),
                ),
              ),
              const SizedBox(width: Space.s12),
              Expanded(
                child: _OField(
                  label: 'Weight (kg)',
                  controller: weightController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => onFieldChanged(),
                ),
              ),
            ],
          ),

          // Live BMI
          if (bmi > 0) ...[
            const SizedBox(height: Space.s20),
            InsetGroup(
              inset: false,
              children: [
                GroupRow(
                  title: 'Your BMI',
                  trailing: _ValueText(
                    '${bmi.toStringAsFixed(1)} · $bmiCategory',
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: Space.s16),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// STEP 2: Goal Weight
// ─────────────────────────────────────────────
class _Step2Goal extends StatefulWidget {
  final double currentWeight;
  final TextEditingController goalWeightController;
  final double height;
  final int age;
  final String gender;
  final String goalPace;
  final ValueChanged<String> onPaceChanged;
  final VoidCallback onFieldChanged;

  const _Step2Goal({
    required this.currentWeight,
    required this.goalWeightController,
    required this.height,
    required this.age,
    required this.gender,
    required this.goalPace,
    required this.onPaceChanged,
    required this.onFieldChanged,
  });

  @override
  State<_Step2Goal> createState() => _Step2GoalState();
}

class _Step2GoalState extends State<_Step2Goal> {
  double get _goalWeight =>
      double.tryParse(widget.goalWeightController.text) ?? 0;

  String get _goalLabel {
    final goal = _goalWeight;
    if (goal <= 0 || widget.currentWeight <= 0) return '';
    final diff = (goal - widget.currentWeight).abs();
    if (goal < widget.currentWeight) {
      return 'Lose ${diff.toStringAsFixed(1)} kg';
    }
    if (goal > widget.currentWeight) {
      return 'Gain ${diff.toStringAsFixed(1)} kg';
    }
    return 'Maintain weight';
  }

  double get _tdeeEstimate {
    if (widget.height <= 0 || widget.currentWeight <= 0) return 2000;
    double bmr = widget.gender == 'male'
        ? 10 * widget.currentWeight + 6.25 * widget.height - 5 * widget.age + 5
        : 10 * widget.currentWeight +
              6.25 * widget.height -
              5 * widget.age -
              161;
    return bmr * 1.55; // moderate activity default
  }

  @override
  Widget build(BuildContext context) {
    final showPace = _goalWeight > 0 && widget.currentWeight > 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: Space.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepHeading(
            title: 'Your Goal',
            subtitle: 'Where do you want to be?',
          ),

          if (widget.currentWeight > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s12),
              child: InsetGroup(
                inset: false,
                children: [
                  GroupRow(
                    title: 'Current weight',
                    trailing: _ValueText(
                      '${widget.currentWeight.toStringAsFixed(1)} kg',
                    ),
                  ),
                ],
              ),
            ),

          _OField(
            label: 'Goal weight (kg)',
            controller: widget.goalWeightController,
            keyboardType: TextInputType.number,
            onChanged: (_) {
              widget.onFieldChanged();
              setState(() {});
            },
          ),

          if (_goalLabel.isNotEmpty) ...[
            const SizedBox(height: Space.s12),
            InsetGroup(
              inset: false,
              children: [
                GroupRow(
                  title: 'Your target',
                  trailing: _ValueText(_goalLabel),
                ),
              ],
            ),
          ],

          if (showPace) ...[
            const SizedBox(height: Space.s32),
            Text('Choose your pace', style: AppTheme.text.subheading),
            const SizedBox(height: Space.s4),
            Text(
              'How fast do you want to reach your goal?',
              style: AppTheme.text.bodySecondary,
            ),
            const SizedBox(height: Space.s16),
            GoalPaceSlider(
              weight: widget.currentWeight,
              goalWeight: _goalWeight,
              tdee: _tdeeEstimate,
              initialPace: widget.goalPace,
              onPaceChanged: widget.onPaceChanged,
              onCaloriesChanged:
                  (_) {}, // calories computed server-side in fromOnboarding
            ),
          ],

          const SizedBox(height: Space.s16),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// STEP 3: Activity Level
// ─────────────────────────────────────────────
class _Step3Activity extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _Step3Activity({required this.selected, required this.onChanged});

  static const _options = [
    ('sedentary', 'Sedentary', 'Desk job, little to no exercise'),
    ('light', 'Lightly Active', 'Exercise 1–3 days/week'),
    ('moderate', 'Moderate', 'Exercise 3–5 days/week'),
    ('active', 'Very Active', 'Hard exercise 6–7 days/week'),
    ('athlete', 'Athlete', 'Twice a day or physical job'),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: Space.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepHeading(
            title: 'Activity Level',
            subtitle: 'How active are you on a typical week?',
          ),
          _ChoiceGroup(
            options: _options,
            selected: selected,
            onChanged: onChanged,
          ),
          const SizedBox(height: Space.s16),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// STEP 4: Diet & App Use
// ─────────────────────────────────────────────
class _Step4DietUse extends StatelessWidget {
  final String dietType;
  final String appUse;
  final ValueChanged<String> onDietChanged;
  final ValueChanged<String> onUseChanged;

  const _Step4DietUse({
    required this.dietType,
    required this.appUse,
    required this.onDietChanged,
    required this.onUseChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: Space.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepHeading(
            title: 'Diet & Goals',
            subtitle: 'Help us tailor your macros.',
            bottomGap: Space.s8,
          ),

          const _SectionLabel('Diet type'),
          _ChoiceGroup(
            options: const [
              ('nonveg', 'Non-Vegetarian', 'Includes meat, fish, eggs'),
              ('veg', 'Vegetarian', 'No meat or fish'),
              ('vegan', 'Vegan', 'No animal products'),
            ],
            selected: dietType,
            onChanged: onDietChanged,
          ),

          const _SectionLabel("What's the app for?"),
          _ChoiceGroup(
            options: const [
              ('both', 'Macros + Gym', 'Track food and workouts'),
              ('macros', 'Macros Only', 'Just track nutrition'),
              ('gym', 'Gym Only', 'Just track workouts'),
            ],
            selected: appUse,
            onChanged: onUseChanged,
          ),
          const SizedBox(height: Space.s16),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// STEP 5: Mantra
// ─────────────────────────────────────────────
class _Step5Mantra extends StatelessWidget {
  final TextEditingController mantraController;

  const _Step5Mantra({required this.mantraController});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: Space.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepHeading(
            title: 'One Last Thing',
            subtitle: "What do you want to hear when you're struggling?",
          ),

          TextField(
            controller: mantraController,
            style: AppTheme.text.body.copyWith(fontSize: TypeScale.titleLg),
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: _fieldDecoration().copyWith(
              hintText:
                  '"Every rep counts." / "You showed up." / "Keep going."',
              hintStyle: AppTheme.text.body.copyWith(
                color: AppTheme.textDisabled,
              ),
            ),
          ),

          const SizedBox(height: Space.s12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s4),
            child: Text(
              "This will show up as a notification on tough days. You can skip this if you want.",
              style: AppTheme.text.bodySecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// SHARED WIDGETS
// ─────────────────────────────────────────────
class _StepHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  final double bottomGap;

  const _StepHeading({
    required this.title,
    required this.subtitle,
    this.bottomGap = Space.s32,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.text.display.copyWith(
              fontWeight: FontWeights.bold,
            ),
          ),
          const SizedBox(height: Space.s8),
          Text(subtitle, style: AppTheme.text.bodySecondary),
        ],
      ),
    );
  }
}

/// Small uppercase label above a group, aligned with row text.
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.s16,
        Space.s24,
        Space.s16,
        Space.s8,
      ),
      child: Text(label.toUpperCase(), style: AppTheme.text.overline),
    );
  }
}

class _ValueText extends StatelessWidget {
  final String text;
  const _ValueText(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTheme.text.body.copyWith(
        color: AppTheme.textSecondary,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

InputDecoration _fieldDecoration({String? label}) {
  return InputDecoration(
    labelText: label,
    labelStyle: AppTheme.text.bodySecondary,
    filled: true,
    fillColor: AppTheme.surface,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.md),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.md),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.md),
      borderSide: BorderSide(color: AppTheme.accent, width: 1.5),
    ),
  );
}

class _OField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;

  const _OField({
    required this.label,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final numeric = keyboardType == TextInputType.number;
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: AppTheme.text.body.copyWith(
        fontFeatures: numeric ? const [FontFeature.tabularFigures()] : null,
      ),
      onChanged: onChanged,
      inputFormatters: numeric
          ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))]
          : null,
      decoration: _fieldDecoration(label: label),
    );
  }
}

/// Neutral segmented control: gray track, raised white/graphite thumb.
class _Segmented extends StatelessWidget {
  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onChanged;

  const _Segmented({
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final thumb = AppTheme.isLight ? AppTheme.surface : AppTheme.surfaceElevated;
    return Container(
      padding: const EdgeInsets.all(Space.s2),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSecondary,
        borderRadius: BorderRadius.circular(Radii.sm + Space.s2),
      ),
      child: Row(
        children: [
          for (final o in options)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(o.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: Space.s8),
                  decoration: BoxDecoration(
                    color: o.$1 == selected ? thumb : Colors.transparent,
                    borderRadius: BorderRadius.circular(Radii.sm),
                    boxShadow: o.$1 == selected
                        ? [
                            BoxShadow(
                              color: FixedColors.shadow.withValues(alpha: 0.08),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    o.$2,
                    style: AppTheme.text.label.copyWith(
                      color: o.$1 == selected
                          ? AppTheme.textPrimary
                          : AppTheme.textSecondary,
                      fontWeight: o.$1 == selected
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
  }
}

/// Single-choice list as one inset group with a check on the selected row.
class _ChoiceGroup extends StatelessWidget {
  final List<(String, String, String)> options;
  final String selected;
  final ValueChanged<String> onChanged;

  const _ChoiceGroup({
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final checkColor = AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent;
    return InsetGroup(
      inset: false,
      children: [
        for (final o in options)
          GroupRow(
            title: o.$2,
            subtitle: o.$3,
            trailing: o.$1 == selected
                ? Icon(Icons.check_rounded, color: checkColor, size: 22)
                : const SizedBox(width: 22),
            onTap: () => onChanged(o.$1),
          ),
      ],
    );
  }
}
