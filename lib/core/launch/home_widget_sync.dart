import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';

/// Today's logs, independent of the day selected in the app.
final todayLogsProvider = StreamProvider<List<FoodItem>>((ref) {
  return NutritionRepository().watchLogsForDate(
    FoodItem.dateFor(DateTime.now()),
  );
});

/// What the home-screen widget shows, as ready-to-display strings.
@immutable
class WidgetSnapshot {
  final String date;
  final String kcalLeft;
  final String kcalLine;
  final String kcalTarget;
  final String proteinLine;
  final String proteinEmpty;
  final int progress; // 0–100

  const WidgetSnapshot({
    required this.date,
    required this.kcalLeft,
    required this.kcalLine,
    required this.kcalTarget,
    required this.proteinLine,
    required this.proteinEmpty,
    required this.progress,
  });

  factory WidgetSnapshot.from(
    List<FoodItem> today,
    UserProfile profile,
    DateTime now,
  ) {
    final kcal = today.fold<int>(0, (s, f) => s + f.calories);
    final protein = today.fold<int>(0, (s, f) => s + f.protein);
    final target = profile.dailyCalories;
    final left = target - kcal;
    return WidgetSnapshot(
      date: FoodItem.dateFor(now),
      // Over target: show how far over, e.g. "+120", rather than a negative.
      kcalLeft: left >= 0 ? _n(left) : '+${_n(-left)}',
      kcalLine: '${_n(kcal)} / ${_n(target)} kcal',
      kcalTarget: _n(target),
      proteinLine: 'Protein $protein / ${profile.dailyProtein} g',
      proteinEmpty: 'Protein 0 / ${profile.dailyProtein} g',
      progress: target <= 0 ? 0 : (kcal * 100 / target).round().clamp(0, 100),
    );
  }

  Map<String, String> toData() => {
    'date': date,
    'kcal_left': kcalLeft,
    'kcal_line': kcalLine,
    'kcal_target': kcalTarget,
    'protein_line': proteinLine,
    'protein_empty': proteinEmpty,
    'progress': '$progress',
  };

  @override
  bool operator ==(Object other) =>
      other is WidgetSnapshot && mapEquals(other.toData(), toData());

  @override
  int get hashCode => Object.hashAll(toData().values);

  static String _n(int v) {
    final s = v.abs().toString();
    final b = StringBuffer(v < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }
}

/// Null until both today's logs and the profile have loaded.
final widgetSnapshotProvider = Provider<WidgetSnapshot?>((ref) {
  final logs = ref.watch(todayLogsProvider).value;
  final profile = ref.watch(userProfileProvider).value;
  if (logs == null || profile == null) return null;
  return WidgetSnapshot.from(logs, profile, DateTime.now());
});

/// Writes the snapshot for the Android widget and asks it to redraw.
abstract final class HomeWidgetSync {
  static const androidProvider = 'FitMeWidgetProvider';

  static Future<void> push(WidgetSnapshot s) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      for (final e in s.toData().entries) {
        await HomeWidget.saveWidgetData<String>(e.key, e.value);
      }
      await HomeWidget.updateWidget(androidName: androidProvider);
    } catch (e) {
      debugPrint('[HomeWidget] update failed: $e');
    }
  }
}

/// What the evening log reminder needs: whether it's on, and today's kcal.
/// Null until today's logs and the profile have loaded.
final logReminderStateProvider = Provider<({bool enabled, int kcal})?>((ref) {
  final logs = ref.watch(todayLogsProvider).value;
  final profile = ref.watch(userProfileProvider).value;
  if (logs == null || profile == null) return null;
  return (
    enabled: profile.logReminderEnabled,
    kcal: logs.fold<int>(0, (s, f) => s + f.calories),
  );
});
