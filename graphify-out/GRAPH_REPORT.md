# Graph Report - fitme  (2026-12-03)

## Corpus Check
- 141 files · ~168,767 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 2376 nodes · 3240 edges · 48 communities detected
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 10 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- [[_COMMUNITY_Community 0|Community 0]]
- [[_COMMUNITY_Community 1|Community 1]]
- [[_COMMUNITY_Community 2|Community 2]]
- [[_COMMUNITY_Community 3|Community 3]]
- [[_COMMUNITY_Community 4|Community 4]]
- [[_COMMUNITY_Community 5|Community 5]]
- [[_COMMUNITY_Community 6|Community 6]]
- [[_COMMUNITY_Community 7|Community 7]]
- [[_COMMUNITY_Community 8|Community 8]]
- [[_COMMUNITY_Community 9|Community 9]]
- [[_COMMUNITY_Community 10|Community 10]]
- [[_COMMUNITY_Community 11|Community 11]]
- [[_COMMUNITY_Community 12|Community 12]]
- [[_COMMUNITY_Community 13|Community 13]]
- [[_COMMUNITY_Community 14|Community 14]]
- [[_COMMUNITY_Community 15|Community 15]]
- [[_COMMUNITY_Community 16|Community 16]]
- [[_COMMUNITY_Community 17|Community 17]]
- [[_COMMUNITY_Community 18|Community 18]]
- [[_COMMUNITY_Community 19|Community 19]]
- [[_COMMUNITY_Community 20|Community 20]]
- [[_COMMUNITY_Community 21|Community 21]]
- [[_COMMUNITY_Community 22|Community 22]]
- [[_COMMUNITY_Community 23|Community 23]]
- [[_COMMUNITY_Community 24|Community 24]]
- [[_COMMUNITY_Community 25|Community 25]]
- [[_COMMUNITY_Community 26|Community 26]]
- [[_COMMUNITY_Community 27|Community 27]]
- [[_COMMUNITY_Community 28|Community 28]]
- [[_COMMUNITY_Community 29|Community 29]]
- [[_COMMUNITY_Community 30|Community 30]]
- [[_COMMUNITY_Community 31|Community 31]]
- [[_COMMUNITY_Community 32|Community 32]]
- [[_COMMUNITY_Community 33|Community 33]]
- [[_COMMUNITY_Community 34|Community 34]]
- [[_COMMUNITY_Community 35|Community 35]]
- [[_COMMUNITY_Community 36|Community 36]]
- [[_COMMUNITY_Community 37|Community 37]]
- [[_COMMUNITY_Community 38|Community 38]]
- [[_COMMUNITY_Community 39|Community 39]]
- [[_COMMUNITY_Community 40|Community 40]]
- [[_COMMUNITY_Community 41|Community 41]]
- [[_COMMUNITY_Community 42|Community 42]]
- [[_COMMUNITY_Community 43|Community 43]]
- [[_COMMUNITY_Community 44|Community 44]]
- [[_COMMUNITY_Community 45|Community 45]]
- [[_COMMUNITY_Community 46|Community 46]]
- [[_COMMUNITY_Community 48|Community 48]]

## God Nodes (most connected - your core abstractions)
1. `package:flutter_riverpod/flutter_riverpod.dart` - 63 edges
2. `package:flutter/material.dart` - 57 edges
3. `package:fitme/core/theme/app_theme.dart` - 45 edges
4. `package:fitme/features/nutrition/models/food_item.dart` - 45 edges
5. `package:flutter/services.dart` - 33 edges
6. `package:fitme/core/widgets/grouped.dart` - 30 edges
7. `../../../core/theme/app_theme.dart` - 29 edges
8. `package:flutter/foundation.dart` - 26 edges
9. `package:fitme/features/dashboard/providers/user_provider.dart` - 24 edges
10. `package:fitme/core/theme/managers/theme_manager.dart` - 23 edges

