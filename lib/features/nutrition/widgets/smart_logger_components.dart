import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/core/widgets/oil_level_selector.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/models/custom_meal_ingredient.dart';
import 'package:fitme/features/nutrition/providers/oil_level_provider.dart';

// Append new values at the end: saved chat history stores the index.
enum MsgType { user, foodCard, error, aiLock, info }

class ChatMessage {
  final String id;
  final MsgType type;
  final String? text;
  final FoodItem? food;
  final bool? accepted; // null = pending, true = accepted, false = denied
  final DateTime timestamp;
  final bool noAiUsed;
  final bool isCustomMealDraft;
  final List<CustomMealIngredient>? draftIngredients;

  ChatMessage({
    String? id,
    required this.type,
    this.text,
    this.food,
    this.accepted,
    DateTime? timestamp,
    this.noAiUsed = false,
    this.isCustomMealDraft = false,
    this.draftIngredients,
  }) : id = id ?? const Uuid().v4(),
       timestamp = timestamp ?? DateTime.now();

  factory ChatMessage.user(String text) =>
      ChatMessage(type: MsgType.user, text: text);
  factory ChatMessage.error(String text) =>
      ChatMessage(type: MsgType.error, text: text);
  factory ChatMessage.info(String text) =>
      ChatMessage(type: MsgType.info, text: text);
  factory ChatMessage.aiLock({String? hint}) =>
      ChatMessage(type: MsgType.aiLock, text: hint);

  factory ChatMessage.foodCard(
    FoodItem food, {
    bool noAiUsed = false,
    bool isCustomMealDraft = false,
    List<CustomMealIngredient>? draftIngredients,
  }) => ChatMessage(
    type: MsgType.foodCard,
    food: food,
    noAiUsed: noAiUsed,
    isCustomMealDraft: isCustomMealDraft,
    draftIngredients: draftIngredients,
  );

  ChatMessage copyAccepted(bool val, {FoodItem? newFood}) => ChatMessage(
    id: id,
    type: type,
    text: text,
    food: newFood ?? food,
    accepted: val,
    timestamp: timestamp,
    noAiUsed: noAiUsed,
    isCustomMealDraft: isCustomMealDraft,
    draftIngredients: draftIngredients,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type.index,
    'text': text,
    'food': food?.toMap(),
    'accepted': accepted,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'noAiUsed': noAiUsed,
    'isCustomMealDraft': isCustomMealDraft,
    'draftIngredients': draftIngredients
        ?.map(
          (x) => {
            'foodId': x.foodId,
            'name': x.name,
            'amount': x.amount,
            'unit': x.unit,
            'calories': x.calories,
            'protein': x.protein,
            'carbs': x.carbs,
            'fats': x.fats,
            'baseAmount': x.baseAmount,
            'baseCal': x.baseCal,
            'basePro': x.basePro,
            'baseCarb': x.baseCarb,
            'baseFat': x.baseFat,
          },
        )
        .toList(),
  };

  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
    id: map['id'],
    type: MsgType.values[map['type']],
    text: map['text'],
    food: map['food'] != null
        ? FoodItem.fromMap(Map<String, dynamic>.from(map['food']))
        : null,
    accepted: map['accepted'],
    timestamp: map['timestamp'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['timestamp'])
        : null,
    noAiUsed: map['noAiUsed'] ?? false,
    isCustomMealDraft: map['isCustomMealDraft'] ?? false,
    draftIngredients: map['draftIngredients'] != null
        ? (map['draftIngredients'] as List)
              .map(
                (x) => CustomMealIngredient(
                  foodId: x['foodId'],
                  name: x['name'],
                  amount: (x['amount'] as num).toDouble(),
                  unit: x['unit'],
                  calories: (x['calories'] as num).toInt(),
                  protein: (x['protein'] as num).toInt(),
                  carbs: (x['carbs'] as num).toInt(),
                  fats: (x['fats'] as num).toInt(),
                  baseAmount: (x['baseAmount'] as num).toDouble(),
                  baseCal: (x['baseCal'] as num).toInt(),
                  basePro: (x['basePro'] as num).toInt(),
                  baseCarb: (x['baseCarb'] as num).toInt(),
                  baseFat: (x['baseFat'] as num).toInt(),
                ),
              )
              .toList()
        : null,
  );
}

