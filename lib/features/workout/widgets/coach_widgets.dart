import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/ai/ai_key_screen.dart';
import 'package:fitme/core/ai/ai_key_service.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/features/workout/services/workout_ai_service.dart';

/// Single-select chips for a short list of options.
class ChoiceChips extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;

  const ChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.page),
      child: Wrap(
        spacing: Space.s8,
        runSpacing: Space.s8,
        children: [
          for (final o in options)
            Semantics(
              button: true,
              selected: o == selected,
              child: GestureDetector(
                onTap: () => onSelect(o),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.s16,
                    vertical: Space.s8,
                  ),
                  decoration: BoxDecoration(
                    color: o == selected
                        ? AppTheme.textPrimary
                        : AppTheme.surface,
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                  child: Text(
                    o,
                    style: AppTheme.text.label.copyWith(
                      color: o == selected
                          ? AppTheme.background
                          : AppTheme.textPrimary,
                      fontWeight: o == selected
                          ? FontWeights.semibold
                          : FontWeights.medium,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Analyse with AI" button that turns into the analysis once it arrives.
/// Local numbers stay on screen above it whatever happens here.
class AiAnalysisSection extends ConsumerStatefulWidget {
  final String buttonLabel;
  final Future<TrainingAnalysis> Function() run;

  const AiAnalysisSection({
    super.key,
    required this.run,
    this.buttonLabel = 'Analyse with AI',
  });

  @override
  ConsumerState<AiAnalysisSection> createState() => _AiAnalysisSectionState();
}

class _AiAnalysisSectionState extends ConsumerState<AiAnalysisSection> {
  Future<TrainingAnalysis>? _future;

  @override
  Widget build(BuildContext context) {
    final hasKey = ref.watch(hasAiKeyProvider);
    if (!hasKey) {
      return InsetGroup(
        children: [
          GroupRow(
            leading: const IconTile(Icons.key_outlined, TileColors.blue),
            title: 'Add an AI key for coaching feedback',
            subtitle: 'The numbers above work without it.',
            chevron: true,
            onTap: () => AiKeyScreen.open(context),
          ),
        ],
      );
    }
    if (_future == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.page),
        child: PrimaryButton(
          label: widget.buttonLabel,
          icon: Icons.auto_awesome_outlined,
          onPressed: () => setState(() => _future = widget.run()),
        ),
      );
    }
    return FutureBuilder<TrainingAnalysis>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(Space.s24),
            child: Center(child: CircularProgressIndicator.adaptive()),
          );
        }
        if (snap.hasError) {
          return InsetGroup(
            children: [
              GroupRow(
                leading: const IconTile(
                  Icons.error_outline_rounded,
                  TileColors.red,
                ),
                title: snap.error.toString(),
                trailing: TextButton(
                  onPressed: () => setState(() => _future = widget.run()),
                  child: const Text('Retry'),
                ),
              ),
            ],
          );
        }
        final a = snap.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (a.summary.isNotEmpty)
              InsetGroup(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(Space.s16),
                    child: Text(
                      a.summary,
                      style: AppTheme.text.body.copyWith(height: 1.4),
                    ),
                  ),
                ],
              ),
            if (a.highlights.isNotEmpty) ...[
              const GroupHeader('Highlights'),
              _Bullets(
                a.highlights,
                Icons.trending_up_rounded,
                TileColors.green,
              ),
            ],
            if (a.suggestions.isNotEmpty) ...[
              const GroupHeader('Try next'),
              _Bullets(a.suggestions, Icons.flag_outlined, TileColors.orange),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.page + Space.s4,
                Space.s8,
                Space.page,
                0,
              ),
              child: Text(
                'AI feedback from your logs. Not medical advice.',
                style: AppTheme.text.caption,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Bullets extends StatelessWidget {
  final List<String> items;
  final IconData icon;
  final Color color;
  const _Bullets(this.items, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return InsetGroup(
      separatorIndent: IconTile.separatorIndent,
      children: [
        for (final t in items)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s16,
              vertical: Space.s12,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(icon, color),
                const SizedBox(width: Space.s12),
                Expanded(
                  child: Text(
                    t,
                    style: AppTheme.text.body.copyWith(height: 1.35),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
