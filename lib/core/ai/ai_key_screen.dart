import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:fitme/core/ai/ai_key_service.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/core/theme/app_theme.dart';

/// One-time setup for the user's own Gemini API key.
class AiKeyScreen extends ConsumerStatefulWidget {
  const AiKeyScreen({super.key});

  /// Opens the screen. Returns `true` if a key was saved.
  static Future<bool> open(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AiKeyScreen()),
    );
    return saved ?? false;
  }

  @override
  ConsumerState<AiKeyScreen> createState() => _AiKeyScreenState();
}

class _AiKeyScreenState extends ConsumerState<AiKeyScreen> {
  static final _getKeyUrl = Uri.parse('https://aistudio.google.com/apikey');

  final _controller = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      setState(() {
        _controller.text = text;
        _error = null;
      });
    }
  }

  Future<void> _save({bool skipCheck = false}) async {
    final key = _controller.text.trim();
    if (key.isEmpty) {
      setState(() => _error = 'Paste your API key first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });

    final check = skipCheck ? KeyCheck.ok : await AiKeyService.verify(key);
    if (!mounted) return;

    switch (check) {
      case KeyCheck.ok:
        await ref.read(hasAiKeyProvider.notifier).save(key);
        if (mounted) Navigator.of(context).pop(true);
      case KeyCheck.invalid:
        setState(() {
          _busy = false;
          _error = 'Google rejected this key. Check that you copied all of it.';
        });
      case KeyCheck.unreachable:
        setState(() => _busy = false);
        final saveAnyway = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Couldn't check the key"),
            content: const Text(
              "Google couldn't be reached, so the key wasn't verified. "
              'Save it anyway?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save anyway'),
              ),
            ],
          ),
        );
        if (saveAnyway == true) await _save(skipCheck: true);
    }
  }

  Future<void> _editUsdaKey() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('USDA key'),
        content: TextField(
          controller: controller,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            hintText: UsdaKeyService.hasPersonalKey
                ? 'Paste a new key to replace it'
                : 'Paste your api.data.gov key',
            suffixIcon: IconButton(
              tooltip: 'Paste',
              icon: const Icon(Icons.content_paste_outlined),
              onPressed: () async {
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                final text = data?.text?.trim();
                if (text != null && text.isNotEmpty) controller.text = text;
              },
            ),
          ),
        ),
        actions: [
          if (UsdaKeyService.hasPersonalKey)
            TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              style: TextButton.styleFrom(foregroundColor: AppTheme.error),
              child: const Text('Remove'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    await UsdaKeyService.save(result); // empty string clears it
    if (mounted) setState(() {});
  }

  Future<void> _remove() async {
    await ref.read(hasAiKeyProvider.notifier).clear();
    if (mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final hasKey = ref.watch(hasAiKeyProvider);
    const textPadding = EdgeInsets.symmetric(horizontal: Space.page + Space.s4);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('AI key')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Space.s16),
          children: [
            Padding(
              padding: textPadding,
              child: Text(
                'AI features (photo logging, AI search, diet analysis and plans) '
                'use your own Google Gemini key. You enter it once.',
                style: AppTheme.text.body.copyWith(
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: Space.s12),
            Padding(
              padding: textPadding,
              child: Text(
                'The key stays on this phone in secure storage and is only sent '
                'to Google. Usage is billed to your Google account; the free '
                'tier covers normal logging.',
                style: AppTheme.text.bodySecondary.copyWith(height: 1.4),
              ),
            ),
            const SizedBox(height: Space.s24),
            InsetGroup(
              children: [
                GroupRow(
                  leading: Icon(
                    Icons.key_outlined,
                    color: AppTheme.info,
                    size: 20,
                  ),
                  title: 'Get a free key from Google AI Studio',
                  trailing: Icon(
                    Icons.open_in_new_outlined,
                    color: AppTheme.isLight
                        ? AppTheme.accentDark
                        : AppTheme.accent,
                    size: 18,
                  ),
                  onTap: () => launchUrl(
                    _getKeyUrl,
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              child: TextField(
                controller: _controller,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                style: AppTheme.text.body.copyWith(color: AppTheme.textPrimary),
                cursorColor: AppTheme.accent,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  hintText: hasKey
                      ? 'Key saved. Paste a new one to replace it'
                      : 'Paste your key',
                  hintStyle: AppTheme.text.body.copyWith(
                    color: AppTheme.textDisabled,
                  ),
                  errorText: _error,
                  filled: true,
                  fillColor: AppTheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.md),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.md),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.md),
                    borderSide: BorderSide(color: AppTheme.accent, width: 1.5),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.md),
                    borderSide: BorderSide(color: AppTheme.error, width: 1.5),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.md),
                    borderSide: BorderSide(color: AppTheme.error, width: 1.5),
                  ),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: _obscure ? 'Show' : 'Hide',
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppTheme.textSecondary,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                      IconButton(
                        tooltip: 'Paste',
                        icon: Icon(
                          Icons.content_paste_outlined,
                          color: AppTheme.textSecondary,
                        ),
                        onPressed: _paste,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.s24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              child: PrimaryButton(
                label: 'Check and save',
                loading: _busy,
                onPressed: _save,
              ),
            ),
            if (hasKey) ...[
              const SizedBox(height: Space.s8),
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _remove,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.error,
                    textStyle: AppTheme.text.body.copyWith(
                      fontWeight: FontWeights.medium,
                    ),
                  ),
                  child: const Text('Remove saved key'),
                ),
              ),
            ],
            const GroupHeader('Food search (optional)'),
            InsetGroup(
              children: [
                GroupRow(
                  leading: Icon(
                    Icons.search_outlined,
                    color: AppTheme.textSecondary,
                    size: 20,
                  ),
                  title: 'USDA key',
                  subtitle: UsdaKeyService.hasPersonalKey
                      ? 'Your key is saved'
                      : 'Using the shared demo key, which has a low hourly limit',
                  onTap: _busy ? null : _editUsdaKey,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown in place of an AI feature when no key is set.
class AiKeyRequiredView extends StatelessWidget {
  final String feature;
  const AiKeyRequiredView({super.key, required this.feature});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.key_outlined, color: AppTheme.info, size: 40),
            const SizedBox(height: Space.s16),
            Text(
              '$feature needs an AI key',
              textAlign: TextAlign.center,
              style: AppTheme.text.subheading.copyWith(
                fontSize: TypeScale.titleLg,
              ),
            ),
            const SizedBox(height: Space.s8),
            Text(
              'Add your Gemini key once. Logging by search, barcode and '
              'recents works without it.',
              textAlign: TextAlign.center,
              style: AppTheme.text.bodySecondary.copyWith(height: 1.4),
            ),
            const SizedBox(height: Space.s24),
            PrimaryButton(
              label: 'Add AI key',
              onPressed: () => AiKeyScreen.open(context),
            ),
          ],
        ),
      ),
    );
  }
}
