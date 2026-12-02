import 'dart:developer' as dev;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/features/menu/screens/settings_screen.dart';
import 'package:fitme/core/widgets/grouped.dart';

Future<void> _launchUrl(String url) async {
  final uri = Uri.parse(url);
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    dev.log('[MenuScreen] Could not launch $url', name: 'Nav');
  }
}

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        bottom: false, // content scrolls under the floating tab bar
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
          ),
          children: [
            const LargeTitle('Menu'),

            // ── General ───────────────────────────
            const GroupHeader('General'),
            InsetGroup(
              separatorIndent: IconTile.separatorIndent,
              children: [
                _MenuRow(
                  icon: Icons.settings_outlined,
                  color: TileColors.gray,
                  label: 'Settings',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
              ],
            ),

            // ── Help & Feedback ───────────────────
            const GroupHeader('Help & Feedback'),
            InsetGroup(
              separatorIndent: IconTile.separatorIndent,
              children: [
                _MenuRow(
                  icon: Icons.code_rounded,
                  color: TileColors.indigo,
                  label: 'GitHub',
                  onTap: () =>
                      _launchUrl('https://github.com/Sparsh5126/FitMe'),
                ),
                _MenuRow(
                  icon: Icons.star_outline_rounded,
                  color: TileColors.yellow,
                  label: 'Rate on Play Store',
                  onTap: () => _launchUrl(
                    'https://play.google.com/store/apps/details?id=com.sparsh.fitme',
                  ),
                ),
                _MenuRow(
                  icon: Icons.bug_report_outlined,
                  color: TileColors.red,
                  label: 'Report a Bug',
                  onTap: () => _launchUrl(
                    'https://github.com/Sparsh5126/FitMe/issues/new',
                  ),
                ),
              ],
            ),

            // ── App version ───────────────────────
            const SizedBox(height: Space.s32),
            Center(child: Text('FitMe v1.0.0', style: AppTheme.text.caption)),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      leading: IconTile(icon, color),
      title: label,
      chevron: true,
      onTap: onTap,
    );
  }
}
