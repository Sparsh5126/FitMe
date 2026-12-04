import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/features/notifications/notification_service.dart';
import 'package:fitme/core/theme/managers/theme_manager.dart';
import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/core/ai/ai_key_screen.dart';
import 'package:fitme/core/ai/ai_key_service.dart';
import 'package:fitme/features/menu/screens/theme_selector_screen.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Settings')),
      body: profile == null
          ? Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
              ),
              children: [
                // ── Notifications ────────────────────
                const GroupHeader('Notifications'),
                InsetGroup(
                  separatorIndent: IconTile.separatorIndent,
                  children: [
                    _SettingsRow(
                      leading: Icons.wb_sunny_outlined,
                      tileColor: TileColors.orange,
                      title: 'Morning Reminder',
                      subtitle: 'Daily prompt to start logging at 8 AM',
                      trailing: Switch(
                        value: profile.morningReminderEnabled,
                        onChanged: (v) =>
                            _update(ref, profile, morningReminderEnabled: v),
                      ),
                    ),
                    _SettingsRow(
                      leading: Icons.edit_note_outlined,
                      tileColor: TileColors.blue,
                      title: 'Log Reminder',
                      subtitle: 'One nudge at 8 PM if 500 kcal or less is logged',
                      trailing: Switch(
                        value: profile.logReminderEnabled,
                        onChanged: (v) async {
                          if (v) await NotificationService.requestPermission();
                          await _update(ref, profile, logReminderEnabled: v);
                        },
                      ),
                    ),
                    _SettingsRow(
                      leading: Icons.local_fire_department_outlined,
                      tileColor: TileColors.red,
                      title: 'Streak Alerts',
                      subtitle: 'Notify when you hit streak milestones',
                      trailing: Switch(
                        value: profile.streakAlertsEnabled,
                        onChanged: (v) =>
                            _update(ref, profile, streakAlertsEnabled: v),
                      ),
                    ),
                    _SettingsRow(
                      leading: Icons.balance_outlined,
                      tileColor: TileColors.green,
                      title: 'Re-balancer Updates',
                      subtitle: 'Weekly goal adjustment summaries',
                      trailing: Switch(
                        value: profile.rebalancerUpdatesEnabled,
                        onChanged: (v) =>
                            _update(ref, profile, rebalancerUpdatesEnabled: v),
                      ),
                    ),
                  ],
                ),

                // ── AI ──────────────────────────────
                const GroupHeader('AI'),
                const InsetGroup(children: [_AiKeyRow()]),

                // ── Appearance ──────────────────────
                const GroupHeader('Appearance'),
                InsetGroup(
                  children: [
                    _SettingsRow(
                      leading: Icons.palette_outlined,
                      tileColor: TileColors.blue,
                      title: 'App Theme',
                      subtitle: 'Change Theme',
                      chevron: true,
                      trailing: Text(
                        ThemeManager.instance.activeTheme.name,
                        style: AppTheme.text.body.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ThemeSelectorScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Future<void> _update(
    WidgetRef ref,
    UserProfile profile, {
    bool? morningReminderEnabled,
    bool? streakAlertsEnabled,
    bool? rebalancerUpdatesEnabled,
    bool? logReminderEnabled,
  }) async {
    HapticFeedback.selectionClick();
    final updated = profile.copyWith(
      morningReminderEnabled: morningReminderEnabled,
      streakAlertsEnabled: streakAlertsEnabled,
      rebalancerUpdatesEnabled: rebalancerUpdatesEnabled,
      logReminderEnabled: logReminderEnabled,
    );
    await ProfileRepository.save(updated);
  }
}

class _AiKeyRow extends ConsumerWidget {
  const _AiKeyRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasKey = ref.watch(hasAiKeyProvider);
    final linkColor = AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent;
    return _SettingsRow(
      leading: Icons.key_outlined,
      tileColor: TileColors.indigo,
      title: 'Gemini API key',
      subtitle: 'Used for photo logging, AI search, analysis and plans',
      chevron: true,
      trailing: Text(
        hasKey ? 'Saved' : 'Add',
        style: AppTheme.text.body.copyWith(
          color: hasKey ? AppTheme.textSecondary : linkColor,
          fontWeight: hasKey ? FontWeights.regular : FontWeights.semibold,
        ),
      ),
      onTap: () => AiKeyScreen.open(context),
    );
  }
}

/// Grouped settings row whose subtitle may wrap onto two lines.
class _SettingsRow extends StatelessWidget {
  final IconData? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool chevron;
  final VoidCallback? onTap;

  final Color tileColor;

  const _SettingsRow({
    this.leading,
    this.tileColor = TileColors.gray,
    required this.title,
    this.subtitle,
    this.trailing,
    this.chevron = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s16,
          vertical: Space.s12,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              IconTile(leading!, tileColor),
              const SizedBox(width: Space.s12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppTheme.text.body.copyWith(
                      fontWeight: FontWeights.medium,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: Space.s2),
                    Text(
                      subtitle!,
                      style: AppTheme.text.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Space.s12),
              trailing!,
            ],
            if (chevron) ...[
              const SizedBox(width: Space.s4),
              Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.textDisabled,
                size: 20,
              ),
            ],
          ],
        ),
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}
