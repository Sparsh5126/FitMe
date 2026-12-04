import 'package:flutter/foundation.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';

// Streak / consistency models (extracted from the removed FitPoints feature).

// ─── Enums ───────────────────────────────────────────────────────────────────

/// Efficiency levels, shown as the 3D dumbbell/barbell model. A level is
/// earned by current streak length alone: [startDays] days in a row.
enum StreakTier {
  lightDumbbell(0),
  heavyDumbbell(8),
  barbell(22),
  onePlateBarbell(45),
  twoPlateBarbell(90),
  fourPlateBarbell(180);

  const StreakTier(this.startDays);
  final int startDays;

  static const maxLevel = StreakTier.fourPlateBarbell;

  static StreakTier forStreak(int days) =>
      values.lastWhere((t) => days >= t.startDays);
}

typedef ConsistencyTier = StreakTier;
typedef StreakLevel = StreakTier;

extension StreakTierExtension on StreakTier {
  /// The level's name, shown everywhere a level is named.
  String get efficiencyLabel => switch (this) {
    StreakTier.lightDumbbell => 'Bronze Efficiency',
    StreakTier.heavyDumbbell => 'Silver Efficiency',
    StreakTier.barbell => 'Gold Efficiency',
    StreakTier.onePlateBarbell => 'Platinum Efficiency',
    StreakTier.twoPlateBarbell => 'Diamond Efficiency',
    StreakTier.fourPlateBarbell => 'Obsidian Efficiency',
  };

  /// What the 3D model shows at this level (used as a secondary label).
  String get streakLabel => switch (this) {
    StreakTier.lightDumbbell => 'Light Dumbbell',
    StreakTier.heavyDumbbell => 'Heavy Dumbbell',
    StreakTier.barbell => 'Barbell',
    StreakTier.onePlateBarbell => '1 Plate Barbell',
    StreakTier.twoPlateBarbell => '2 Plate Barbell',
    StreakTier.fourPlateBarbell => '4 Plate Barbell',
  };
}

enum LoggingQuality { poor, normal, high }

extension LoggingQualityExtension on LoggingQuality {
  double get modifier => switch (this) {
    LoggingQuality.poor => 0.5,
    LoggingQuality.normal => 1.0,
    LoggingQuality.high => 1.25,
  };
}

@immutable
class MealLogEntry {
  final String id;
  final String userId;
  final String mealName;
  final List<String> ingredients;
  final double calories;
  final double proteinGrams;
  final double carbGrams;
  final double fatGrams;
  final DateTime loggedAt;

  const MealLogEntry({
    required this.id,
    required this.userId,
    required this.mealName,
    required this.ingredients,
    required this.calories,
    required this.proteinGrams,
    required this.carbGrams,
    required this.fatGrams,
    required this.loggedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'mealName': mealName,
    'ingredients': ingredients,
    'calories': calories,
    'proteinGrams': proteinGrams,
    'carbGrams': carbGrams,
    'fatGrams': fatGrams,
    'loggedAt': loggedAt.toIso8601String(),
  };

  factory MealLogEntry.fromJson(Map<String, dynamic> json) => MealLogEntry(
    id: json['id'] as String,
    userId: json['userId'] as String,
    mealName: json['mealName'] as String,
    ingredients: List<String>.from(json['ingredients'] as List),
    calories: (json['calories'] as num).toDouble(),
    proteinGrams: (json['proteinGrams'] as num).toDouble(),
    carbGrams: (json['carbGrams'] as num).toDouble(),
    fatGrams: (json['fatGrams'] as num).toDouble(),
    loggedAt: DateTime.parse(json['loggedAt'] as String),
  );
}

@immutable
class ConsistencyMetrics {
  final String userId;
  final double adherenceScore; // 0–100
  final double loggingQualityScore; // 0–100
  final double goalCompletionRate; // 0–1
  final double activeDayFrequency; // active days / total days observed
  final int consecutiveQualityDays;
  final DateTime calculatedAt;

  const ConsistencyMetrics({
    required this.userId,
    required this.adherenceScore,
    required this.loggingQualityScore,
    required this.goalCompletionRate,
    required this.activeDayFrequency,
    required this.consecutiveQualityDays,
    required this.calculatedAt,
  });

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'adherenceScore': adherenceScore,
    'loggingQualityScore': loggingQualityScore,
    'goalCompletionRate': goalCompletionRate,
    'activeDayFrequency': activeDayFrequency,
    'consecutiveQualityDays': consecutiveQualityDays,
    'calculatedAt': calculatedAt.toIso8601String(),
  };
}

@immutable
class ConsistencySnapshot {
  final int currentStreak;
  final int longestStreak;
  final int weeklyActiveDays;
  final int monthlyActiveDays;
  final double momentum;
  final Set<String> hitDays;
  final DateTime lastCalculated;