class SmartLoggerHistory {
  static const _keyPrefix = 'smart_logger_history_';

  static Future<void> saveMessages(
    String date,
    List<ChatMessage> messages,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = messages.map((m) => jsonEncode(m.toMap())).toList();
    await prefs.setStringList('$_keyPrefix$date', jsonList);
    await _cleanupOldHistory(prefs);
  }

  static Future<List<ChatMessage>> loadMessages(String date) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList('$_keyPrefix$date') ?? [];
    return jsonList.map((j) => ChatMessage.fromMap(jsonDecode(j))).toList();
  }

  static Future<void> _cleanupOldHistory(SharedPreferences prefs) async {
    final keys = prefs
        .getKeys()
        .where((k) => k.startsWith(_keyPrefix))
        .toList();
    if (keys.length <= 7) return;
    keys.sort();
    final keysToRemove = keys.sublist(0, keys.length - 7);
    for (final key in keysToRemove) {
      await prefs.remove(key);
    }
  }
}

// ── SHARED BITS ──────────────────────────────────────────────────────────────

/// Orange used for text/icons on a light or dark surface.
Color get _accentInk => AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent;

const _tabular = [FontFeature.tabularFigures()];

String _amountLabel(FoodItem food) {
  final amount = food.consumedAmount % 1 == 0
      ? food.consumedAmount.toInt()
      : food.consumedAmount;
  return '$amount ${food.consumedUnit}';
}

/// "420 kcal · 30g protein · 40g carbs · 12g fat": calories in ink, macros in
/// their data colors.
class _MacroLine extends StatelessWidget {
  final FoodItem food;
  const _MacroLine(this.food);

  @override
  Widget build(BuildContext context) {
    final sep = TextSpan(
      text: '  ·  ',
      style: TextStyle(color: AppTheme.textDisabled),
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${formatCount(food.calories)} kcal',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeights.semibold,
            ),
          ),
          sep,
          TextSpan(
            text: '${food.protein}g protein',
            style: TextStyle(color: AppTheme.readable(AppTheme.proteinColor)),
          ),
          sep,
          TextSpan(
            text: '${food.carbs}g carbs',
            style: TextStyle(color: AppTheme.readable(AppTheme.carbsColor)),
          ),
          sep,
          TextSpan(
            text: '${food.fats}g fat',
            style: TextStyle(color: AppTheme.readable(AppTheme.fatsColor)),
          ),
        ],
      ),
      style: AppTheme.text.label.copyWith(fontFeatures: _tabular),
    );
  }
}

/// Food name row: AI mark (when AI found it), name, amount.
class _FoodTitleRow extends StatelessWidget {
  final FoodItem food;
  final bool showAiMark;
  final TextStyle? titleStyle;
  const _FoodTitleRow({
    required this.food,
    required this.showAiMark,
    this.titleStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showAiMark) ...[
          Icon(Icons.auto_awesome_outlined, size: 16, color: AppTheme.info),
          const SizedBox(width: Space.s8),
        ],
        Expanded(
          child: Text(
            displayName(food.name),
            style: titleStyle ??
                AppTheme.text.body.copyWith(fontWeight: FontWeights.semibold),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: Space.s8),
        Text(
          _amountLabel(food),
          style: AppTheme.text.label.copyWith(fontFeatures: _tabular),
        ),
      ],
    );
  }
}