## Surprising Connections (you probably didn't know these)
- `RegisterPlugins()` --calls--> `OnCreate()`  [INFERRED]
  windows\flutter\generated_plugin_registrant.cc → D:\fitme\windows\runner\flutter_window.cpp
- `fl_register_plugins()` --calls--> `my_application_activate()`  [INFERRED]
  linux\flutter\generated_plugin_registrant.cc → D:\fitme\linux\runner\my_application.cc
- `main()` --calls--> `my_application_new()`  [INFERRED]
  D:\fitme\linux\runner\main.cc → D:\fitme\linux\runner\my_application.cc
- `OnCreate()` --calls--> `GetClientArea()`  [INFERRED]
  D:\fitme\windows\runner\flutter_window.cpp → D:\fitme\windows\runner\win32_window.cpp
- `OnCreate()` --calls--> `SetChildContent()`  [INFERRED]
  D:\fitme\windows\runner\flutter_window.cpp → D:\fitme\windows\runner\win32_window.cpp

## Communities

### Community 0 - "Community 0"
Cohesion: 0.01
Nodes (165): ../../../core/models/user_profile.dart, AuthResult, AuthService, _clearLocalStorage, _ensureUserDoc, _mapError, signOut, AuthSessionCleanupService (+157 more)

### Community 1 - "Community 1"
Cohesion: 0.01
Nodes (155): ../../../core/theme/app_theme.dart, AppTheme, ThemeData, addListener, getThemePreview, loadThemeFromJson, _notifyListeners, registerTheme (+147 more)

### Community 2 - "Community 2"
Cohesion: 0.02
Nodes (132): AuthNotifier, AuthService, build, _checkMigration, _invalidateUserData, _invalidateUserProviders, IsGuestNotifier, PendingMigrationNotifier (+124 more)

### Community 3 - "Community 3"
Cohesion: 0.02
Nodes (122): build, GestureDetector, Scaffold, SizedBox, _ThemePreviewCard, ThemeSelectorScreen, AiKeyRequiredView, AiKeyScreen (+114 more)

### Community 4 - "Community 4"
Cohesion: 0.02
Nodes (111): _acceptFood, _AiLockCard, Align, _appendMessagesStaggered, build, _buildSendButton, cancel, Center (+103 more)

### Community 5 - "Community 5"
Cohesion: 0.02
Nodes (92): AiUsageService, _consumeAuth, _consumeGuest, _getAuthRemaining, _getGuestRemaining, _monthStr, _today, _todayStr (+84 more)

### Community 6 - "Community 6"
Cohesion: 0.02
Nodes (95): ../../auth/providers/auth_provider.dart, consistency_engine.dart, BackupService, BackupStatus, _collectCollection, restoreStreakData, ConsistencyEngine, FitPointsService (+87 more)

### Community 7 - "Community 7"
Cohesion: 0.02
Nodes (99): barcode_scanner_screen.dart, custom_meal_form.dart, build, Container, _EmptyFavourites, FavoritesScreen, _FavTile, push (+91 more)

### Community 8 - "Community 8"
Cohesion: 0.03
Nodes (84): custom_meal_ingredient.dart, ActiveDayEvaluator, AdherenceEvaluator, Challenge, ChallengeProgress, ConsistencyMetrics, ConsistencySnapshot, copyWith (+76 more)

### Community 9 - "Community 9"
Cohesion: 0.02
Nodes (88): build, _buildMiniBar, _buildSmallWheel, Center, ClipRect, Column, CustomScrollView, DashboardHeaderDelegate (+80 more)

### Community 10 - "Community 10"
Cohesion: 0.02
Nodes (82): _addCylinder, Align, AnimatedContainer, build, _buildNextLevelInfo, _calculateLevel, Column, Container (+74 more)

### Community 11 - "Community 11"
Cohesion: 0.03
Nodes (77): AiLockCard, Align, build, Center, ChatMessage, _cleanupOldHistory, CommandButtonRow, CommandPill (+69 more)

