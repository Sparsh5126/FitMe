import 'dart:developer' as dev;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show LicenseRegistry, LicenseEntryWithLineBreaks, kIsWeb;
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/launch/launch_actions.dart';
import 'package:fitme/features/notifications/notification_service.dart';
import 'package:fitme/core/theme/managers/theme_manager.dart';
import 'package:fitme/core/theme/providers/theme_provider.dart';
import 'package:fitme/features/app_shell.dart';
import 'package:fitme/features/onboarding/onboarding_screen.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'dart:convert';
import 'package:fitme/core/theme/models/theme_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitme/core/ai/ai_key_service.dart';
import 'package:fitme/core/storage/legacy_data_import.dart';
import 'package:fitme/features/rebalancer/services/rebalancer_service.dart';
import 'package:fitme/core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inter ships inside the app (assets/fonts); never download fonts at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Inter'], license);
    yield const LicenseEntryWithLineBreaks(
      ['Indian Nutrient Databank (INDB)'],
      'Indian dish nutrition values are from the Indian Nutrient Databank '
      '(INDB): Vijayakumar A, Dubasi HB, Awasthi A, Jaacks LM. Development of '
      'an Indian Food Composition Database. Current Developments in '
      'Nutrition, 2024. doi:10.1016/j.cdnut.2024.103790. Published open '
      'access under a Creative Commons Attribution (CC BY) license. Entries '
      'were filtered for internal consistency; values were not modified.',
    );
  });

  // All data is on-device. Import anything left from the old guest mode, and
  // load the user's AI key into memory so AI calls never wait on the keystore.
  await LegacyDataImport.runOnce();
  await AiKeyService.load();
  await UsdaKeyService.load();
  if (!kIsWeb) {
    try {
      await NotificationService.init();
    } catch (e) {
      dev.log('[Main] Notifications unavailable: $e', name: 'App');
    }
  }

  // Load custom and saved theme preferences
  try {
    final prefs = await SharedPreferences.getInstance();
    
    // 1. First, load and register all custom registered themes from disk
    final customThemeStrings = prefs.getStringList('custom_registered_themes') ?? [];
    for (final themeStr in customThemeStrings) {
      try {
        final json = jsonDecode(themeStr) as Map<String, dynamic>;
        final theme = ThemeConfig.fromJson(json);
        ThemeManager.instance.registerTheme(theme);
        dev.log('[Main] Registered saved custom theme: ${theme.id}', name: 'App');
      } catch (e) {
        dev.log('[Main] Failed to parse saved custom theme: $e', name: 'App');
      }
    }

    // 2. Then apply the saved choice. No choice, "system", or the retired
    //    dark default all mean: follow the phone's light/dark setting.
    final savedThemeId = prefs.getString('selected_theme_id');
    final followSystem = savedThemeId == null ||
        savedThemeId == ThemeManager.systemId ||
        savedThemeId == 'fitme-default-amoled';
    if (followSystem) {
      ThemeManager.instance.followSystem = true;
      ThemeManager.instance.applySystemBrightness(
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
      );
    } else {
      ThemeManager.instance.switchTheme(savedThemeId);
    }
    dev.log('[Main] Theme: ${ThemeManager.instance.activeTheme.id}', name: 'App');
  } catch (e) {
    dev.log('[Main] Failed to load theme settings: $e', name: 'App');
  }

  runApp(const ProviderScope(child: FitMeApp()));
}

class FitMeApp extends ConsumerStatefulWidget {
  const FitMeApp({super.key});

  @override
  ConsumerState<FitMeApp> createState() => _FitMeAppState();
}

class _FitMeAppState extends ConsumerState<FitMeApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Follow the phone switching between light and dark.
  @override
  void didChangePlatformBrightness() {
    ref.read(activeThemeIdProvider.notifier).syncSystem(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeId = ref.watch(activeThemeIdProvider);
    final theme = ThemeManager.instance.themeData;
    return MaterialApp(
      key: ValueKey(themeId), // Forces complete widget tree rebuild on theme change
      title: 'FitMe',
      debugShowCheckedModeBanner: false,
      theme: theme,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: theme.appBarTheme.systemOverlayStyle ?? SystemUiOverlayStyle.dark,
        child: child!,
      ),
      home: const ProfileGate(),
    );
  }
}

/// Listens to [userProfileProvider] to ensure the user has completed onboarding.
/// If the profile is missing or incomplete (age == 0), routes to OnboardingScreen.
class ProfileGate extends ConsumerWidget {
  const ProfileGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);

    return profileAsync.when(
      loading: () => const _SplashScreen(),
      error: (e, _) {
        dev.log('[ProfileGate] Error loading profile: $e', name: 'Nav');
        return const OnboardingScreen(); // Fail-safe: start fresh
      },
      data: (profile) {
        // If profile doesn't exist or age is 0, onboarding is required.
        if (profile == null || profile.age == 0) {
          dev.log(
            '[ProfileGate] Profile incomplete — routing to Onboarding',
            name: 'Nav',
          );
          return const PopScope(canPop: false, child: OnboardingScreen());
        }

        dev.log(
          '[ProfileGate] Profile complete — entering AppShell',
          name: 'Nav',
        );

        // Run rebalancer on startup if due
        RebalancerService.runIfDue();

        // Shortcuts and the home-screen widget route into the shell from here.
        return const ShellBackHandler(
          child: LaunchActionsListener(child: AppShell()),
        );
      },
    );
  }
}

/// Shown while the local profile loads on cold start.
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final theme = ThemeManager.instance.activeTheme;
    return Scaffold(
      backgroundColor: theme.colors.backgroundPrimary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'FitMe',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: TypeScale.display,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            SizedBox(height: Space.s24),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
