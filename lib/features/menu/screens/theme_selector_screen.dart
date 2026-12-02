import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/managers/theme_manager.dart';
import 'package:fitme/core/theme/providers/theme_provider.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

class ThemeSelectorScreen extends ConsumerWidget {
  const ThemeSelectorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the provider so the UI updates when the theme changes.
    final activeThemeId = ref.watch(activeThemeIdProvider);
    final availableThemes = ref.watch(availableThemesProvider);
    final followSystem = ThemeManager.instance.followSystem;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Appearance')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          top: Space.s16,
          bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
        ),
        children: [
          // Automatic: follow the phone's light/dark setting.
          InsetGroup(
            children: [
              GroupRow(
                leading: Icon(
                  Icons.brightness_auto_outlined,
                  color: AppTheme.textSecondary,
                ),
                title: 'Automatic',
                subtitle: 'Light by day, dark when your phone is dark',
                trailing: followSystem ? const _Check() : null,
                onTap: () => ref
                    .read(activeThemeIdProvider.notifier)
                    .followSystem(MediaQuery.platformBrightnessOf(context)),
              ),
            ],
          ),

          // Themes list
          const GroupHeader('Themes'),
          InsetGroup(
            separatorIndent: Space.s16 + 24 + Space.s12,
            children: [
              for (final metadata in availableThemes)
                GroupRow(
                  leading: _Swatch(color: metadata.accentColor),
                  title: metadata.name,
                  subtitle: metadata.description,
                  trailing: !followSystem && metadata.id == activeThemeId
                      ? const _Check()
                      : null,
                  onTap: () => ref
                      .read(activeThemeIdProvider.notifier)
                      .switchTheme(metadata.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check();

  @override
  Widget build(BuildContext context) => Icon(
    Icons.check_rounded,
    color: AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent,
    size: 22,
  );
}

class _Swatch extends StatelessWidget {
  final Color color;
  const _Swatch({required this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: AppTheme.border, width: 0.5),
    ),
  );
}