### Community 12 - "Community 12"
Cohesion: 0.03
Nodes (73): _AccountCard, _activityLabel, _appUseLabel, BorderSide, build, _capitalize, Center, _check (+65 more)

### Community 13 - "Community 13"
Cohesion: 0.03
Nodes (70): ../../../core/widgets/oil_level_selector.dart, build, Column, Container, _DetailRing, FoodDetailsScreen, _FoodDetailsScreenState, initState (+62 more)

### Community 14 - "Community 14"
Cohesion: 0.03
Nodes (70): _AdjustChip, _AdjustStat, build, Center, Column, Container, DayMacros, Divider (+62 more)

### Community 15 - "Community 15"
Cohesion: 0.03
Nodes (66): AppTextStyles, FitMeDefaultTheme, ThemeData, toThemeData, build, Column, dispose, GestureDetector (+58 more)

### Community 16 - "Community 16"
Cohesion: 0.03
Nodes (68): _addFromSearch, _adjust, build, _CircleBtn, Column, _confirm, Container, CustomMealFormScreen (+60 more)

### Community 17 - "Community 17"
Cohesion: 0.04
Nodes (56): AppShell, _AppShellState, build, GestureDetector, _NavItem, Scaffold, SizedBox, build (+48 more)

### Community 18 - "Community 18"
Cohesion: 0.03
Nodes (58): ../../../core/widgets/goal_pace_slider.dart, _back, build, _canProceed, dispose, Expanded, _GenderChip, GestureDetector (+50 more)

### Community 19 - "Community 19"
Cohesion: 0.04
Nodes (54): _AbuseCheckResult, Challenge, ChallengeCreateResult, ChallengePayout, ChallengeService, _checkOpponentAbuse, createChallenge, _detectWinTrading (+46 more)

### Community 20 - "Community 20"
Cohesion: 0.04
Nodes (53): RecipesNotifier, RecipeTagFilterNotifier, setTag, build, Column, Icon, _inferMealType, _MacroChip (+45 more)

### Community 21 - "Community 21"
Cohesion: 0.04
Nodes (50): _BigStat, build, Center, Column, Container, _DetailedStats, Divider, _empty (+42 more)

### Community 22 - "Community 22"
Cohesion: 0.05
Nodes (42): ../../../core/models/exercise.dart, ../../../core/models/workout.dart, copyWith, _today, Workout, _dateFor, _today, _updateExercisePR (+34 more)

### Community 23 - "Community 23"
Cohesion: 0.06
Nodes (31): ../../auth/screens/login_screen.dart, build, _buildLoginTile, _buildUserCard, Center, _ComingSoonBadge, Container, Expanded (+23 more)

### Community 24 - "Community 24"
Cohesion: 0.14
Nodes (24): RegisterPlugins(), FlutterWindow(), MessageHandler(), OnCreate(), OnDestroy(), Create(), Destroy(), EnableFullDpiSupportIfAvailable() (+16 more)

### Community 25 - "Community 25"
Cohesion: 0.06
Nodes (28): HealthConnectNotifier, HealthSyncService, build, Column, _ComingSoonTile, Container, _divider, _fmt (+20 more)

### Community 26 - "Community 26"
Cohesion: 0.08
Nodes (24): Color, colorFromJson, fromJson, ThemeAnimations, ThemeCharts, ThemeColors, ThemeConfig, ThemeElevation (+16 more)

### Community 27 - "Community 27"
Cohesion: 0.12
Nodes (16): build, Column, displayName, ExcludeSemantics, formatCount, GroupHeader, GroupRow, IconTile (+8 more)

### Community 28 - "Community 28"
Cohesion: 0.19
Nodes (11): fl_register_plugins(), main(), first_frame_cb(), my_application_activate(), my_application_class_init(), my_application_dispose(), my_application_init(), my_application_local_command_line() (+3 more)

