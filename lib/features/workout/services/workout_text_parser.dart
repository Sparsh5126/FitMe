import 'package:fitme/core/models/workout.dart';
import 'package:fitme/features/workout/data/exercise_catalog.dart';

/// A workout described in chat, e.g. "heavy push day 60 min" or "ran 30 min".
class ParsedWorkout {
  final WorkoutKind kind;
  final WorkoutIntensity intensity;
  final int minutes;
  final List<String> muscles;
  final String? name;

  const ParsedWorkout({
    required this.kind,
    required this.intensity,
    required this.minutes,
    required this.muscles,
    this.name,
  });
}

/// Parses short workout messages locally, with no AI call.
///
/// To avoid hijacking food messages ("chicken legs 200g"), text counts as a
/// workout only when it has an activity word AND a duration, an intensity
/// word, or an unambiguous word like "workout"/"gym"/"cardio". Anything that
/// starts with `/workout` is always treated as a workout.
class WorkoutTextParser {
  WorkoutTextParser._();

  static final _duration = RegExp(
    r'(\d+(?:\.\d+)?)\s*(h|hr|hrs|hour|hours|m|min|mins|minute|minutes)\b',
  );

  static const _strong = {
    'workout',
    'gym',
    'cardio',
    'lifting',
    'lifted',
    'training',
    'hiit',
    'ran',
    'run',
    'running',
    'jog',
    'jogged',
    'jogging',
    'cycled',
    'cycling',
    'swam',
    'swim',
    'swimming',
    'treadmill',
    'elliptical',
    'rowing',
  };

  static const _cardioWords = {
    'cardio',
    'ran',
    'run',
    'running',
    'jog',
    'jogged',
    'jogging',
    'walk',
    'walked',
    'walking',
    'cycled',
    'cycling',
    'bike',
    'swam',
    'swim',
    'swimming',
    'treadmill',
    'elliptical',
    'rowing',
    'hiit',
    'skipping',
    'stairs',
  };

  static const _muscleWords = <String, String>{
    'chest': 'Chest',
    'push': 'Chest',
    'back': 'Back',
    'pull': 'Back',
    'shoulder': 'Shoulders',
    'shoulders': 'Shoulders',
    'arms': 'Arms',
    'biceps': 'Arms',
    'triceps': 'Arms',
    'legs': 'Legs',
    'leg': 'Legs',
    'glutes': 'Glutes',
    'core': 'Core',
    'abs': 'Core',
    'full': 'Full body',
    'upper': 'Chest',
    'lower': 'Legs',
  };

  static const _heavy = {
    'heavy',
    'hard',
    'intense',
    'vigorous',
    'brutal',
    'max',
  };
  static const _low = {
    'light',
    'easy',
    'low',
    'recovery',
    'mobility',
    'stretch',
  };
  static const _standard = {'moderate', 'normal', 'standard', 'medium'};

  static ParsedWorkout? parse(String input) {
    var text = input.trim().toLowerCase();
    final forced = text.startsWith('/workout');
    if (forced) text = text.replaceFirst('/workout', '').trim();

    final words = text
        .split(RegExp(r'[^a-z]+'))
        .where((w) => w.isNotEmpty)
        .toSet();
    final minutes = _minutes(text);

    final hasHeavy = words.any(_heavy.contains);
    final hasLow = words.any(_low.contains);
    final hasStandard = words.any(_standard.contains);
    final hasIntensity = hasHeavy || hasLow || hasStandard;

    final muscles = {
      for (final w in words)
        if (_muscleWords.containsKey(w)) _muscleWords[w]!,
    }.toList();
    final isCardio = words.any(_cardioWords.contains);
    final hasActivity =
        isCardio ||
        muscles.isNotEmpty ||
        words.any(_strong.contains) ||
        words.contains('day') && muscles.isNotEmpty;

    final looksLikeWorkout =
        forced ||
        (hasActivity &&
            (minutes != null || hasIntensity || words.any(_strong.contains)));
    if (!looksLikeWorkout) return null;

    final catalogName = kExerciseCatalog
        .where((e) => e.isCardio && text.contains(e.name.toLowerCase()))
        .map((e) => e.name)
        .firstOrNull;

    return ParsedWorkout(
      kind: isCardio ? WorkoutKind.cardio : WorkoutKind.strength,
      intensity: hasHeavy
          ? WorkoutIntensity.heavy
          : hasLow
          ? WorkoutIntensity.low
          : WorkoutIntensity.standard,
      minutes: minutes ?? (isCardio ? 30 : 45),
      muscles: isCardio ? const [] : muscles,
      name: catalogName,
    );
  }

  static int? _minutes(String text) {
    final m = _duration.firstMatch(text);
    if (m == null) return null;
    final value = double.parse(m.group(1)!);
    final unit = m.group(2)!;
    final mins = unit.startsWith('h') ? value * 60 : value;
    if (mins <= 0 || mins > 600) return null;
    return mins.round();
  }
}
