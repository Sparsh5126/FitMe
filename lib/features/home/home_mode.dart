import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/storage/local_store.dart';

/// Which side of the app the FitMe slider is on. The center nav button and
/// the search/chat page use this to decide between food and workouts.
enum HomeMode { diet, workout }

class HomeModeNotifier extends Notifier<HomeMode> {
  @override
  HomeMode build() => HomeMode.diet;

  void set(HomeMode mode) => state = mode;
}

final homeModeProvider = NotifierProvider<HomeModeNotifier, HomeMode>(
  HomeModeNotifier.new,
);

/// Dates (yyyy-MM-dd) that have at least one entry, for calendar dots.
final loggedDatesProvider = StreamProvider.family<Set<String>, HomeMode>((
  ref,
  mode,
) {
  final collection = mode == HomeMode.diet
      ? StoreKeys.logs
      : StoreKeys.workouts;
  return LocalStore.watch(collection).map(
    (rows) => rows
        .where(
          (r) =>
              mode == HomeMode.workout ||
              (r['name'] as String? ?? '').toLowerCase() != 'water',
        )
        .map((r) => r['dateString'] as String? ?? '')
        .where((d) => d.isNotEmpty)
        .toSet(),
  );
});