### Community 29 - "Community 29"
Cohesion: 0.14
Nodes (13): copyWith, fromOnboarding, paceDelta, paceLabel, UserProfile, weeklyChangeKg, copyWith, fromOnboarding (+5 more)

### Community 30 - "Community 30"
Cohesion: 0.22
Nodes (2): FlutterAppDelegate, AppDelegate

### Community 31 - "Community 31"
Cohesion: 0.36
Nodes (8): atwater_ok(), clean(), keys_for(), main(), Builds assets/indian_foods.json from the Indian Nutrient Databank (INDB).  Sou, Potato parantha/paratha' -> {'potato parantha', 'potato paratha'}.     A slash, Full lower-case names an item is known by: the English name and each     bracke, _variants()

### Community 32 - "Community 32"
Cohesion: 0.36
Nodes (7): foreground_svg(), icon_svg(), inner(), mark_svg(), Generates the FitMe mark: a lowercase f whose crossbar is a dumbbell.  The f i, App icon: white mark on FitMe orange., Android adaptive-icon foreground: white mark on transparent, sized to     sit i

### Community 33 - "Community 33"
Cohesion: 0.43
Nodes (6): buildNextSet, copyWith, _defaultRestSeconds, Exercise, ExerciseSet, withUpdatedPR

### Community 34 - "Community 34"
Cohesion: 0.39
Nodes (4): wWinMain(), CreateAndAttachConsole(), GetCommandLineArguments(), Utf8FromUtf16()

### Community 35 - "Community 35"
Cohesion: 0.29
Nodes (2): RunnerTests, XCTestCase

### Community 36 - "Community 36"
Cohesion: 0.29
Nodes (6): _int, PlanDay, PlanExercise, PlanRequest, _str, WorkoutPlan

### Community 37 - "Community 37"
Cohesion: 0.29
Nodes (3): RegisterGeneratedPlugins(), NSWindow, MainFlutterWindow

### Community 38 - "Community 38"
Cohesion: 0.4
Nodes (5): main(), Writes Android resources for the home-screen widget and app shortcuts.  Run fr, Rounded rectangle as a vector-drawable path., rrect(), write()

### Community 39 - "Community 39"
Cohesion: 0.5
Nodes (3): handle_new_rx_page(), __lldb_init_module(), Intercept NOTIFY_DEBUGGER_ABOUT_RX_PAGES and touch the pages.

### Community 40 - "Community 40"
Cohesion: 0.6
Nodes (4): dart_str(), main(), num(), Generates lib/features/recipes/data/recipes_data.dart.  Each ingredient names a

### Community 41 - "Community 41"
Cohesion: 0.67
Nodes (1): FitMeWidgetProvider

### Community 42 - "Community 42"
Cohesion: 0.67
Nodes (1): MainActivity

### Community 43 - "Community 43"
Cohesion: 0.67
Nodes (1): Builds brand-board.html (3x3 FitMe identity overview) from the mark in build_mar

### Community 44 - "Community 44"
Cohesion: 0.67
Nodes (2): GeneratedPluginRegistrant, -registerWithRegistry

### Community 45 - "Community 45"
Cohesion: 0.67
Nodes (1): Builds assets/gym_foods.json from USDA FoodData Central (SR Legacy).  Source:

### Community 46 - "Community 46"
Cohesion: 1.0
Nodes (1): CatalogExercise

### Community 48 - "Community 48"
Cohesion: 1.0
Nodes (1): ThemeMigrationGuide

