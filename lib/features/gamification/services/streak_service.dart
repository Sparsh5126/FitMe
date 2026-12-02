import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';
import 'package:fitme/features/notifications/notification_service.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';

class StreakService {
  static final _repo = NutritionRepository();

  static const _milestones = [3, 5, 7, 14, 30, 60, 100];

  // ─────────────────────────────────────────
  // CALL ON APP OPEN / AFTER FOOD LOG
  // ─────────────────────────────────────────
  static Future<void> evaluate(
    UserProfile profile, {
    bool force = false,
  }) async {
    final today = FoodItem.dateFor(DateTime.now());

    final longest = profile.longestStreak;
    final prevStreak = profile.currentStreak;
    final lastEvaluated = profile.streakLastEvaluated;

    if (!force && lastEvaluated == today) {
      return; // already ran today, and not forced
    }

    final hitDays = await _getHitDays(90);
    final current = _calculateStreak(hitDays);
    final newLongest = current > longest ? current : longest;

    await ProfileRepository.update({
      'currentStreak': current,
      'longestStreak': newLongest,
      'streakLastEvaluated': today,
    });

    // Fire milestone notification if newly crossed
    for (final m in _milestones) {
      if (current >= m && prevStreak < m) {
        await NotificationService.showStreakMilestone(m, profile);
        break;
      }
    }

    // Redemption arc: was 0 yesterday, now > 0 today
    if (prevStreak == 0 && current > 0) {
      await NotificationService.showRedemptionArc();
    }
  }

  // ─────────────────────────────────────────
  // FULL 90-DAY HIT DAYS (for streak screen)
  // ─────────────────────────────────────────
  static Future<Set<String>> getHitDays() async => _getHitDays(90);

  static Future<Set<String>> _getHitDays(int days) async {
    final now = DateTime.now();
    final logs = await _repo.getLogsForRange(
      now.subtract(Duration(days: days - 1)),
      now,
    );
    return logs.map((l) => l.dateString).toSet();
  }

  // Consecutive days from today backwards
  static int _calculateStreak(Set<String> hitDays) {
    final now = DateTime.now();
    int streak = 0;
    for (int i = 0; i < 90; i++) {
      final key = FoodItem.dateFor(now.subtract(Duration(days: i)));
      if (hitDays.contains(key)) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }
}
