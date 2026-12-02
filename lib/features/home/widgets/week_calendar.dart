import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/theme/managers/theme_manager.dart';
import 'package:fitme/features/home/home_mode.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/core/theme/app_theme.dart';

/// Week strip (Mon–Sun) for the selected date. Dots mark days with entries.
/// Swipe to move a week; tap the month title to jump to any date.
class WeekCalendar extends ConsumerWidget {
  final HomeMode mode;
  const WeekCalendar({super.key, required this.mode});

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  void _select(WidgetRef ref, DateTime d) {
    final today = _dateOnly(DateTime.now());
    if (_dateOnly(d).isAfter(today)) return;
    HapticFeedback.selectionClick();
    ref.read(selectedDateProvider.notifier).setDate(d);
  }

  Future<void> _pickMonth(BuildContext context, WidgetRef ref, DateTime selected) async {
    final theme = ThemeManager.instance.activeTheme;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.dark(
            primary: theme.colors.accent,
            surface: theme.colors.surfacePrimary,
            onSurface: theme.colors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) ref.read(selectedDateProvider.notifier).setDate(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ThemeManager.instance.activeTheme;
    final c = theme.colors;
    final selected = _dateOnly(ref.watch(selectedDateProvider));
    final today = _dateOnly(DateTime.now());
    final logged = ref.watch(loggedDatesProvider(mode)).value ?? const {};
    final monday = selected.subtract(Duration(days: selected.weekday - 1));
    final isThisWeek = !today.isBefore(monday) &&
        today.isBefore(monday.add(const Duration(days: 7)));

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v > 200) {
          _select(ref, selected.subtract(const Duration(days: 7)));
        } else if (v < -200 && !isThisWeek) {
          final next = selected.add(const Duration(days: 7));
          _select(ref, next.isAfter(today) ? today : next);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.s16),
        child: Column(
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => _pickMonth(context, ref, selected),
                  child: Row(
                    children: [
                      Text(
                        '${_months[selected.month - 1]} ${selected.year}',
                        style: TextStyle(
                          color: c.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: TypeScale.body,
                        ),
                      ),
                      Icon(Icons.expand_more_rounded, color: c.textSecondary, size: 18),
                    ],
                  ),
                ),
                const Spacer(),
                if (selected != today)
                  GestureDetector(
                    onTap: () => _select(ref, today),
                    child: Text(
                      'Today',
                      style: TextStyle(
                        color: c.accent,
                        fontWeight: FontWeight.w700,
                        fontSize: TypeScale.bodySm,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Space.s8),
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: _Day(
                      label: _days[i],
                      date: monday.add(Duration(days: i)),
                      selected: monday.add(Duration(days: i)) == selected,
                      isToday: monday.add(Duration(days: i)) == today,
                      future: monday.add(Duration(days: i)).isAfter(today),
                      hasEntry: logged.contains(
                        FoodItem.dateFor(monday.add(Duration(days: i))),
                      ),
                      onTap: () => _select(ref, monday.add(Duration(days: i))),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  final String label;
  final DateTime date;
  final bool selected, isToday, future, hasEntry;
  final VoidCallback onTap;

  const _Day({
    required this.label,
    required this.date,
    required this.selected,
    required this.isToday,
    required this.future,
    required this.hasEntry,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = ThemeManager.instance.activeTheme.colors;
    final fg = selected
        ? AppTheme.onAccent
        : future
        ? c.textDisabled
        : c.textPrimary;
    return GestureDetector(
      onTap: future ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Text(label, style: TextStyle(color: c.textSecondary, fontSize: TypeScale.caption)),
          const SizedBox(height: Space.s4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? c.accent : Colors.transparent,
              shape: BoxShape.circle,
              border: isToday && !selected
                  ? Border.all(color: c.accent.withValues(alpha: 0.6))
                  : null,
            ),
            child: Text(
              '${date.day}',
              style: TextStyle(color: fg, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: Space.s4),
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: hasEntry ? c.accent : Colors.transparent,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}
