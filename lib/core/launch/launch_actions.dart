import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:quick_actions/quick_actions.dart';

import 'package:fitme/core/launch/home_widget_sync.dart';
import 'package:fitme/features/app_shell.dart';
import 'package:fitme/features/home/home_mode.dart';
import 'package:fitme/features/notifications/notification_service.dart';
import 'package:fitme/features/search/search_chat_screen.dart';
import 'package:fitme/features/workout/widgets/quick_workout_sheet.dart';

/// Ways into the app from outside it: long-press shortcuts and the widget.
enum LaunchAction {
  scan('Scan food', 'ic_shortcut_scan'),
  chat('Chat log', 'ic_shortcut_chat'),
  workout('Log workout', 'ic_shortcut_workout'),
  search('Search food', 'ic_shortcut_search'),
  home('Home', null);

  final String title;
  final String? androidIcon;
  const LaunchAction(this.title, this.androidIcon);

  /// "scan" or fitme://scan → [LaunchAction.scan]. Unknown → null.
  static LaunchAction? parse(String? value) {
    if (value == null || value.isEmpty) return null;
    final key = value.startsWith('fitme://') ? Uri.parse(value).host : value;
    for (final a in values) {
      if (a.name == key) return a;
    }
    return null;
  }
}

/// Wraps the app shell: registers shortcuts, routes shortcut and widget
/// taps, and keeps the widget's numbers current.
class LaunchActionsListener extends ConsumerStatefulWidget {
  final Widget child;
  const LaunchActionsListener({super.key, required this.child});

  @override
  ConsumerState<LaunchActionsListener> createState() =>
      _LaunchActionsListenerState();
}

class _LaunchActionsListenerState extends ConsumerState<LaunchActionsListener>
    with WidgetsBindingObserver {
  StreamSubscription<Uri?>? _widgetTaps;
  bool _busy = false;

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _mobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_mobile) {
      const qa = QuickActions();
      qa.initialize((type) => _run(LaunchAction.parse(type)));
      qa.setShortcutItems([
        for (final a in LaunchAction.values)
          if (a != LaunchAction.home)
            ShortcutItem(
              type: a.name,
              localizedTitle: a.title,
              icon: a.androidIcon,
            ),
      ]);
    }
    if (_mobile) {
      // One evening reminder when little is logged; re-plan on every change.
      ref.listenManual<({bool enabled, int kcal})?>(logReminderStateProvider, (
        prev,
        next,
      ) {
        if (next != null && next != prev) {
          NotificationService.syncLogReminder(
            enabled: next.enabled,
            todayKcal: next.kcal,
          );
        }
      }, fireImmediately: true);
    }
    if (_android) {
      HomeWidget.initiallyLaunchedFromHomeWidget().then(
        (uri) => _run(LaunchAction.parse(uri?.toString())),
      );
      _widgetTaps = HomeWidget.widgetClicked.listen(
        (uri) => _run(LaunchAction.parse(uri?.toString())),
      );
      // Keep the widget's numbers current whenever today's logs change.
      ref.listenManual<WidgetSnapshot?>(widgetSnapshotProvider, (prev, next) {
        if (next != null && next != prev) HomeWidgetSync.push(next);
      }, fireImmediately: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetTaps?.cancel();
    super.dispose();
  }

  /// "Today" may have changed while the app was in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.invalidate(todayLogsProvider);
  }

  /// Runs after the current frame so the shell and navigator exist.
  void _run(LaunchAction? action) {
    if (action == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _busy) return;
      _busy = true;
      try {
        await _perform(action);
      } finally {
        _busy = false;
      }
    });
  }

  Future<void> _perform(LaunchAction action) async {
    Navigator.of(context).popUntil((r) => r.isFirst);
    final tabs = ref.read(shellTabProvider.notifier);
    switch (action) {
      case LaunchAction.home:
        tabs.set(ShellTab.home);
      case LaunchAction.scan:
        tabs.set(ShellTab.home);
        ref.read(homeModeProvider.notifier).set(HomeMode.diet);
        await AppShell.openScan(context, ref);
      case LaunchAction.chat:
        ref.read(searchChatModeProvider.notifier).set(SearchChatMode.chat);
        tabs.set(ShellTab.search);
      case LaunchAction.search:
        ref.read(searchChatModeProvider.notifier).set(SearchChatMode.search);
        tabs.set(ShellTab.search);
      case LaunchAction.workout:
        tabs.set(ShellTab.home);
        ref.read(homeModeProvider.notifier).set(HomeMode.workout);
        await QuickWorkoutSheet.show(context);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