  const ConsistencySnapshot({
    required this.currentStreak,
    required this.longestStreak,
    required this.weeklyActiveDays,
    required this.monthlyActiveDays,
    required this.momentum,
    required this.hitDays,
    required this.lastCalculated,
  });

  StreakLevel get streakLevel => StreakTier.forStreak(currentStreak);

  static ConsistencySnapshot empty() => ConsistencySnapshot(
    currentStreak: 0,
    longestStreak: 0,
    weeklyActiveDays: 0,
    monthlyActiveDays: 0,
    momentum: 0,
    hitDays: {},
    lastCalculated: DateTime.now(),
  );

  StreakTier? get _nextLevel => streakLevel == StreakTier.maxLevel
      ? null
      : StreakTier.values[streakLevel.index + 1];

  /// Progress from the current level's start to the next level (0–1).
  double get levelProgress {
    final next = _nextLevel;
    if (next == null) return 1;
    final start = streakLevel.startDays;
    return ((currentStreak - start) / (next.startDays - start)).clamp(0.0, 1.0);
  }

  String get nextLevelLabel => _nextLevel?.efficiencyLabel ?? 'Max efficiency';

  int get daysToNextLevel {
    final next = _nextLevel;
    return next == null ? 0 : next.startDays - currentStreak;
  }
}

// ─────────────────────────────────────────────
// ADHERENCE EVALUATOR
// ─────────────────────────────────────────────

enum AdherenceLevel {
  perfect, // ±10% cals, ±15% protein
  good, // ±20% cals
  fair, // Logged meaningful cals but missed targets
  poor, // Very few cals or no logs
}

class AdherenceEvaluator {
  static AdherenceLevel evaluate({
    required List<MealLogEntry> logs,
    required double calorieTarget,
    required double proteinTarget,
  }) {
    if (logs.isEmpty) return AdherenceLevel.poor;

    final totalCals = logs.fold<double>(0, (s, m) => s + m.calories);
    final totalPro = logs.fold<double>(0, (s, m) => s + m.proteinGrams);

    final calDiff = (totalCals - calorieTarget).abs() / calorieTarget;
    final proDiff = (totalPro - proteinTarget).abs() / proteinTarget;

    if (calDiff <= 0.1 && proDiff <= 0.15) return AdherenceLevel.perfect;
    if (calDiff <= 0.2) return AdherenceLevel.good;
    if (totalCals >= 300) return AdherenceLevel.fair;
    return AdherenceLevel.poor;
  }
}

/// Unified central logic for active day evaluation.
/// The ONLY place where we define what makes a day "active" for consistency/streak purposes.
class ActiveDayEvaluator {
  /// Min calories per log to count as "meaningful" (excludes water, micro-spam)
  static const double _minCaloriesPerLog = 20.0;

  /// Min total calories per day to count as "meaningful nutrition logging"
  static const double _minDailyCalories = 300.0;

  /// Min logs per day to count as "meaningful logging"
  static const int _minLogsForActivity = 1;

  /// Unified logic to determine if a day was "active" for consistency purposes.
  static bool isActiveDay(List<FoodItem> logs, {List<dynamic>? workouts}) {
    // Path 1: Meaningful nutrition logging
    if (logs.isNotEmpty) {
      final meaningfulLogs = logs.where((item) {
        final name = item.name.toLowerCase();
        if (name == 'water' || name.contains('hydration')) return false;
        if (item.calories < _minCaloriesPerLog) return false;
        return true;
      }).toList();

      if (meaningfulLogs.length >= _minLogsForActivity) {
        final totalCalories = meaningfulLogs.fold<double>(
          0,
          (s, item) => s + item.calories,
        );
        if (totalCalories >= _minDailyCalories) {
          debugPrint(
            '[ActiveDayEvaluator] Active via nutrition: ${meaningfulLogs.length} logs, ${totalCalories.toStringAsFixed(0)} cals',
          );
          return true;
        }
      }
    }

    // Path 2: Meaningful workout activity
    if (workouts != null && workouts.isNotEmpty) {
      if (_hasCompletedWorkout(workouts)) {
        debugPrint(
          '[ActiveDayEvaluator] Active via workout: ${workouts.length} sessions',
        );
        return true;
      }
    }

    return false;
  }

  /// Helper: check if a day has meaningful exercise activity
  static bool _hasCompletedWorkout(List<dynamic> workouts) {
    for (final w in workouts) {
      // Duck typing or explicit check depending on model availability
      // Assuming w has 'isCompleted' or similar
      try {
        if (w.isCompleted == true) return true;
        if (w.totalVolume > 0) return true;
        if (w.totalSets > 0) return true;
      } catch (_) {}
    }
    return false;
  }

  /// Helper: check if adherence completion is meaningful
  static bool _hasCompletedAdherence(Map<String, dynamic>? adherenceData) {
    // TODO: Implement based on your adherence completion rules
    return false;
  }
}