/// Tappable tinted pill: the card-level action ("Log", "Select").
class _TintedPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _TintedPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.accent.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(Radii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s16,
            vertical: Space.s8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: _accentInk),
              const SizedBox(width: Space.s4),
              Text(
                label,
                style: AppTheme.text.label.copyWith(
                  color: _accentInk,
                  fontWeight: FontWeights.semibold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Neutral minor action: icon with an optional label, no fill.
class _QuietButton extends StatelessWidget {
  final IconData icon;
  final String? label;
  final Color? color;
  final String? tooltip;
  final VoidCallback onTap;
  const _QuietButton({
    required this.icon,
    required this.onTap,
    this.label,
    this.color,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.textSecondary;
    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36, minWidth: 36),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s8,
            vertical: Space.s8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: c),
              if (label != null) ...[
                const SizedBox(width: Space.s4),
                Text(
                  label!,
                  style: AppTheme.text.label.copyWith(color: AppTheme.readable(c)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

// Message-bubble geometry (Messages-style: round, with a small "tail" corner).
const _assistantBubbleRadius = BorderRadius.only(
  topLeft: Radius.circular(Radii.xl),
  topRight: Radius.circular(Radii.xl),
  bottomLeft: Radius.circular(Radii.xs),
  bottomRight: Radius.circular(Radii.xl),
);

const _userBubbleRadius = BorderRadius.only(
  topLeft: Radius.circular(Radii.xl),
  topRight: Radius.circular(Radii.xl),
  bottomLeft: Radius.circular(Radii.xl),
  bottomRight: Radius.circular(Radii.xs),
);

const _bubblePadding = EdgeInsets.symmetric(
  horizontal: Space.s16,
  vertical: Space.s8 + Space.s2,
);

// ── WIZARD UI & HINTS ────────────────────────────────────────────────────────

class EmptyChat extends StatelessWidget {
  const EmptyChat({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: Space.s24, bottom: Space.s24),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            size: TypeScale.hero,
            color: AppTheme.info,
          ),
          const SizedBox(height: Space.s12),
          Text(
            'Smart Logger',
            textAlign: TextAlign.center,
            style: AppTheme.text.subheading.copyWith(
              fontSize: TypeScale.titleLg,
            ),
          ),
          const SizedBox(height: Space.s4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s32),
            child: Text(
              'Describe meals in plain language — I\'ll find them.',
              textAlign: TextAlign.center,
              style: AppTheme.text.bodySecondary,
            ),
          ),
          const SizedBox(height: Space.s8),
          const HintSection(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Natural language',
            examples: [
              '50g oats banana peanut butter',
              '2 roti sabzi curd',
              'protein shake with milk and banana',
              '250ml milk + 1 scoop whey',
            ],
          ),
          const HintSection(
            icon: Icons.bolt_outlined,
            title: 'Create & save a meal',
            command: '/custommeal',
            examples: [
              '/custommeal "Workout Shake" 250ml milk, 1 scoop whey, 1 banana',
              '/custommeal "Dal Rice" 1 katori dal, 1 katori rice',
            ],
          ),
          const HintSection(
            icon: Icons.auto_awesome_outlined,
            title: 'Force AI (needs AI key)',
            command: '/aionly',
            ai: true,
            examples: [
              '/aionly large biryani from Behrouz',
              '/aionly homemade paneer sandwich',
            ],
          ),
        ],
      ),
    );
  }
}

/// A group header plus an inset group listing example commands.
class HintSection extends StatelessWidget {
  final IconData icon;
  final String title;

  /// Slash command shown at the right of the header, if any.
  final String? command;

  /// AI-assisted commands use the info color.
  final bool ai;
  final List<String> examples;

  const HintSection({
    super.key,
    required this.icon,
    required this.title,
    required this.examples,
    this.command,
    this.ai = false,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = ai ? AppTheme.info : AppTheme.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        GroupHeader(
          title,
          trailing: command == null
              ? null
              : Text(
                  command!,
                  style: AppTheme.text.label.copyWith(
                    color: ai ? AppTheme.info : AppTheme.textSecondary,
                    fontWeight: FontWeights.semibold,
                  ),
                ),
        ),
        InsetGroup(
          separatorIndent: Space.s16 + 18 + Space.s12,
          children: [
            for (final e in examples)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.s16,
                  vertical: Space.s12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: Space.s2),
                      child: Icon(icon, size: 18, color: iconColor),
                    ),
                    const SizedBox(width: Space.s12),
                    Expanded(child: Text(e, style: AppTheme.text.body)),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ── BUBBLES AND CARDS ────────────────────────────────────────────────────────

class UserBubble extends StatelessWidget {
  final String text;
  const UserBubble({super.key, required this.text});

  // Older saved chats prefix photo messages with a camera emoji.
  static const _legacyPhotoPrefix = '📷 ';

  @override
  Widget build(BuildContext context) {
    final isPhoto = text.startsWith(_legacyPhotoPrefix);
    final label = isPhoto ? text.substring(_legacyPhotoPrefix.length) : text;
    final style = AppTheme.text.body.copyWith(color: AppTheme.background);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: Space.s8, left: Space.s48),
        padding: _bubblePadding,
        decoration: BoxDecoration(
          color: AppTheme.textPrimary,
          borderRadius: _userBubbleRadius,
        ),
        child: isPhoto || label == 'Photo submitted'
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.photo_camera_outlined,
                    size: 18,
                    color: AppTheme.background,
                  ),
                  const SizedBox(width: Space.s8),
                  Flexible(child: Text(label, style: style)),
                ],
              )
            : Text(label, style: style),
      ),
    );
  }
}

