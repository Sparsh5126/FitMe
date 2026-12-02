import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/core/widgets/goal_pace_slider.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/gamification/screens/wrapped_screen.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

const _tabular = [FontFeature.tabularFigures()];

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        bottom: false, // content scrolls under the floating tab bar
        child: profileAsync.when(
          loading: () =>
              Center(child: CircularProgressIndicator(color: AppTheme.accent)),
          error: (e, _) => Center(
            child: Text(
              '$e',
              style: AppTheme.text.body.copyWith(color: AppTheme.error),
            ),
          ),
          data: (profile) {
            if (profile == null) return const SizedBox();
            final toGo = (profile.goalWeight - profile.weight).abs();
            final isLosing = profile.goalWeight < profile.weight;
            final linkColor = AppTheme.isLight
                ? AppTheme.accentDark
                : AppTheme.accent;

            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
              ),
              children: [
                const LargeTitle('Profile'),
                const SizedBox(height: Space.s8),
                _AccountCard(profile: profile),

                // ── Personal details ──────────────────────────────────
                const GroupHeader('Personal Details'),
                InsetGroup(
                  separatorIndent: IconTile.separatorIndent,
                  children: [
                    _DetailRow(
                      icon: Icons.cake_outlined,
                      color: TileColors.pink,
                      label: 'Age',
                      value: '${profile.age} years',
                    ),
                    _DetailRow(
                      icon: Icons.height_rounded,
                      color: TileColors.teal,
                      label: 'Height',
                      value: '${profile.height.toStringAsFixed(0)} cm',
                    ),
                    _DetailRow(
                      icon: Icons.monitor_weight_outlined,
                      color: TileColors.indigo,
                      label: 'Current Weight',
                      value: '${profile.weight} kg',
                    ),
                    _DetailRow(
                      icon: Icons.flag_outlined,
                      color: TileColors.green,
                      label: 'Goal Weight',
                      value: '${profile.goalWeight} kg',
                    ),
                    _DetailRow(
                      icon: isLosing
                          ? Icons.trending_down_rounded
                          : Icons.trending_up_rounded,
                      color: TileColors.orange,
                      label: 'Weight to Goal',
                      value:
                          '${toGo.toStringAsFixed(1)} kg ${isLosing ? 'to lose' : 'to gain'}',
                    ),
                    _DetailRow(
                      icon: Icons.directions_run_outlined,
                      color: TileColors.yellow,
                      label: 'Activity Level',
                      value: _activityLabel(profile.activityLevel),
                    ),
                    _DetailRow(
                      icon: Icons.restaurant_outlined,
                      color: TileColors.red,
                      label: 'Diet Type',
                      value: _capitalize(profile.dietType),
                    ),
                    _DetailRow(
                      icon: Icons.fitness_center_outlined,
                      color: TileColors.blue,
                      label: 'App Use',
                      value: _appUseLabel(profile.appUse),
                    ),
                  ],
                ),

                // ── Daily goals ───────────────────────────────────────
                GroupHeader(
                  'Daily goals',
                  trailing: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _showEditGoals(context, profile, ref),
                    child: Text(
                      'Edit',
                      style: AppTheme.text.label.copyWith(
                        color: linkColor,
                        fontWeight: FontWeights.semibold,
                      ),
                    ),
                  ),
                ),
                InsetGroup(
                  separatorIndent: Space.s16 + 8 + Space.s12,
                  children: [
                    _GoalRow(
                      label: 'Calories',
                      value: '${formatCount(profile.dynamicCalories)} kcal',
                      color: AppTheme.textPrimary,
                    ),
                    _GoalRow(
                      label: 'Protein',
                      value: '${profile.dynamicProtein} g',
                      color: AppTheme.proteinColor,
                    ),
                    _GoalRow(
                      label: 'Carbs',
                      value: '${profile.dynamicCarbs} g',
                      color: AppTheme.carbsColor,
                    ),
                    _GoalRow(
                      label: 'Fats',
                      value: '${profile.dynamicFats} g',
                      color: AppTheme.fatsColor,
                    ),
                  ],
                ),

                // ── Mantra ────────────────────────────────────────────
                if (profile.mantra.isNotEmpty) ...[
                  const GroupHeader('Your Mantra'),
                  InsetGroup(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.s16,
                          vertical: Space.s12,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Text(
                            '"${profile.mantra}"',
                            style: AppTheme.text.body.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                // ── Actions ───────────────────────────────────────────
                const SizedBox(height: Space.s24),
                InsetGroup(
                  separatorIndent: IconTile.separatorIndent,
                  children: [
                    GroupRow(
                      leading: const IconTile(
                        Icons.edit_outlined,
                        TileColors.blue,
                      ),
                      title: 'Edit Profile',
                      chevron: true,
                      onTap: () => _showEditSheet(context, profile, ref),
                    ),
                    if (kDebugMode)
                      GroupRow(
                        leading: const IconTile(
                          Icons.auto_awesome_mosaic_outlined,
                          TileColors.purple,
                        ),
                        title: 'Debug: Show My Covered',
                        chevron: true,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const Scaffold(body: WrappedScreen()),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showEditGoals(
    BuildContext context,
    UserProfile profile,
    WidgetRef ref,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditGoalsSheet(profile: profile, ref: ref),
    );
  }

  void _showEditSheet(
    BuildContext context,
    UserProfile profile,
    WidgetRef ref,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileSheet(profile: profile, ref: ref),
    );
  }

  String _activityLabel(String level) {
    const map = {
      'sedentary': 'Sedentary',
      'light': 'Lightly Active',
      'moderate': 'Moderate',
      'active': 'Very Active',
      'athlete': 'Athlete',
    };
    return map[level] ?? level;
  }

  String _appUseLabel(String use) {
    const map = {
      'both': 'Macros + Gym',
      'macros': 'Macros Only',
      'gym': 'Gym Only',
    };
    return map[use] ?? use;
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// ─────────────────────────────────────────────
// ACCOUNT CARD
// ─────────────────────────────────────────────
class _AccountCard extends StatelessWidget {
  final UserProfile profile;
  const _AccountCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    return InsetGroup(
      children: [
        Padding(
          padding: const EdgeInsets.all(Space.s16),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSecondary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  profile.name.isNotEmpty ? profile.name[0].toUpperCase() : '?',
                  style: AppTheme.text.heading.copyWith(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeights.semibold,
                  ),
                ),
              ),
              const SizedBox(width: Space.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.name, style: AppTheme.text.subheading),
                    const SizedBox(height: Space.s2),
                    Text(
                      'BMI ${profile.bmi.toStringAsFixed(1)} · ${profile.bmiCategory}',
                      style: AppTheme.text.bodySecondary.copyWith(
                        fontFeatures: _tabular,
                      ),
                    ),
                    const SizedBox(height: Space.s2),
                    Text(
                      'Data stays on this phone',
                      style: AppTheme.text.label,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// ROWS
// ─────────────────────────────────────────────
class _DetailRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  const _DetailRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      leading: IconTile(icon, color),
      title: label,
      trailing: Text(
        value,
        style: AppTheme.text.body.copyWith(
          color: AppTheme.textSecondary,
          fontFeatures: _tabular,
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _GoalRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      leading: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      title: label,
      trailing: Text(
        value,
        style: AppTheme.text.body.copyWith(
          color: AppTheme.textSecondary,
          fontFeatures: _tabular,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// SHEET CHROME
// ─────────────────────────────────────────────
class _SheetScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget button;
  const _SheetScaffold({
    required this.title,
    this.subtitle,
    required this.children,
    required this.button,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Radii.xxl),
        ),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: safeBottom + Space.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: Space.s8),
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
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.page + Space.s4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTheme.text.heading),
                  if (subtitle != null) ...[
                    const SizedBox(height: Space.s4),
                    Text(
                      subtitle!,
                      style: AppTheme.text.bodySecondary.copyWith(
                        fontFeatures: _tabular,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ...children,
            const SizedBox(height: Space.s24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              child: button,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// EDIT PROFILE SHEET
// ─────────────────────────────────────────────
class _EditProfileSheet extends StatefulWidget {
  final UserProfile profile;
  final WidgetRef ref;
  const _EditProfileSheet({required this.profile, required this.ref});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _goalWeightCtrl;
  late TextEditingController _mantraCtrl;
  late String _gender;
  late String _activityLevel;
  late String _dietType;
  late String _appUse;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.name);
    _ageCtrl = TextEditingController(text: widget.profile.age.toString());
    _heightCtrl = TextEditingController(text: widget.profile.height.toString());
    _weightCtrl = TextEditingController(text: widget.profile.weight.toString());
    _goalWeightCtrl = TextEditingController(
      text: widget.profile.goalWeight.toString(),
    );
    _mantraCtrl = TextEditingController(text: widget.profile.mantra);
    _gender = widget.profile.gender;
    _activityLevel = widget.profile.activityLevel;
    _dietType = widget.profile.dietType;
    _appUse = widget.profile.appUse;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _goalWeightCtrl.dispose();
    _mantraCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final updated = UserProfile.fromOnboarding(
      uid: widget.profile.uid,
      name: _nameCtrl.text.trim(),
      age: int.tryParse(_ageCtrl.text) ?? widget.profile.age,
      weight: double.tryParse(_weightCtrl.text) ?? widget.profile.weight,
      height: double.tryParse(_heightCtrl.text) ?? widget.profile.height,
      gender: _gender,
      goalWeight:
          double.tryParse(_goalWeightCtrl.text) ?? widget.profile.goalWeight,
      activityLevel: _activityLevel,
      dietType: _dietType,
      appUse: _appUse,
      mantra: _mantraCtrl.text.trim(),
    );

    await ProfileRepository.save(updated);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return _SheetScaffold(
      title: 'Edit Profile',
      button: PrimaryButton(
        label: 'Save Changes',
        loading: _saving,
        onPressed: _save,
      ),
      children: [
        const GroupHeader('About you'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: Column(
            children: [
              _EditField(label: 'Name', controller: _nameCtrl, numeric: false),
              const SizedBox(height: Space.s12),
              Row(
                children: [
                  Expanded(
                    child: _EditField(label: 'Age', controller: _ageCtrl),
                  ),
                  const SizedBox(width: Space.s12),
                  Expanded(
                    child: _EditField(
                      label: 'Height (cm)',
                      controller: _heightCtrl,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.s12),
              Row(
                children: [
                  Expanded(
                    child: _EditField(
                      label: 'Current Weight (kg)',
                      controller: _weightCtrl,
                    ),
                  ),
                  const SizedBox(width: Space.s12),
                  Expanded(
                    child: _EditField(
                      label: 'Goal Weight (kg)',
                      controller: _goalWeightCtrl,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.s12),
              _EditField(
                label: 'Your Mantra',
                controller: _mantraCtrl,
                numeric: false,
              ),
            ],
          ),
        ),
        const GroupHeader('Preferences'),
        InsetGroup(
          children: [
            _DropdownRow(
              label: 'Gender',
              value: _gender,
              items: const [
                DropdownMenuItem(value: 'male', child: Text('Male')),
                DropdownMenuItem(value: 'female', child: Text('Female')),
              ],
              onChanged: (v) => setState(() => _gender = v!),
            ),
            _DropdownRow(
              label: 'Activity Level',
              value: _activityLevel,
              items: const [
                DropdownMenuItem(value: 'sedentary', child: Text('Sedentary')),
                DropdownMenuItem(value: 'light', child: Text('Lightly Active')),
                DropdownMenuItem(value: 'moderate', child: Text('Moderate')),
                DropdownMenuItem(value: 'active', child: Text('Very Active')),
                DropdownMenuItem(value: 'athlete', child: Text('Athlete')),
              ],
              onChanged: (v) => setState(() => _activityLevel = v!),
            ),
            _DropdownRow(
              label: 'Diet Type',
              value: _dietType,
              items: const [
                DropdownMenuItem(value: 'nonveg', child: Text('Non-Veg')),
                DropdownMenuItem(value: 'veg', child: Text('Vegetarian')),
                DropdownMenuItem(value: 'vegan', child: Text('Vegan')),
              ],
              onChanged: (v) => setState(() => _dietType = v!),
            ),
            _DropdownRow(
              label: 'App Use',
              value: _appUse,
              items: const [
                DropdownMenuItem(value: 'both', child: Text('Macros + Gym')),
                DropdownMenuItem(value: 'macros', child: Text('Macros Only')),
                DropdownMenuItem(value: 'gym', child: Text('Gym Only')),
              ],
              onChanged: (v) => setState(() => _appUse = v!),
            ),
          ],
        ),
      ],
    );
  }
}

class _EditField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool numeric;
  const _EditField({
    required this.label,
    required this.controller,
    this.numeric = true,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: AppTheme.text.body.copyWith(
        fontFeatures: numeric ? _tabular : null,
      ),
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      inputFormatters: numeric
          ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))]
          : null,
      decoration: _fieldDecoration(label),
    );
  }
}

InputDecoration _fieldDecoration(String label, {String? suffix}) {
  return InputDecoration(
    labelText: label,
    labelStyle: AppTheme.text.bodySecondary,
    suffixText: suffix,
    suffixStyle: AppTheme.text.bodySecondary,
    filled: true,
    fillColor: AppTheme.surface,
    // Explicit padding so label + value don't overlap/clip.
    contentPadding: const EdgeInsets.symmetric(
      horizontal: Space.s16,
      vertical: Space.s16,
    ),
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

/// Grouped row with an inline dropdown as its trailing value.
class _DropdownRow extends StatelessWidget {
  final String label;
  final String value;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?> onChanged;

  const _DropdownRow({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: Space.s16, right: Space.s8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTheme.text.body.copyWith(
                fontWeight: FontWeights.medium,
              ),
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              items: items,
              onChanged: onChanged,
              dropdownColor: AppTheme.surface,
              borderRadius: BorderRadius.circular(Radii.md),
              style: AppTheme.text.body.copyWith(color: AppTheme.textSecondary),
              icon: Icon(
                Icons.unfold_more_rounded,
                color: AppTheme.textDisabled,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// EDIT GOALS SHEET
// ─────────────────────────────────────────────
class _EditGoalsSheet extends StatefulWidget {
  final UserProfile profile;
  final WidgetRef ref;
  const _EditGoalsSheet({required this.profile, required this.ref});

  @override
  State<_EditGoalsSheet> createState() => _EditGoalsSheetState();
}

class _EditGoalsSheetState extends State<_EditGoalsSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  late TextEditingController _calsCtrl;
  late String _pace;
  int _manualCals = 0;
  int _paceCals = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    // Keep the segmented control in sync when the user swipes the pages.
    _tabCtrl.addListener(() {
      if (mounted) setState(() {});
    });
    _pace = widget.profile.goalPace;
    _manualCals = widget.profile.dynamicCalories;
    _paceCals = widget.profile.dynamicCalories;
    _calsCtrl = TextEditingController(
      text: widget.profile.dynamicCalories.toString(),
    );
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _calsCtrl.dispose();
    super.dispose();
  }

  Map<String, int> _computeMacros(int targetCals) {
    final p = widget.profile;
    double proteinMult = (p.appUse == 'gym' || p.appUse == 'both') ? 2.0 : 1.6;
    if (p.dietType == 'nonveg') proteinMult += 0.1;
    final protein = (p.weight * proteinMult).round().clamp(100, 300);
    final fats = ((targetCals * 0.25) / 9).round();
    final carbs = ((targetCals - protein * 4 - fats * 9) / 4).round().clamp(
      50,
      500,
    );
    return {
      'calories': targetCals,
      'protein': protein,
      'carbs': carbs,
      'fats': fats,
    };
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final finalCals = _tabCtrl.index == 0 ? _manualCals : _paceCals;
    final m = _computeMacros(finalCals);

    // Must update the base goals too, or the re-balancer reverts the edit.
    final updated = widget.profile.withGoals(
      calories: m['calories']!,
      protein: m['protein']!,
      carbs: m['carbs']!,
      fats: m['fats']!,
      goalPace: _pace,
    );
    await ProfileRepository.save(updated);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;

    return _SheetScaffold(
      title: 'Edit Goals',
      subtitle:
          '${UserProfile.paceLabel(p.goalPace)} pace · ${formatCount(p.dynamicCalories)} kcal/day',
      button: PrimaryButton(
        label: 'Save Goals',
        loading: _saving,
        onPressed: _save,
      ),
      children: [
        const SizedBox(height: Space.s16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: _SegmentedControl(
            labels: const ['Manual', 'By Pace'],
            selected: _tabCtrl.index,
            onChanged: (i) => _tabCtrl.animateTo(i),
          ),
        ),
        const SizedBox(height: Space.s16),
        SizedBox(
          height: 320,
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              // ── Manual tab ────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _calsCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: AppTheme.text.body.copyWith(
                        fontSize: TypeScale.title,
                        fontFeatures: _tabular,
                      ),
                      decoration: _fieldDecoration(
                        'Target Calories',
                        suffix: 'kcal/day',
                      ),
                      onChanged: (v) => setState(
                        () => _manualCals = int.tryParse(v) ?? _manualCals,
                      ),
                    ),
                    if (_manualCals > 0) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Space.s16,
                          Space.s24,
                          Space.s16,
                          Space.s8,
                        ),
                        child: Text(
                          'AUTO MACRO SPLIT',
                          style: AppTheme.text.overline,
                        ),
                      ),
                      Builder(
                        builder: (_) {
                          final m = _computeMacros(_manualCals);
                          return InsetGroup(
                            inset: false,
                            separatorIndent: Space.s16 + 8 + Space.s12,
                            children: [
                              _GoalRow(
                                label: 'Protein',
                                value: '${m['protein']} g',
                                color: AppTheme.proteinColor,
                              ),
                              _GoalRow(
                                label: 'Carbs',
                                value: '${m['carbs']} g',
                                color: AppTheme.carbsColor,
                              ),
                              _GoalRow(
                                label: 'Fats',
                                value: '${m['fats']} g',
                                color: AppTheme.fatsColor,
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),

              // ── Pace tab ──────────────────────────────────────────
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                child: GoalPaceSlider(
                  weight: p.weight,
                  goalWeight: p.goalWeight,
                  tdee: p.tdee,
                  initialPace: _pace,
                  onPaceChanged: (pace) => setState(() => _pace = pace),
                  onCaloriesChanged: (cals) => setState(() => _paceCals = cals),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Neutral segmented control: gray track, raised white/graphite thumb.
class _SegmentedControl extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  const _SegmentedControl({
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final thumb = AppTheme.isLight
        ? AppTheme.surface
        : AppTheme.surfaceElevated;
    return Container(
      padding: const EdgeInsets.all(Space.s2),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSecondary,
        borderRadius: BorderRadius.circular(Radii.sm + Space.s2),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final sel = i == selected;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(i);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: Space.s8),
                decoration: BoxDecoration(
                  color: sel ? thumb : Colors.transparent,
                  borderRadius: BorderRadius.circular(Radii.sm),
                  boxShadow: sel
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
                  textAlign: TextAlign.center,
                  style: AppTheme.text.label.copyWith(
                    color: sel ? AppTheme.textPrimary : AppTheme.textSecondary,
                    fontWeight: sel ? FontWeights.semibold : FontWeights.medium,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
