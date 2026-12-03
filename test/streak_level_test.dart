import 'package:flutter_test/flutter_test.dart';
import 'package:fitme/features/consistency/models/consistency_models.dart';

ConsistencySnapshot _snap(int streak) => ConsistencySnapshot(
  currentStreak: streak,
  longestStreak: streak,
  weeklyActiveDays: 0,
  monthlyActiveDays: 0,
  momentum: 0,
  hitDays: const {},
  lastCalculated: DateTime(2026),
);

void main() {
  test('level comes from streak days alone', () {
    expect(StreakTier.forStreak(0), StreakTier.lightDumbbell);
    expect(StreakTier.forStreak(7), StreakTier.lightDumbbell);
    expect(StreakTier.forStreak(8), StreakTier.heavyDumbbell);
    expect(StreakTier.forStreak(22), StreakTier.barbell);
    expect(StreakTier.forStreak(45), StreakTier.onePlateBarbell);
    expect(StreakTier.forStreak(90), StreakTier.twoPlateBarbell);
    expect(StreakTier.forStreak(179), StreakTier.twoPlateBarbell);
    expect(StreakTier.forStreak(180), StreakTier.fourPlateBarbell);
  });

  test('next-level text names the next dumbbell and counts real days', () {
    final s = _snap(10); // heavy dumbbell, barbell at 22
    expect(s.nextLevelLabel, 'Gold Efficiency');
    expect(s.daysToNextLevel, 12);
    expect(s.levelProgress, closeTo(2 / 14, 1e-9));
  });

  test('max level has nothing left', () {
    final s = _snap(200);
    expect(s.streakLevel, StreakTier.maxLevel);
    expect(s.daysToNextLevel, 0);
    expect(s.levelProgress, 1);
  });
}