class ErrorBubble extends StatelessWidget {
  final String text;
  const ErrorBubble({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: Space.s8, right: Space.s48),
        padding: _bubblePadding,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: _assistantBubbleRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: Space.s2),
              child: Icon(
                Icons.error_outline_rounded,
                size: 16,
                color: AppTheme.error,
              ),
            ),
            const SizedBox(width: Space.s8),
            Flexible(
              child: Text(
                text,
                style: AppTheme.text.body.copyWith(color: AppTheme.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Neutral assistant message, e.g. a workout-logged confirmation.
class InfoBubble extends StatelessWidget {
  final String text;
  const InfoBubble({super.key, required this.text});

  // Older saved chats start confirmations with a check glyph.
  static const _legacyCheckPrefix = '✓ ';

  @override
  Widget build(BuildContext context) {
    final label = text.startsWith(_legacyCheckPrefix)
        ? text.substring(_legacyCheckPrefix.length)
        : text;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: Space.s8, right: Space.s48),
        padding: _bubblePadding,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: _assistantBubbleRadius,
        ),
        child: Text(label, style: AppTheme.text.body),
      ),
    );
  }
}

/// Three pulsing dots in an assistant bubble while a reply is on its way.
class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: Space.s8),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s16,
          vertical: Space.s12 + Space.s2,
        ),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: _assistantBubbleRadius,
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              // Each dot peaks a third of a cycle after the previous one.
              final t = (_controller.value - i / 3) % 1.0;
              final wave = t < 0.5 ? t * 2 : (1 - t) * 2;
              return Padding(
                padding: EdgeInsets.only(left: i == 0 ? 0 : Space.s4),
                child: Container(
                  width: Space.s8,
                  height: Space.s8,
                  decoration: BoxDecoration(
                    color: AppTheme.textSecondary.withValues(
                      alpha: 0.35 + 0.65 * wave,
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class AiLockCard extends StatelessWidget {
  final String? hint;
  final VoidCallback onSignIn;

  const AiLockCard({super.key, this.hint, required this.onSignIn});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: Space.s8, right: Space.s24),
    padding: const EdgeInsets.all(Space.s16),
    decoration: BoxDecoration(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(Radii.md),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.lock_outline_rounded, color: AppTheme.info, size: 18),
            const SizedBox(width: Space.s8),
            Expanded(
              child: Text(
                'AI search needs your AI key',
                style: AppTheme.text.body.copyWith(
                  fontWeight: FontWeights.semibold,
                ),
              ),
            ),
          ],
        ),
        if (hint != null) ...[
          const SizedBox(height: Space.s4),
          Text(
            'Couldn’t find locally: $hint',
            style: AppTheme.text.label,
          ),
        ],
        const SizedBox(height: Space.s8),
        Text(
          'Add your Gemini key once to unlock AI food search and photo logging.',
          style: AppTheme.text.bodySecondary,
        ),
        const SizedBox(height: Space.s16),
        PrimaryButton(
          label: 'Add AI key',
          icon: Icons.key_outlined,
          onPressed: onSignIn,
        ),
      ],
    ),
  );
}

class FoodCardMsg extends ConsumerStatefulWidget {
  final FoodItem food;
  final bool? accepted;
  final bool isFavorite;
  final bool noAiUsed;
  final bool isCustomMealDraft;
  final Function(FoodItem) onAccept;
  final VoidCallback onEdit;
  final VoidCallback onFav;
  final VoidCallback onDeny;

  const FoodCardMsg({
    super.key,
    required this.food,
    required this.accepted,
    required this.isFavorite,
    required this.noAiUsed,
    required this.isCustomMealDraft,
    required this.onAccept,
    required this.onEdit,
    required this.onFav,
    required this.onDeny,
  });

  @override
  ConsumerState<FoodCardMsg> createState() => _FoodCardMsgState();
}

