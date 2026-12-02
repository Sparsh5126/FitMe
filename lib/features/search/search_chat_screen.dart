import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/theme/managers/theme_manager.dart';
import 'package:fitme/features/home/home_mode.dart';
import 'package:fitme/features/nutrition/widgets/log_sheet.dart';
import 'package:fitme/features/nutrition/widgets/smart_logger_sheet.dart';
import 'package:fitme/features/workout/widgets/exercise_search_panel.dart';
import 'package:fitme/core/theme/app_theme.dart';

/// Search (old Log button) or Chat (old Smart Logger). The nav button opens
/// Search on the first press and switches to Chat on the second.
enum SearchChatMode { search, chat }

class SearchChatModeNotifier extends Notifier<SearchChatMode> {
  @override
  SearchChatMode build() => SearchChatMode.search;

  void set(SearchChatMode mode) => state = mode;
  void toggle() => state = state == SearchChatMode.search
      ? SearchChatMode.chat
      : SearchChatMode.search;
}

final searchChatModeProvider =
    NotifierProvider<SearchChatModeNotifier, SearchChatMode>(
      SearchChatModeNotifier.new,
    );

/// Food or exercise search. Defaults to whichever side the home slider is on.
class _SearchTargetNotifier extends Notifier<HomeMode> {
  @override
  HomeMode build() => ref.watch(homeModeProvider);
  void set(HomeMode m) => state = m;
}

final _searchTargetProvider = NotifierProvider<_SearchTargetNotifier, HomeMode>(
  _SearchTargetNotifier.new,
);

class SearchChatScreen extends ConsumerWidget {
  const SearchChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ThemeManager.instance.activeTheme;
    final c = theme.colors;
    final mode = ref.watch(searchChatModeProvider);
    final target = ref.watch(_searchTargetProvider);

    return Scaffold(
      backgroundColor: c.backgroundPrimary,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.s16, Space.s8, Space.s16, Space.s8),
              child: Row(
                children: [
                  _Toggle(
                    labels: const ['Search', 'Chat'],
                    index: mode.index,
                    onChanged: (i) => ref
                        .read(searchChatModeProvider.notifier)
                        .set(SearchChatMode.values[i]),
                  ),
                  const Spacer(),
                  if (mode == SearchChatMode.search)
                    _Toggle(
                      labels: const ['Food', 'Exercise'],
                      index: target.index,
                      compact: true,
                      onChanged: (i) => ref
                          .read(_searchTargetProvider.notifier)
                          .set(HomeMode.values[i]),
                    ),
                ],
              ),
            ),
            Expanded(
              // Keep the search list and chat input clear of the floating tab bar.
              child: Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
                child: IndexedStack(
                index: mode.index,
                children: [
                  target == HomeMode.diet
                      ? const LogSheet(key: ValueKey('food'), embedded: true)
                      : const ExerciseSearchPanel(key: ValueKey('exercise')),
                  const SmartLoggerScreen(embedded: true),
                ],
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final bool compact;

  const _Toggle({
    required this.labels,
    required this.index,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = ThemeManager.instance.activeTheme.colors;
    return Container(
      padding: const EdgeInsets.all(Space.s4),
      decoration: BoxDecoration(
        color: c.surfaceSecondary,
        borderRadius: BorderRadius.circular(Radii.xl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++)
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(i);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 12 : 16,
                  vertical: compact ? 6 : 8,
                ),
                decoration: BoxDecoration(
                  color: i == index
                      ? (AppTheme.isLight ? c.surfacePrimary : c.surfaceElevated)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(Radii.lg),
                  boxShadow: i == index && AppTheme.isLight
                      ? [
                          BoxShadow(
                            color: FixedColors.shadow.withValues(alpha: 0.08),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    color: i == index ? c.textPrimary : c.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: compact ? 12 : 14,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