## Knowledge Gaps
- **1916 isolated node(s):** `Writes Android resources for the home-screen widget and app shortcuts.  Run fr`, `Rounded rectangle as a vector-drawable path.`, `Builds brand-board.html (3x3 FitMe identity overview) from the mark in build_mar`, `Generates the FitMe mark: a lowercase f whose crossbar is a dumbbell.  The f i`, `App icon: white mark on FitMe orange.` (+1911 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **Thin community `Community 30`** (9 nodes): `AppDelegate.swift`, `AppDelegate.swift`, `FlutterAppDelegate`, `AppDelegate.swift`, `AppDelegate.swift`, `AppDelegate`, `.application()`, `.applicationShouldTerminateAfterLastWindowClosed()`, `.applicationSupportsSecureRestorableState()`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 35`** (7 nodes): `RunnerTests.swift`, `RunnerTests.swift`, `RunnerTests.swift`, `RunnerTests.swift`, `RunnerTests`, `.testExample()`, `XCTestCase`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 41`** (3 nodes): `FitMeWidgetProvider.kt`, `FitMeWidgetProvider`, `.onUpdate()`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 42`** (3 nodes): `MainActivity.kt`, `MainActivity.kt`, `MainActivity`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 43`** (3 nodes): `mark()`, `Builds brand-board.html (3x3 FitMe identity overview) from the mark in build_mar`, `build_board.py`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 44`** (3 nodes): `GeneratedPluginRegistrant.m`, `GeneratedPluginRegistrant`, `-registerWithRegistry`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 45`** (3 nodes): `main()`, `build_gym_foods.py`, `Builds assets/gym_foods.json from USDA FoodData Central (SR Legacy).  Source:`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 46`** (2 nodes): `CatalogExercise`, `exercise_catalog.dart`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 48`** (2 nodes): `ThemeMigrationGuide`, `MIGRATION_GUIDE.dart`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `package:flutter/material.dart` connect `Community 1` to `Community 0`, `Community 2`, `Community 3`, `Community 4`, `Community 5`, `Community 6`, `Community 7`, `Community 8`, `Community 9`, `Community 10`, `Community 11`, `Community 12`, `Community 13`, `Community 14`, `Community 15`, `Community 16`, `Community 17`, `Community 18`, `Community 20`, `Community 21`, `Community 23`, `Community 25`, `Community 26`, `Community 27`?**
  _High betweenness centrality (0.160) - this node is a cross-community bridge._
- **Why does `package:flutter_riverpod/flutter_riverpod.dart` connect `Community 5` to `Community 0`, `Community 1`, `Community 2`, `Community 3`, `Community 4`, `Community 6`, `Community 7`, `Community 8`, `Community 9`, `Community 10`, `Community 11`, `Community 12`, `Community 13`, `Community 14`, `Community 16`, `Community 17`, `Community 18`, `Community 20`, `Community 21`, `Community 22`, `Community 23`, `Community 25`?**
  _High betweenness centrality (0.124) - this node is a cross-community bridge._
- **Why does `package:fitme/core/theme/app_theme.dart` connect `Community 3` to `Community 0`, `Community 1`, `Community 2`, `Community 4`, `Community 5`, `Community 6`, `Community 7`, `Community 8`, `Community 9`, `Community 10`, `Community 11`, `Community 12`, `Community 13`, `Community 14`, `Community 15`, `Community 16`, `Community 17`, `Community 18`, `Community 20`, `Community 21`, `Community 23`, `Community 25`, `Community 27`?**
  _High betweenness centrality (0.104) - this node is a cross-community bridge._
- **What connects `Writes Android resources for the home-screen widget and app shortcuts.  Run fr`, `Rounded rectangle as a vector-drawable path.`, `Builds brand-board.html (3x3 FitMe identity overview) from the mark in build_mar` to the rest of the system?**
  _1916 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Community 0` be split into smaller, more focused modules?**
  _Cohesion score 0.01 - nodes in this community are weakly interconnected._
- **Should `Community 1` be split into smaller, more focused modules?**
  _Cohesion score 0.01 - nodes in this community are weakly interconnected._
- **Should `Community 2` be split into smaller, more focused modules?**
  _Cohesion score 0.02 - nodes in this community are weakly interconnected._