class _FoodCardMsgState extends ConsumerState<FoodCardMsg> {
  late OilLevel _oilLevel;
  late FoodItem _currentFood;
  late bool _isOily;

  @override
  void initState() {
    super.initState();
    _currentFood = widget.food;
    _isOily = isOilyIndianFood(widget.food.name);
    _oilLevel = OilLevel.normal;

    if (_isOily) {
      // SYNCHRONOUS READ: Prevents the double-rebuild lag issue on scroll
      final saved = ref.read(oilPreferenceProvider);
      final level = saved[widget.food.name.toLowerCase()] ?? OilLevel.normal;
      _oilLevel = level;
      _currentFood = applyOilLevel(widget.food, level);
    }
  }

  void _onOilChanged(OilLevel level) {
    setState(() {
      _oilLevel = level;
      _currentFood = applyOilLevel(widget.food, level);
    });
    ref.read(oilPreferenceProvider.notifier).set(widget.food.name, level);
  }

  @override
  Widget build(BuildContext context) {
    final bool isPending = widget.accepted == null;
    final bool isAccepted = widget.accepted == true;

    return Opacity(
      opacity: widget.accepted == false ? 0.6 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: Space.s8, right: Space.s24),
        padding: const EdgeInsets.fromLTRB(
          Space.s16,
          Space.s12,
          Space.s8,
          Space.s8,
        ),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: Space.s8),
              child: _FoodTitleRow(
                food: _currentFood,
                showAiMark: !widget.noAiUsed && !widget.isCustomMealDraft,
              ),
            ),
            if (widget.isCustomMealDraft) ...[
              const SizedBox(height: Space.s2),
              Text('Custom meal preview', style: AppTheme.text.caption),
            ] else if (widget.noAiUsed) ...[
              const SizedBox(height: Space.s2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_rounded,
                    size: 12,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: Space.s2),
                  Text('No AI used', style: AppTheme.text.caption),
                ],
              ),
            ],
            const SizedBox(height: Space.s8),
            Padding(
              padding: const EdgeInsets.only(right: Space.s8),
              child: _MacroLine(_currentFood),
            ),
            if (_isOily && isPending) ...[
              const SizedBox(height: Space.s12),
              Padding(
                padding: const EdgeInsets.only(right: Space.s8),
                child: OilLevelPills(value: _oilLevel, onChanged: _onOilChanged),
              ),
            ],
            const SizedBox(height: Space.s8),
            if (isPending)
              Row(
                children: [
                  Transform.translate(
                    offset: const Offset(-Space.s8, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _QuietButton(
                          icon: Icons.edit_outlined,
                          label: 'Edit',
                          onTap: widget.onEdit,
                        ),
                        _QuietButton(
                          icon: widget.isFavorite
                              ? Icons.favorite
                              : Icons.favorite_border_outlined,
                          label: widget.isFavorite ? 'Saved' : 'Fav',
                          color: widget.isFavorite
                              ? AppTheme.textPrimary
                              : null,
                          onTap: widget.onFav,
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  _QuietButton(
                    icon: Icons.close_rounded,
                    label: 'Deny',
                    onTap: widget.onDeny,
                  ),
                  const SizedBox(width: Space.s4),
                  _TintedPill(
                    icon: Icons.check_rounded,
                    label: 'Log',
                    onTap: () => widget.onAccept(_currentFood),
                  ),
                ],
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s4),
                child: Row(
                  children: [
                    Icon(
                      isAccepted
                          ? Icons.check_circle_outline_rounded
                          : Icons.cancel_outlined,
                      color: isAccepted
                          ? AppTheme.success
                          : AppTheme.textSecondary,
                      size: 16,
                    ),
                    const SizedBox(width: Space.s4),
                    Text(
                      isAccepted ? 'Logged / Saved' : 'Dismissed',
                      style: AppTheme.text.label.copyWith(
                        color: isAccepted
                            ? AppTheme.success
                            : AppTheme.textSecondary,
                        fontWeight: FontWeights.semibold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── COMMAND ROW & PILLS ──────────────────────────────────────────────────────

class CommandButtonRow extends StatelessWidget {
  final bool aiLocked;
  final VoidCallback onCustomMeal;
  final VoidCallback onAiOnly;

  const CommandButtonRow({
    super.key,
    required this.aiLocked,
    required this.onCustomMeal,
    required this.onAiOnly,
  });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    physics: const BouncingScrollPhysics(),
    child: Row(
      children: [
        CommandPill(
          label: '/custommeal',
          icon: Icons.bolt_outlined,
          tooltip: '/custommeal "Name" ingredients...',
          color: AppTheme.textPrimary,
          onTap: onCustomMeal,
        ),
        const SizedBox(width: Space.s8),
        CommandPill(
          label: '/aionly',
          icon: aiLocked ? Icons.lock_outline_rounded : Icons.auto_awesome_outlined,
          tooltip: aiLocked
              ? 'Add an AI key to use AI search'
              : '/aionly food description...',
          color: aiLocked ? AppTheme.textSecondary : AppTheme.info,
          onTap: onAiOnly,
        ),
      ],
    ),
  );
}

/// Quiet command chip: surface fill, pill shape, colored label only.
class CommandPill extends StatelessWidget {
  final String label, tooltip;
  final IconData? icon;
  final Color color;
  final VoidCallback onTap;

  const CommandPill({
    super.key,
    required this.label,
    required this.tooltip,
    required this.color,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s12,
            vertical: Space.s8 - Space.s2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: color),
                const SizedBox(width: Space.s4),
              ],
              Text(
                label,
                style: AppTheme.text.label.copyWith(
                  color: AppTheme.readable(color),
                  fontWeight: FontWeights.medium,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ── UTILITIES ────────────────────────────────────────────────────────────────

class SearchResultsList extends StatelessWidget {
  final List<FoodItem> results;
  final bool isLoading;
  final bool hasSearched;
  final Function(FoodItem) onTap;

  const SearchResultsList({
    super.key,
    required this.results,
    required this.isLoading,
    required this.hasSearched,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(color: AppTheme.textSecondary),
      );
    }
    if (hasSearched && results.isEmpty) {
      return Center(
        child: Text('No results found.', style: AppTheme.text.bodySecondary),
      );
    }
    if (results.isEmpty) return const SizedBox.shrink();
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: Space.s8, bottom: Space.s16),
      children: [
        InsetGroup(
          children: [
            for (final food in results)
              GroupRow(
                title: displayName(food.name),
                subtitle:
                    '${food.protein}g P  ·  ${food.carbs}g C  ·  ${food.fats}g F',
                trailing: Text(
                  '${formatCount(food.calories)} kcal',
                  style: AppTheme.text.body.copyWith(
                    fontWeight: FontWeights.semibold,
                    fontFeatures: _tabular,
                  ),
                ),
                chevron: true,
                onTap: () => onTap(food),
              ),
          ],
        ),
      ],
    );
  }
}

// ── STACKED CANDIDATE CARD DECK ───────────────────────────────────────────────
//
// Renders a swipeable stack of food candidate cards.
// Top card is fully interactive (all buttons work).
// Cards behind are hinted with a slight offset + scale effect.
//
// Behaviour:
//   - Swipe left/right → re-queue (card goes to back of queue)
//   - Tap card or press Log button → calls onLog (opens quantity screen)
//   - Press Deny → removes card permanently (onDeny)
//   - Press Fav → saves favourite without affecting stack (onFav)
//   - Stack is cleared externally when user logs from quantity screen.

class FoodCardStack extends StatelessWidget {
  final List<ChatMessage> queue;
  final List<FoodItem> favorites;
  final void Function(ChatMessage) onCardTapped;
  final void Function(ChatMessage) onSwipeDismiss;
  final void Function(ChatMessage) onDeny;
  final void Function(ChatMessage) onFav;
  final void Function(ChatMessage) onLog;

  const FoodCardStack({
    super.key,
    required this.queue,
    required this.favorites,
    required this.onCardTapped,
    required this.onSwipeDismiss,
    required this.onDeny,
    required this.onFav,
    required this.onLog,
  });

  @override
  Widget build(BuildContext context) {
    if (queue.isEmpty) return const SizedBox.shrink();

    // Show up to 3 cards in the stack. The first item in queue = top card.
    final visible = queue.take(3).toList();
    final topMsg = visible.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Stack hint label
        Padding(
          padding: const EdgeInsets.only(
            left: Space.s4,
            bottom: Space.s8,
          ),
          child: Row(
            children: [
              Icon(
                Icons.style_outlined,
                size: 16,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(width: Space.s8),
              Expanded(
                child: Text(
                  '${queue.length} candidate${queue.length == 1 ? '' : 's'} — swipe to skip, tap to log',
                  style: AppTheme.text.label,
                ),
              ),
            ],
          ),
        ),

        // The visual stack
        SizedBox(
          height: 240,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              // Background cards (non-interactive, purely visual)
              for (int i = visible.length - 1; i >= 1; i--)
                Positioned(
                  top: i * 8.0,
                  left: i * 6.0,
                  right: i * 6.0,
                  child: Transform.scale(
                    scale: 1.0 - (i * 0.04),
                    child: Opacity(
                      opacity: 1.0 - (i * 0.25),
                      child: _CardShell(child: _CardPlaceholder()),
                    ),
                  ),
                ),

              // Top card — interactive and swipeable
              Positioned.fill(
                child: Dismissible(
                  key: ValueKey(topMsg.id),
                  direction: DismissDirection.horizontal,
                  onDismissed: (_) => onSwipeDismiss(topMsg),
                  background: const _SwipeHint(
                    icon: Icons.replay_rounded,
                    label: 'Later',
                    alignment: Alignment.centerLeft,
                  ),
                  secondaryBackground: const _SwipeHint(
                    icon: Icons.replay_rounded,
                    label: 'Later',
                    alignment: Alignment.centerRight,
                  ),
                  child: GestureDetector(
                    onTap: () => onCardTapped(topMsg),
                    child: _StackTopCard(
                      msg: topMsg,
                      isFavorite: favorites.any(
                        (f) =>
                            f.name.toLowerCase() ==
                            topMsg.food?.name.toLowerCase(),
                      ),
                      onLog: () => onLog(topMsg),
                      onFav: () => onFav(topMsg),
                      onDeny: () => onDeny(topMsg),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CardShell extends StatelessWidget {
  final Widget child;
  const _CardShell({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    height: 240,
    padding: const EdgeInsets.all(Space.s16),
    decoration: BoxDecoration(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(Radii.md),
    ),
    child: child,
  );
}

class _CardPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _SwipeHint extends StatelessWidget {
  final IconData icon;
  final String label;
  final Alignment alignment;

  const _SwipeHint({
    required this.icon,
    required this.label,
    required this.alignment,
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppTheme.surfaceSecondary,
      borderRadius: BorderRadius.circular(Radii.md),
    ),
    alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: Space.s20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppTheme.textSecondary, size: 24),
        const SizedBox(height: Space.s4),
        Text(
          label,
          style: AppTheme.text.label.copyWith(
            color: AppTheme.textSecondary,
            fontWeight: FontWeights.semibold,
          ),
        ),
      ],
    ),
  );
}

/// The top card in the stack — has full FoodCardMsg content + action buttons.
class _StackTopCard extends StatelessWidget {
  final ChatMessage msg;
  final bool isFavorite;
  final VoidCallback onLog;
  final VoidCallback onFav;
  final VoidCallback onDeny;

  const _StackTopCard({
    required this.msg,
    required this.isFavorite,
    required this.onLog,
    required this.onFav,
    required this.onDeny,
  });

  @override
  Widget build(BuildContext context) {
    final food = msg.food!;
    return Container(
      padding: const EdgeInsets.all(Space.s16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _FoodTitleRow(
            food: food,
            showAiMark: true,
            titleStyle: AppTheme.text.subheading,
          ),
          const SizedBox(height: Space.s4),
          Text(
            'Tap card to open quantity screen',
            style: AppTheme.text.caption,
          ),
          const SizedBox(height: Space.s12),
          _MacroLine(food),
          const Spacer(),
          // Action row
          Row(
            children: [
              _QuietButton(
                icon: isFavorite
                    ? Icons.favorite
                    : Icons.favorite_border_outlined,
                color: isFavorite ? AppTheme.textPrimary : null,
                tooltip: isFavorite ? 'Saved' : 'Favourite',
                onTap: onFav,
              ),
              const SizedBox(width: Space.s4),
              _QuietButton(
                icon: Icons.close_rounded,
                tooltip: 'Deny',
                onTap: onDeny,
              ),
              const Spacer(),
              _TintedPill(
                icon: Icons.open_in_new_outlined,
                label: 'Select',
                onTap: onLog,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
