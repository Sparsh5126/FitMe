/// A built-in list of common exercises for search suggestions.
/// User-added exercises are saved to the exercise library on first use.
class CatalogExercise {
  final String name;
  final String muscle;
  final bool isCardio;
  final bool isBodyweight;

  const CatalogExercise(
    this.name,
    this.muscle, {
    this.isCardio = false,
    this.isBodyweight = false,
  });

  /// Stable id used for the exercise library (so PRs accumulate per exercise).
  String get id =>
      'ex_${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
}

/// Muscle groups offered in the quick-log sheet.
const kMuscleGroups = [
  'Chest',
  'Back',
  'Shoulders',
  'Arms',
  'Legs',
  'Glutes',
  'Core',
  'Full body',
];

const kExerciseCatalog = <CatalogExercise>[
  // Chest
  CatalogExercise('Bench Press', 'Chest'),
  CatalogExercise('Incline Bench Press', 'Chest'),
  CatalogExercise('Dumbbell Bench Press', 'Chest'),
  CatalogExercise('Incline Dumbbell Press', 'Chest'),
  CatalogExercise('Chest Fly', 'Chest'),
  CatalogExercise('Cable Crossover', 'Chest'),
  CatalogExercise('Push-up', 'Chest', isBodyweight: true),
  CatalogExercise('Dips', 'Chest', isBodyweight: true),
  // Back
  CatalogExercise('Deadlift', 'Back'),
  CatalogExercise('Barbell Row', 'Back'),
  CatalogExercise('Dumbbell Row', 'Back'),
  CatalogExercise('Lat Pulldown', 'Back'),
  CatalogExercise('Seated Cable Row', 'Back'),
  CatalogExercise('Pull-up', 'Back', isBodyweight: true),
  CatalogExercise('Chin-up', 'Back', isBodyweight: true),
  CatalogExercise('T-Bar Row', 'Back'),
  // Shoulders
  CatalogExercise('Overhead Press', 'Shoulders'),
  CatalogExercise('Dumbbell Shoulder Press', 'Shoulders'),
  CatalogExercise('Lateral Raise', 'Shoulders'),
  CatalogExercise('Rear Delt Fly', 'Shoulders'),
  CatalogExercise('Face Pull', 'Shoulders'),
  CatalogExercise('Shrugs', 'Shoulders'),
  // Arms
  CatalogExercise('Barbell Curl', 'Arms'),
  CatalogExercise('Dumbbell Curl', 'Arms'),
  CatalogExercise('Hammer Curl', 'Arms'),
  CatalogExercise('Preacher Curl', 'Arms'),
  CatalogExercise('Tricep Pushdown', 'Arms'),
  CatalogExercise('Skull Crusher', 'Arms'),
  CatalogExercise('Overhead Tricep Extension', 'Arms'),
  CatalogExercise('Close-Grip Bench Press', 'Arms'),
  // Legs & glutes
  CatalogExercise('Squat', 'Legs'),
  CatalogExercise('Front Squat', 'Legs'),
  CatalogExercise('Leg Press', 'Legs'),
  CatalogExercise('Romanian Deadlift', 'Legs'),
  CatalogExercise('Lunges', 'Legs'),
  CatalogExercise('Bulgarian Split Squat', 'Legs'),
  CatalogExercise('Leg Extension', 'Legs'),
  CatalogExercise('Leg Curl', 'Legs'),
  CatalogExercise('Calf Raise', 'Legs'),
  CatalogExercise('Hip Thrust', 'Glutes'),
  CatalogExercise('Glute Bridge', 'Glutes', isBodyweight: true),
  // Core
  CatalogExercise('Plank', 'Core', isBodyweight: true),
  CatalogExercise('Crunches', 'Core', isBodyweight: true),
  CatalogExercise('Hanging Leg Raise', 'Core', isBodyweight: true),
  CatalogExercise('Cable Crunch', 'Core'),
  CatalogExercise('Russian Twist', 'Core', isBodyweight: true),
  // Cardio
  CatalogExercise('Running', 'Cardio', isCardio: true, isBodyweight: true),
  CatalogExercise('Treadmill', 'Cardio', isCardio: true, isBodyweight: true),
  CatalogExercise('Walking', 'Cardio', isCardio: true, isBodyweight: true),
  CatalogExercise('Cycling', 'Cardio', isCardio: true, isBodyweight: true),
  CatalogExercise(
    'Rowing Machine',
    'Cardio',
    isCardio: true,
    isBodyweight: true,
  ),
  CatalogExercise('Elliptical', 'Cardio', isCardio: true, isBodyweight: true),
  CatalogExercise(
    'Stair Climber',
    'Cardio',
    isCardio: true,
    isBodyweight: true,
  ),
  CatalogExercise('Swimming', 'Cardio', isCardio: true, isBodyweight: true),
  CatalogExercise('Jump Rope', 'Cardio', isCardio: true, isBodyweight: true),
  CatalogExercise('HIIT', 'Cardio', isCardio: true, isBodyweight: true),
];

List<CatalogExercise> searchCatalog(String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return kExerciseCatalog;
  return kExerciseCatalog
      .where(
        (e) =>
            e.name.toLowerCase().contains(q) ||
            e.muscle.toLowerCase().contains(q),
      )
      .toList();
}
