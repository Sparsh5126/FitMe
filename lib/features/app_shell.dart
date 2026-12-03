import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/theme/managers/theme_manager.dart';
import 'package:fitme/features/home/home_mode.dart';
import 'package:fitme/features/insights/screens/insights_screen.dart';
import 'package:fitme/features/menu/screens/menu_screen.dart';
import 'package:fitme/features/nutrition/screens/home_screen.dart';
import 'package:fitme/features/profile/screens/profile_screen.dart';
import 'package:fitme/features/scan/scan_screen.dart';
import 'package:fitme/features/search/search_chat_screen.dart';
import 'package:fitme/features/workout/widgets/quick_workout_sheet.dart';
import 'package:fitme/core/theme/app_theme.dart';

/// Bottom-nav tabs, in display order.
enum ShellTab { menu, insights, home, search, profile }

class ShellTabNotifier extends Notifier<ShellTab> {
  @override
  ShellTab build() => ShellTab.home;
  void set(ShellTab tab) => state = tab;
}

final shellTabProvider = NotifierProvider<ShellTabNotifier, ShellTab>(
  ShellTabNotifier.new,
);

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  static const _screens = [
    MenuScreen(),
    InsightsScreen(),
    HomeScreen(),
    SearchChatScreen(),
    ProfileScreen(),
  ];

  /// Center button: go home; on home, scan food (diet) or log a workout.
  Future<void> _onCenter(BuildContext context, WidgetRef ref) async {
    HapticFeedback.lightImpact();
    final tabs = ref.read(shellTabProvider.notifier);
    if (ref.read(shellTabProvider) != ShellTab.home) {
      tabs.set(ShellTab.home);
      return;
    }
    if (ref.read(homeModeProvider) == HomeMode.workout) {
      await QuickWorkoutSheet.show(context);
      return;
    }
    await openScan(context, ref);
  }

  /// Opens the food scanner; its exit can hand off to search or chat.
  /// Shared by the Scan button, app shortcuts and the home-screen widget.
  static Future<void> openScan(BuildContext context, WidgetRef ref) async {
    final exit = await ScanScreen.open(context);
    if (exit == null) return;
    ref
        .read(searchChatModeProvider.notifier)
        .set(
          exit == ScanExit.chat ? SearchChatMode.chat : SearchChatMode.search,
        );
    ref.read(shellTabProvider.notifier).set(ShellTab.search);
  }

  /// Search/chat button: first press opens search, the next press toggles.
  void _onSearch(WidgetRef ref) {
    final tabs = ref.read(shellTabProvider.notifier);
    if (ref.read(shellTabProvider) == ShellTab.search) {
      ref.read(searchChatModeProvider.notifier).toggle();
    } else {
      ref.read(searchChatModeProvider.notifier).set(SearchChatMode.search);
      tabs.set(ShellTab.search);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ThemeManager.instance.activeTheme;
    final tab = ref.watch(shellTabProvider);
    final mode = ref.watch(homeModeProvider);
    final searchMode = ref.watch(searchChatModeProvider);
    final onHome = tab == ShellTab.home;
    final highContrast = MediaQuery.highContrastOf(context);

    final centerIcon = !onHome
        ? Icons.home_rounded
        : mode == HomeMode.workout
        ? Icons.add_rounded
        : Icons.photo_camera_rounded;
    final centerLabel = !onHome
        ? 'Home'
        : mode == HomeMode.workout
        ? 'Log'
        : 'Scan';

    return Scaffold(
      backgroundColor: theme.colors.backgroundPrimary,
      body: Stack(
        children: [
          IndexedStack(index: tab.index, children: _screens),
          // Scroll edge effect: content fades out where it meets the bar.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: MediaQuery.paddingOf(context).bottom + Space.s32,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      theme.colors.backgroundPrimary.withValues(alpha: 0),
                      theme.colors.backgroundPrimary.withValues(alpha: 0.9),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      // Floating frosted capsule; tab content scrolls underneath it.
      extendBody: true,
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: Space.s8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.s16, 0, Space.s16, Space.s4),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.pill),
              boxShadow: [
                BoxShadow(
                  color: FixedColors.shadow.withValues(
                    alpha: AppTheme.isLight ? 0.10 : 0.45,
                  ),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.pill),
              child: BackdropFilter(
                // Glass: blur plus a mild saturation boost so content behind
                // stays lively. High contrast falls back to an opaque bar.
                filter: highContrast
                    ? ImageFilter.blur()
                    : ImageFilter.compose(
                        outer: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                        inner: const ColorFilter.matrix(_saturate14),
                      ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color:
                        (AppTheme.isLight
                                ? theme.colors.backgroundSecondary
                                : theme.colors.surfaceSecondary)
                            .withValues(alpha: highContrast ? 1 : 0.72),
                    borderRadius: BorderRadius.circular(Radii.pill),
                    border: Border.all(
                      color: highContrast
                          ? theme.colors.textSecondary
                          : AppTheme.border,
                      width: highContrast ? 1 : 0.5,
                    ),
                  ),
                  child: SizedBox(
                    height: 64,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: _NavItem(
                            icon: Icons.menu_rounded,
                            label: 'Menu',
                            isSelected: tab == ShellTab.menu,
                            onTap: () => ref
                                .read(shellTabProvider.notifier)
                                .set(ShellTab.menu),
                          ),
                        ),
                        Expanded(
                          child: _NavItem(
                            icon: Icons.insights_rounded,
                            label: 'Insights',
                            isSelected: tab == ShellTab.insights,
                            onTap: () => ref
                                .read(shellTabProvider.notifier)
                                .set(ShellTab.insights),
                          ),
                        ),
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: centerLabel,
                            child: GestureDetector(
                              onTap: () => _onCenter(context, ref),
                              behavior: HitTestBehavior.opaque,
                              child: Center(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOutCubic,
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: onHome
                                        ? AppTheme.accent
                                        : theme.colors.surfaceSecondary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    centerIcon,
                                    color: onHome
                                        ? AppTheme.onAccent
                                        : theme.colors.textPrimary,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _NavItem(
                            icon:
                                tab == ShellTab.search &&
                                    searchMode == SearchChatMode.chat
                                ? Icons.chat_bubble_rounded
                                : Icons.search_rounded,
                            label: tab == ShellTab.search
                                ? (searchMode == SearchChatMode.chat
                                      ? 'Chat'
                                      : 'Search')
                                : 'Search',
                            isSelected: tab == ShellTab.search,
                            onTap: () => _onSearch(ref),
                          ),
                        ),
                        Expanded(
                          child: _NavItem(
                            icon: Icons.person_rounded,
                            label: 'Profile',
                            isSelected: tab == ShellTab.profile,
                            onTap: () => ref
                                .read(shellTabProvider.notifier)
                                .set(ShellTab.profile),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 1.4x saturation (luminance-preserving), applied before the glass blur.
const List<double> _saturate14 = [
  1.3151,
  -0.2861,
  -0.0290,
  0,
  0,
  -0.0849,
  1.1139,
  -0.0290,
  0,
  0,
  -0.0849,
  -0.2861,
  1.3710,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
];

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppTheme.accent : AppTheme.textSecondary;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: Space.s2),
            Text(
              label,
              style: AppTheme.text.navLabel.copyWith(
                color: color,
                fontSize: TypeScale.micro,
                fontWeight: FontWeights.medium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// System back for the shell, whose tabs are not routes: another tab goes
/// back to Home, the workout side goes back to diet, and Home leaves the app.
class ShellBackHandler extends ConsumerWidget {
  final Widget child;
  const ShellBackHandler({super.key, required this.child});

  /// What back should do from here, or null to let the system leave the app.
  static VoidCallback? backStep(WidgetRef ref) {
    if (ref.read(shellTabProvider) != ShellTab.home) {
      return () => ref.read(shellTabProvider.notifier).set(ShellTab.home);
    }
    if (ref.read(homeModeProvider) == HomeMode.workout) {
      return () => ref.read(homeModeProvider.notifier).set(HomeMode.diet);
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(shellTabProvider);
    final mode = ref.watch(homeModeProvider);
    final atRoot = tab == ShellTab.home && mode == HomeMode.diet;
    return PopScope(
      canPop: atRoot,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) backStep(ref)?.call();
      },
      child: child,
    );
  }
}
