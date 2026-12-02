import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/models/user_profile.dart';

/// Reusable pace selector used in Onboarding Step 2 and Profile > Edit Goals.
/// Shows 5 pace chips, a live projection group, and a "set manually" toggle.
class GoalPaceSlider extends StatefulWidget {
  final double weight;
  final double goalWeight;
  final double tdee;
  final String initialPace;
  final ValueChanged<String> onPaceChanged;
  final ValueChanged<int> onCaloriesChanged;

  const GoalPaceSlider({
    super.key,
    required this.weight,
    required this.goalWeight,
    required this.tdee,
    required this.initialPace,
    required this.onPaceChanged,
    required this.onCaloriesChanged,
  });

  @override
  State<GoalPaceSlider> createState() => _GoalPaceSliderState();
}

class _GoalPaceSliderState extends State<GoalPaceSlider> {
  static const _paces = ['very_slow', 'slow', 'moderate', 'fast', 'aggressive'];
  static const _labels = [
    'Very Slow',
    'Slow',
    'Moderate',
    'Fast',
    'Aggressive',
  ];

  late String _pace;
  bool _manualMode = false;
  late TextEditingController _manualCtrl;

  @override
  void initState() {
    super.initState();
    _pace = _paces.contains(widget.initialPace)
        ? widget.initialPace
        : 'moderate';
    _manualCtrl = TextEditingController(text: _targetCals(_pace).toString());
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.onCaloriesChanged(_targetCals(_pace)),
    );
  }

  @override
  void dispose() {
    _manualCtrl.dispose();
    super.dispose();
  }

  bool get _isMaintain => widget.goalWeight == widget.weight;
  bool get _isLosing => widget.goalWeight < widget.weight;

  int _targetCals(String pace) {
    final d = UserProfile.paceDelta(pace);
    double t;
    if (_isMaintain) {
      t = widget.tdee;
    } else if (_isLosing) {
      t = widget.tdee - d;
    } else {
      t = widget.tdee + (d * 0.6);
    }
    return t.clamp(1200, 4000).round();
  }

  double _weeklyKg(String pace) => UserProfile.weeklyChangeKg(pace);

  int _weeksToGoal(String pace) {
    final diff = (widget.goalWeight - widget.weight).abs();
    if (diff <= 0) return 0;
    final w = _weeklyKg(pace);
    return w > 0 ? (diff / w).ceil() : 0;
  }

  void _selectPace(String p) {
    setState(() {
      _pace = p;
      _manualCtrl.text = _targetCals(p).toString();
    });
    widget.onPaceChanged(p);
    widget.onCaloriesChanged(_targetCals(p));
  }

  @override
  Widget build(BuildContext context) {
    final cals = _manualMode
        ? (int.tryParse(_manualCtrl.text) ?? _targetCals(_pace))
        : _targetCals(_pace);
    final weekly = _weeklyKg(_pace);
    final weeks = _weeksToGoal(_pace);
    final sign = _isLosing ? '-' : (_isMaintain ? '±' : '+');
    final linkColor = AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Pace chips (neutral choice chips) ─────────────────────────────
        if (!_manualMode) ...[
          Wrap(
            spacing: Space.s8,
            runSpacing: Space.s8,
            children: List.generate(_paces.length, (i) {
              final p = _paces[i];
              final sel = _pace == p;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  _selectPace(p);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.s16,
                    vertical: Space.s8,
                  ),
                  decoration: BoxDecoration(
                    color: sel ? AppTheme.textPrimary : AppTheme.surface,
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                  child: Text(
                    _labels[i],
                    style: AppTheme.text.label.copyWith(
                      color: sel ? AppTheme.background : AppTheme.textPrimary,
                      fontWeight:
                          sel ? FontWeights.semibold : FontWeights.medium,
                    ),
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: Space.s16),

          // ── Projection group ───────────────────────────────────────────
          Material(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(Radii.md),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _ProjRow(
                  icon: Icons.local_fire_department_outlined,
                  label: 'Target Calories',
                  value: '$cals kcal/day',
                ),
                const _Hairline(),
                _ProjRow(
                  icon: _isLosing
                      ? Icons.trending_down_rounded
                      : Icons.trending_up_rounded,
                  label: 'Weekly Change',
                  value: '$sign${weekly.toStringAsFixed(2)} kg/week',
                ),
                if (!_isMaintain) ...[
                  const _Hairline(),
                  _ProjRow(
                    icon: Icons.flag_outlined,
                    label: 'Goal in ~',
                    value: '$weeks weeks',
                  ),
                ],
              ],
            ),
          ),
        ],

        // ── Manual mode ───────────────────────────────────────────────────
        if (_manualMode) ...[
          TextField(
            controller: _manualCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: AppTheme.text.body.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              labelText: 'Target Calories (kcal/day)',
              labelStyle: AppTheme.text.bodySecondary,
              suffixText: 'kcal',
              suffixStyle: AppTheme.text.bodySecondary,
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
            onChanged: (v) {
              final c = int.tryParse(v) ?? 0;
              if (c > 0) widget.onCaloriesChanged(c);
            },
          ),
          const SizedBox(height: Space.s12),
          Text(
            'Auto macro split will be applied.',
            style: AppTheme.text.label,
          ),
        ],

        const SizedBox(height: Space.s12),

        // ── Toggle (text button) ──────────────────────────────────────────
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _manualMode = !_manualMode),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.s4),
            child: Row(
              children: [
                Icon(
                  _manualMode ? Icons.tune_outlined : Icons.edit_outlined,
                  size: 16,
                  color: linkColor,
                ),
                const SizedBox(width: Space.s4),
                Text(
                  _manualMode
                      ? 'Use pace selector instead'
                      : 'Set calories manually',
                  style: AppTheme.text.bodySecondary.copyWith(
                    color: linkColor,
                    fontWeight: FontWeights.semibold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: Space.s16 + 20 + Space.s12),
    child: Container(height: 0.5, color: AppTheme.border),
  );
}

class _ProjRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _ProjRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Space.s16,
      vertical: Space.s12,
    ),
    child: Row(
      children: [
        SizedBox(
          width: 20,
          child: Icon(icon, color: AppTheme.textSecondary, size: 18),
        ),
        const SizedBox(width: Space.s12),
        Expanded(
          child: Text(
            label,
            style: AppTheme.text.bodySecondary.copyWith(
              color: AppTheme.textPrimary,
            ),
          ),
        ),
        Text(
          value,
          style: AppTheme.text.bodySecondary.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeights.semibold,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}
