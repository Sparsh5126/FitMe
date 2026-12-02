import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/core/ai/ai_key_screen.dart';
import 'package:fitme/core/ai/ai_key_service.dart';
import 'package:fitme/features/nutrition/services/food_search_service.dart';
import 'package:fitme/features/nutrition/services/food_knowledge_resolver.dart';
import 'package:fitme/features/nutrition/services/gemini_service.dart';
import 'package:fitme/features/nutrition/models/custom_meal_ingredient.dart';
import 'package:fitme/features/nutrition/services/custom_meal_service.dart';
import 'package:fitme/features/nutrition/screens/quantity_selection_screen.dart';
import 'package:fitme/features/nutrition/widgets/custom_meal_form.dart';
import 'package:fitme/features/nutrition/widgets/barcode_scanner_screen.dart';
import 'package:fitme/features/nutrition/widgets/smart_logger_components.dart';
import 'package:fitme/core/models/workout.dart';
import 'package:fitme/features/workout/providers/workout_log_provider.dart';
import 'package:fitme/features/workout/services/workout_text_parser.dart';

// ── Named constants ────────────────────────────────────────────────────────────

/// Maximum number of candidates in the swipeable card stack.
const int kStackMaxCards = 3;

/// Minimum confidence score for a candidate to enter the stack.
const double kStackMinConfidence = 0.55;

// ─────────────────────────────────────────────────────────────────────────────
// SMART LOGGER SCREEN  (was: SmartLoggerSheet)
// Opened as a full-screen push route from both entry points:
//   1. Home page chatbox → SmartLoggerScreen.show()
//   2. Nav tab Smart Logger button → SmartLoggerScreen.show()
// ─────────────────────────────────────────────────────────────────────────────

class SmartLoggerScreen extends ConsumerStatefulWidget {
  /// When true the chat fills the Chat tab: no back button.
  final bool embedded;

  /// A photo to identify as soon as the chat opens (from the Scan page).
  final String? initialImagePath;

  const SmartLoggerScreen({
    super.key,
    this.embedded = false,
    this.initialImagePath,
  });

  /// Push Smart Logger as a full-screen route from [context].
  static Future<void> show(BuildContext context) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SmartLoggerScreen()),
    );
  }

  /// Back-compat alias kept so any other code still calling .show() compiles.
  static Future<void> showSheet(BuildContext context) => show(context);

  @override
  ConsumerState<SmartLoggerScreen> createState() => _SmartLoggerScreenState();
}

// ── Keep the old class name as an alias so nothing else breaks ────────────────
typedef SmartLoggerSheet = SmartLoggerScreen;

class _SmartLoggerScreenState extends ConsumerState<SmartLoggerScreen> {
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final stt.SpeechToText _speech = stt.SpeechToText();

  List<ChatMessage> _messages = [];
  bool _isSending = false;
  bool _isLogging = false;
  bool _isListening = false;
  bool _isResolving = false;

  String? _activeStreamId;
  Timer? _saveDebounce;
  final Set<String> _currentlyLoggingIds = {};

  // Search overlay state
  bool _isSearching = false;
  List<FoodItem> _searchResults = [];
  bool _hasSearched = false;
  Timer? _searchDebounce;

  // ── Stacked candidate cards ───────────────────────────────────────────────
  /// Ordered queue of pending AI candidates for the swipeable stack.
  /// Separate from [_messages] — these are NOT yet in the chat history.
  final List<ChatMessage> _cardStack = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
    final initialImage = widget.initialImagePath;
    if (initialImage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _identifyImage(initialImage);
      });
    }
  }

  Future<void> _loadHistory() async {
    final date = FoodItem.dateFor(DateTime.now());
    final history = await SmartLoggerHistory.loadMessages(date);
    if (mounted) {
      setState(() => _messages = history);
      _scrollToBottom();
    }
  }

  Future<void> _saveHistory() async {
    final date = FoodItem.dateFor(DateTime.now());
    await SmartLoggerHistory.saveMessages(date, _messages);
  }

  @override
  void dispose() {
    _inputController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _searchDebounce?.cancel();
    _saveDebounce?.cancel();
    _speech.cancel();
    super.dispose();
  }

  void _triggerDebouncedSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 300), _saveHistory);
  }

  Future<void> _appendMessagesStaggered(
    List<ChatMessage> items,
    String streamId,
  ) async {
    if (items.isEmpty) return;
    final interval = (400 ~/ items.length).clamp(80, 150);
    for (final item in items) {
      if (!mounted || _activeStreamId != streamId) break;
      setState(() {
        _messages.add(item);
      });
      _scrollToBottom();
      _triggerDebouncedSave();
      await Future.delayed(Duration(milliseconds: interval));
    }
  }

  /// AI features need the user's own key; local parsing works without it.
  bool get _noAiKey => !ref.read(hasAiKeyProvider);

  // ── CORE LOGIC ─────────────────────────────────────────────────────────────

  void _sendMessage() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _isSending) return;

    HapticFeedback.lightImpact();
    _inputController.clear();
    final streamId = DateTime.now().millisecondsSinceEpoch.toString();
    _activeStreamId = streamId;

    setState(() {
      _messages.add(ChatMessage.user(text));
      _isSending = true;
      _isResolving = true;
    });
    _scrollToBottom();

    try {
      final lowerText = text.toLowerCase();
      final workout = WorkoutTextParser.parse(text);
      if (workout != null) {
        await _logWorkoutFromChat(workout);
      } else if (lowerText.startsWith('/custommeal')) {
        await _handleCustomMealCommand(text, streamId);
      } else if (lowerText.startsWith('/aionly')) {
        if (_noAiKey) {
          _showAiLockCard(
            hint: text
                .replaceFirst(RegExp(r'/aionly\s*', caseSensitive: false), '')
                .trim(),
          );
        } else {
          await _handleAiOnlyCommand(text, streamId);
        }
      } else {
        await _parseNaturalLanguage(text, streamId);
      }
    } catch (e) {
      if (mounted && _activeStreamId == streamId) {
        setState(() {
          _messages.add(ChatMessage.error('Sorry, something went wrong.'));
        });
      }
    } finally {
      if (mounted && _activeStreamId == streamId) {
        setState(() {
          _isSending = false;
          _isResolving = false;
        });
      }
    }
    _triggerDebouncedSave();
    _scrollToBottom();
  }

  Future<void> _handleCustomMealCommand(String text, String streamId) async {
    final regex = RegExp(
      r'/custommeal\s+"([^"]+)"\s*(.*)',
      caseSensitive: false,
    );
    final match = regex.firstMatch(text);

    if (match == null) {
      if (mounted && _activeStreamId == streamId) {
        setState(() {
          _messages.add(
            ChatMessage.error('Format: /custommeal "Name" ingredients...'),
          );
        });
      }
      return;
    }

    final name = match.group(1)!;
    final ingredientsText = match.group(2)!.trim();

    if (ingredientsText.isEmpty) {
      if (mounted && _activeStreamId == streamId) {
        setState(() {
          _messages.add(
            ChatMessage.error('Please provide ingredients for "$name".'),
          );
        });
      }
      return;
    }

    final foods = await GeminiService.parseFood(
      'Ingredients for "$name": $ingredientsText',
    );
    if (!mounted || _activeStreamId != streamId) return;

    if (foods.isNotEmpty) {
      final summary = FoodItem(
        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        calories: foods.fold(0, (sum, f) => sum + f.calories),
        protein: foods.fold(0, (sum, f) => sum + f.protein),
        carbs: foods.fold(0, (sum, f) => sum + f.carbs),
        fats: foods.fold(0, (sum, f) => sum + f.fats),
        consumedAmount: 1,
        consumedUnit: 'serving',
      );

      final draftIngs = foods
          .map(
            (m) => CustomMealIngredient(
              foodId: m.id,
              name: m.name,
              amount: m.consumedAmount,
              unit: m.consumedUnit,
              calories: m.calories,
              protein: m.protein,
              carbs: m.carbs,
              fats: m.fats,
              baseAmount: m.consumedAmount,
              baseCal: m.calories,
              basePro: m.protein,
              baseCarb: m.carbs,
              baseFat: m.fats,
            ),
          )
          .toList();

      setState(() {
        _messages.add(
          ChatMessage.foodCard(
            summary,
            isCustomMealDraft: true,
            draftIngredients: draftIngs,
          ),
        );
      });
    } else {
      setState(() {
        _messages.add(ChatMessage.error('Could not parse ingredients.'));
      });
    }
  }

  Future<void> _handleAiOnlyCommand(String text, String streamId) async {
    final query = text
        .replaceFirst(RegExp(r'/aionly\s*', caseSensitive: false), '')
        .trim();
    if (query.isEmpty) {
      if (mounted && _activeStreamId == streamId) {
        setState(
          () => _messages.add(
            ChatMessage.error('Format: /aionly food description...'),
          ),
        );
      }
      return;
    }

    final foods = await GeminiService.parseFoodSafe(query);
    if (!mounted || _activeStreamId != streamId) return;

    if (foods.isNotEmpty) {
      _addToStackOrChat(foods, streamId);
    } else {
      setState(
        () => _messages.add(
          ChatMessage.error('Could not identify that even with AI.'),
        ),
      );
    }
  }

  Future<void> _parseNaturalLanguage(String text, String streamId) async {
    final customs = ref.read(customMealsProvider).value ?? [];
    final common = ref.read(commonFoodsProvider).value ?? [];
    final recents = ref.read(recentsProvider).value ?? [];

    final parsed = await FoodKnowledgeResolver.parseMeal(
      input: text,
      customs: customs,
      commonFoods: common,
      recents: recents,
      allowAi: !_noAiKey,
    );

    if (!mounted || _activeStreamId != streamId) return;

    List<ChatMessage> localMsgs = [];
    bool anyAiNeeded = false;
    for (final seg in parsed.segments) {
      if (seg.isResolved) {
        localMsgs.add(ChatMessage.foodCard(seg.resolvedFood!, noAiUsed: true));
      } else {
        anyAiNeeded = true;
      }
    }

    if (localMsgs.isNotEmpty) {
      await _appendMessagesStaggered(localMsgs, streamId);
    }

    if (anyAiNeeded) {
      if (_noAiKey) {
        _showAiLockCard(
          hint: parsed.segments
              .where((s) => !s.isResolved)
              .map((s) => s.rawInput)
              .join(', '),
        );
      } else {
        if (!mounted || _activeStreamId != streamId) return;
        setState(() => _isResolving = true);

        final aiFoods = await GeminiService.parseFoodSafe(text);
        if (!mounted || _activeStreamId != streamId) return;

        if (aiFoods.isNotEmpty) {
          final newFoods = aiFoods
              .where(
                (f) => !_messages.any(
                  (m) => m.food?.name.toLowerCase() == f.name.toLowerCase(),
                ),
              )
              .toList();
          _addToStackOrChat(newFoods, streamId);
        } else if (_messages.isEmpty || _messages.last.type == MsgType.user) {
          setState(
            () => _messages.add(
              ChatMessage.error(
                'Could not identify some items. Try searching manually.',
              ),
            ),
          );
        }
      }
    }
  }

  // ── Stack management ──────────────────────────────────────────────────────

  /// Routes AI candidates to either the swipeable stack (≥2 items) or directly
  /// into the chat list (single resolved item).
  void _addToStackOrChat(List<FoodItem> foods, String streamId) {
    if (!mounted) return;

    if (foods.length >= 2) {
      // Add to stack (capped at kStackMaxCards, FIFO)
      setState(() {
        for (final f in foods) {
          final msg = ChatMessage.foodCard(f);
          if (_cardStack.length >= kStackMaxCards) {
            _cardStack.removeAt(0); // remove oldest
          }
          _cardStack.add(msg);
        }
      });
    } else if (foods.length == 1) {
      // Single result → go directly to chat list
      final msgs = foods.map((f) => ChatMessage.foodCard(f)).toList();
      _appendMessagesStaggered(msgs, streamId);
    }
  }

  /// Called when user taps a stack card — opens quantity screen.
  /// On return (logged), clears the entire stack.
  void _onStackCardTapped(ChatMessage msg) {
    if (msg.food == null) return;
    HapticFeedback.lightImpact();

    // Record selection for confidence boost
    FoodKnowledgeResolver.recordSelection(msg.food!);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuantitySelectionScreen(baseFood: msg.food!),
      ),
    ).then((wasLogged) {
      if (!mounted) return;
      if (wasLogged == true) {
        // Clear entire stack — user made their choice
        setState(() => _cardStack.clear());
        _triggerDebouncedSave();
        _checkPop();
      }
    });
  }

  /// Called when user swipes a card away ("not now") — re-queues it after 2.
  void _onStackCardSwiped(ChatMessage msg) {
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _cardStack.remove(msg);
      // Re-add at the back so it comes around again
      _cardStack.add(msg);
    });
  }

  /// Called when user presses Deny on a stack card — removes permanently.
  void _onStackCardDenied(ChatMessage msg) {
    if (!mounted) return;
    HapticFeedback.lightImpact();
    setState(() => _cardStack.remove(msg));
  }

  /// Called when user presses Log or Edit on a stack card — same as tap.
  void _onStackCardLog(ChatMessage msg) => _onStackCardTapped(msg);

  void _onStackCardFav(ChatMessage msg) async {
    if (msg.food == null) return;
    HapticFeedback.lightImpact();
    await ref.read(foodActionsProvider).toggleFavorite(msg.food!);
    final favs = ref.read(favoritesProvider).value ?? [];
    final isFav = favs.any(
      (f) => f.name.toLowerCase() == msg.food!.name.toLowerCase(),
    );
    _showSnackbar(
      isFav
          ? '${msg.food!.name} removed from favourites'
          : '${msg.food!.name} saved to favourites',
    );
  }

  // ── Search ────────────────────────────────────────────────────────────────

  void _onSearchChanged(String val) async {
    _searchDebounce?.cancel();
    if (val.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
        _hasSearched = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _hasSearched = true;
    });

    _searchDebounce = Timer(const Duration(milliseconds: 500), () async {
      final customs = ref.read(customMealsProvider).value ?? [];
      final common = ref.read(commonFoodsProvider).value ?? [];
      final recents = ref.read(recentsProvider).value ?? [];
      final favs = ref.read(favoritesProvider).value ?? [];

      final result = await FoodSearchService.logSheetSearch(
        query: val,
        customMeals: customs,
        commonFoods: common,
        recents: recents,
        favorites: favs,
      );
      if (mounted) {
        setState(() {
          _searchResults = result.foods;
          _isSearching = false;
        });
      }
    });
  }

  void _onSearchFoodTapped(FoodItem food) {
    _searchController.clear();
    setState(() {
      _searchResults = [];
      _hasSearched = false;
      _isSearching = false;
    });
    // Record selection for confidence boost
    FoodKnowledgeResolver.recordSelection(food);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuantitySelectionScreen(baseFood: food),
      ),
    );
  }

  Future<void> _openBarcodeScanner() async {
    HapticFeedback.lightImpact();
    final food = await BarcodeScannerScreen.scan(context);
    if (!mounted) return;
    if (food != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuantitySelectionScreen(baseFood: food),
        ),
      );
    }
  }

  Future<void> _acceptFood(
    FoodItem food, {
    required String originalId,
    bool fromLogAll = false,
  }) async {
    // If called internally from Log All, we bypass the main _isLogging guard
    if ((_isLogging && !fromLogAll) ||
        _currentlyLoggingIds.contains(originalId)) {
      return;
    }

    if (!fromLogAll) setState(() => _isLogging = true);
    _currentlyLoggingIds.add(originalId);

    try {
      final msgIndex = _messages.indexWhere(
        (m) => m.food?.id == originalId && m.accepted == null,
      );
      if (msgIndex != -1) {
        final msg = _messages[msgIndex];

        if (msg.isCustomMealDraft && msg.draftIngredients != null) {
          final customs = ref.read(customMealsProvider).value ?? [];
          String finalName = food.name;
          int counter = 1;
          while (customs.any(
            (c) => c.name.toLowerCase() == finalName.toLowerCase(),
          )) {
            finalName = '${food.name} ($counter)';
            counter++;
          }

          final toLog = food.copyWith(
            name: finalName,
            isAiLogged: !msg.noAiUsed,
          );
          await ref.read(foodActionsProvider).logFood(toLog);

          final draft = CustomMealDraft(
            name: finalName,
            servings: 1,
            ingredients: msg.draftIngredients!,
            notes: '',
          );
          await CustomMealService.create(draft);
          if (!fromLogAll) _showSnackbar('Meal "$finalName" logged & saved');

          if (mounted) {
            setState(() {
              _messages[msgIndex] = _messages[msgIndex].copyAccepted(
                true,
                newFood: toLog,
              );
            });
          }
        } else {
          final toLog = food.copyWith(isAiLogged: !msg.noAiUsed);
          await ref.read(foodActionsProvider).logFood(toLog);
          if (mounted) {
            setState(() {
              _messages[msgIndex] = _messages[msgIndex].copyAccepted(true);
            });
          }
        }
      }

      ref.invalidate(nutritionProvider);
      ref.invalidate(dailyTotalsProvider);
      if (!fromLogAll) _checkPop();
    } catch (e) {
      if (mounted) _showSnackbar('Failed to log: $e', error: true);
    } finally {
      if (mounted) {
        _currentlyLoggingIds.remove(originalId);
        if (!fromLogAll) setState(() => _isLogging = false);
      }
    }
    if (!fromLogAll) _triggerDebouncedSave();
  }

  void _editFood(FoodItem food) {
    HapticFeedback.lightImpact();

    final msgIndex = _messages.indexWhere((m) => m.food?.id == food.id);
    final msg = msgIndex != -1 ? _messages[msgIndex] : null;

    if (msg != null && msg.isCustomMealDraft && msg.draftIngredients != null) {
      CustomMealFormScreen.push(
        context,
        draftName: food.name,
        draftIngredients: msg.draftIngredients,
      ).then((wasSaved) {
        if (!mounted || wasSaved != true) return;
        setState(() {
          if (msgIndex != -1) {
            _messages[msgIndex] = _messages[msgIndex].copyAccepted(true);
          }
        });
        _triggerDebouncedSave();
        _checkPop();
      });
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            QuantitySelectionScreen(baseFood: food, popToHome: false),
      ),
    ).then((wasLogged) {
      if (!mounted || wasLogged != true) return;
      setState(() {
        if (msgIndex != -1) {
          _messages[msgIndex] = _messages[msgIndex].copyAccepted(true);
        }
      });
      _triggerDebouncedSave();
      _checkPop();
    });
  }

  void _favFood(FoodItem food) async {
    HapticFeedback.lightImpact();
    await ref.read(foodActionsProvider).toggleFavorite(food);
    final favs = ref.read(favoritesProvider).value ?? [];
    final isFav = favs.any(
      (f) => f.name.toLowerCase() == food.name.toLowerCase(),
    );
    _showSnackbar(
      isFav
          ? '${food.name} removed from favourites'
          : '${food.name} saved to favourites',
    );
    _triggerDebouncedSave();
  }

  void _denyFood(FoodItem food) {
    HapticFeedback.lightImpact();
    setState(() {
      final idx = _messages.indexWhere(
        (m) => m.food?.id == food.id && m.accepted == null,
      );
      if (idx != -1) {
        _messages[idx] = _messages[idx].copyAccepted(false);
      }
    });
    _triggerDebouncedSave();
    _checkPop();
  }

  void _toggleListening() async {
    if (_isSending) return;

    if (!_isListening) {
      bool available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        HapticFeedback.mediumImpact();
        _speech.listen(
          onResult: (val) {
            setState(() => _inputController.text = val.recognizedWords);
            if (val.finalResult) {
              _toggleListening(); // Toggles off automatically
            }
          },
          listenFor: const Duration(seconds: 15),
          pauseFor: const Duration(seconds: 3),
          localeId: 'en_IN',
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
      if (_inputController.text.isNotEmpty) _sendMessage();
    }
  }

  void _pickImage() async {
    if (_isResolving) return;
    HapticFeedback.lightImpact();

    if (_noAiKey) {
      _showAiLockCard(hint: 'Identify food from photo');
      return;
    }

    final ImagePicker picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppTheme.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xxl)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: Space.s16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: Space.s8),
              Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: AppTheme.textDisabled,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
              ),
              const SizedBox(height: Space.s16),
              InsetGroup(
                separatorIndent: Space.s16 + 22 + Space.s12,
                children: [
                  GroupRow(
                    leading: Icon(
                      Icons.photo_camera_outlined,
                      color: AppTheme.textPrimary,
                      size: 22,
                    ),
                    title: 'Take Photo',
                    onTap: () =>
                        Navigator.pop(sheetContext, ImageSource.camera),
                  ),
                  GroupRow(
                    leading: Icon(
                      Icons.photo_library_outlined,
                      color: AppTheme.textPrimary,
                      size: 22,
                    ),
                    title: 'Choose from Gallery',
                    onTap: () =>
                        Navigator.pop(sheetContext, ImageSource.gallery),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    final XFile? image = await picker.pickImage(
      source: source,
      imageQuality: 85,
    );
    if (image != null) await _identifyImage(image.path);
  }

  /// Logs a workout described in chat and confirms it.
  Future<void> _logWorkoutFromChat(ParsedWorkout w) async {
    final logged = await ref.read(workoutLogProvider).quickLog(
      kind: w.kind,
      intensity: w.intensity,
      minutes: w.minutes,
      muscles: w.muscles,
      name: w.name,
    );
    if (!mounted) return;
    setState(() {
      _messages.add(
        ChatMessage.info(
          'Logged ${logged.name}: ${w.intensity.label.toLowerCase()} · '
          '${w.minutes} min · ≈${logged.caloriesBurned} kcal (estimate). '
          'Edit it on the workout page.',
        ),
      );
    });
    _scrollToBottom();
  }

  /// Sends a photo to Gemini and shows the identified foods as cards.
  Future<void> _identifyImage(String path) async {
    if (_noAiKey) {
      _showAiLockCard(hint: 'Identify food from photo');
      return;
    }
    final streamId = DateTime.now().millisecondsSinceEpoch.toString();
    _activeStreamId = streamId;

    setState(() {
      _isResolving = true;
      _messages.add(ChatMessage.user('Photo submitted'));
    });
    _scrollToBottom();

    try {
      final foods = await GeminiService.parseFoodFromImage(File(path));
      if (!mounted || _activeStreamId != streamId) return;

      if (foods.isNotEmpty) {
        _addToStackOrChat(foods, streamId);
      } else {
        setState(
          () => _messages.add(
            ChatMessage.error('Could not identify food from photo.'),
          ),
        );
      }
    } finally {
      if (mounted && _activeStreamId == streamId) {
        setState(() => _isResolving = false);
      }
    }
    _triggerDebouncedSave();
  }

  void _checkPop() {
    final pendingCount = _messages
        .where((m) => m.type == MsgType.foodCard && m.accepted == null)
        .length;
    // Embedded in the Chat tab there's no route of our own to pop.
    if (pendingCount == 0 && _cardStack.isEmpty && mounted && !widget.embedded) {
      Navigator.pop(context);
    }
  }

  void _logAll() async {
    if (_isLogging) return;

    final pending = _messages
        .where((m) => m.type == MsgType.foodCard && m.accepted == null)
        .toList();
    if (pending.isEmpty) return;

    setState(() => _isLogging = true);

    try {
      for (final msg in pending) {
        if (!mounted) break;
        if (msg.food != null && !_currentlyLoggingIds.contains(msg.food!.id)) {
          await _acceptFood(
            msg.food!,
            originalId: msg.food!.id,
            fromLogAll: true,
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLogging = false);
        _showSnackbar('All items logged');
        if (!widget.embedded) Navigator.pop(context);
      }
    }
    _triggerDebouncedSave();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showSnackbar(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        // Neutral theme snackbar; red only for failures.
        backgroundColor: error ? AppTheme.error : null,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(hasAiKeyProvider); // rebuild when the AI key is added or removed
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isSearchActive = _searchController.text.isNotEmpty;
    final favs = ref.watch(favoritesProvider).value ?? [];

    return Scaffold(
      backgroundColor: AppTheme.background,
      resizeToAvoidBottomInset: true,
      // The Chat tab already has a Search/Chat header.
      appBar: widget.embedded
          ? null
          : AppBar(title: const Text('Smart Logger')),
      body: Column(
        children: [

          // ── TOP SEARCH BAR WITH BARCODE ──────────────────────────────────
          if (!widget.embedded)
            Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.page,
              Space.s4,
              Space.page,
              0,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: AppTheme.text.body,
              decoration: InputDecoration(
                hintText: 'Search food…',
                hintStyle: AppTheme.text.body.copyWith(
                  color: AppTheme.textDisabled,
                ),
                prefixIcon: _isSearching
                    ? Padding(
                        padding: const EdgeInsets.all(Space.s12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      )
                    : Icon(
                        Icons.search_outlined,
                        color: AppTheme.textSecondary,
                        size: 20,
                      ),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSearchActive)
                      IconButton(
                        icon: Icon(
                          Icons.cancel_outlined,
                          color: AppTheme.textSecondary,
                          size: 18,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchResults = [];
                            _hasSearched = false;
                            _isSearching = false;
                          });
                        },
                      ),
                    IconButton(
                      icon: Icon(
                        Icons.qr_code_scanner_outlined,
                        color: AppTheme.textSecondary,
                        size: 20,
                      ),
                      onPressed: _openBarcodeScanner,
                      tooltip: 'Scan barcode',
                    ),
                  ],
                ),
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
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Space.s16,
                  vertical: Space.s12,
                ),
              ),
            ),
          ),

          const SizedBox(height: Space.s8),

          // ── MAIN CONTENT AREA ────────────────────────────────────────────
          Expanded(
            child: Consumer(
              builder: (context, ref, child) {
                final pendingCount = _messages
                    .where(
                      (m) => m.type == MsgType.foodCard && m.accepted == null,
                    )
                    .length;
                return Stack(
                  children: [
                    if (isSearchActive)
                      SearchResultsList(
                        results: _searchResults,
                        isLoading: _isSearching,
                        hasSearched: _hasSearched,
                        onTap: _onSearchFoodTapped,
                      )
                    else if (_cardStack.isNotEmpty)
                      // ── Stacked card deck ─────────────────────────────
                      Padding(
                        padding: const EdgeInsets.fromLTRB(Space.page, Space.s8, Space.page, Space.s8),
                        child: FoodCardStack(
                          queue: _cardStack,
                          favorites: favs,
                          onCardTapped: _onStackCardTapped,
                          onSwipeDismiss: _onStackCardSwiped,
                          onDeny: _onStackCardDenied,
                          onFav: _onStackCardFav,
                          onLog: _onStackCardLog,
                        ),
                      )
                    else if (_messages.isEmpty)
                      const EmptyChat()
                    else
                      ListView.builder(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          Space.page,
                          Space.s8,
                          Space.page,
                          // Room for the floating Log All button.
                          pendingCount >= 2
                              ? _logAllHeight + Space.s16 + Space.s8
                              : Space.s8,
                        ),
                        itemCount: _messages.length + (_isResolving ? 1 : 0),
                        itemBuilder: (_, i) {
                          if (i == _messages.length) {
                            return const RepaintBoundary(
                              child: TypingIndicator(),
                            );
                          }

                          final msg = _messages[i];
                          if (msg.type == MsgType.user) {
                            return RepaintBoundary(
                              child: UserBubble(text: msg.text!),
                            );
                          }
                          if (msg.type == MsgType.info) {
                            return InfoBubble(text: msg.text ?? '');
                          }

                          if (msg.type == MsgType.error) {
                            return ErrorBubble(text: msg.text!);
                          }

                          if (msg.type == MsgType.aiLock) {
                            return RepaintBoundary(
                              child: AiLockCard(
                                hint: msg.text,
                                onSignIn: () async {
                                  await AiKeyScreen.open(context);
                                  if (mounted) setState(() {});
                                },
                              ),
                            );
                          }

                          if (msg.type == MsgType.foodCard) {
                            final isFav = favs.any(
                              (f) =>
                                  f.name.toLowerCase() ==
                                  msg.food!.name.toLowerCase(),
                            );
                            return RepaintBoundary(
                              child: FoodCardMsg(
                                food: msg.food!,
                                accepted: msg.accepted,
                                isFavorite: isFav,
                                noAiUsed: msg.noAiUsed,
                                isCustomMealDraft: msg.isCustomMealDraft,
                                onAccept: (food) =>
                                    _acceptFood(food, originalId: msg.food!.id),
                                onEdit: () => _editFood(msg.food!),
                                onFav: () => _favFood(msg.food!),
                                onDeny: () => _denyFood(msg.food!),
                              ),
                            );
                          }
                          return const SizedBox();
                        },
                      ),

                    if (!isSearchActive && _cardStack.isEmpty && pendingCount >= 2)
                      Positioned(
                        bottom: Space.s8,
                        left: Space.page,
                        right: Space.page,
                        child: RepaintBoundary(
                          child: PrimaryButton(
                            onPressed: _logAll,
                            icon: Icons.done_all_rounded,
                            label: 'Log All ($pendingCount items)',
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),

          // ── BOTTOM NLP TEXT FIELD ────────────────────────────────────────
          Container(
            padding: EdgeInsets.fromLTRB(
              Space.page,
              Space.s8,
              Space.page,
              bottomInset > 0 ? bottomInset + Space.s8 : Space.s24,
            ),
            color: AppTheme.background,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isSearchActive)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.s8),
                    child: RepaintBoundary(
                      child: CommandButtonRow(
                        aiLocked: _noAiKey,
                        onCustomMeal: () {
                          _inputController.text = '/custommeal "" ';
                          _inputController.selection =
                              TextSelection.fromPosition(
                                const TextPosition(offset: 13),
                              );
                        },
                        onAiOnly: () {
                          if (_noAiKey) {
                            _showAiLockCard(hint: 'AI Search');
                            return;
                          }
                          _inputController.text = '/aionly ';
                          _inputController.selection =
                              TextSelection.fromPosition(
                                const TextPosition(offset: 8),
                              );
                        },
                      ),
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        onSubmitted: (_) => _sendMessage(),
                        style: AppTheme.text.body,
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: 3,
                        minLines: 1,
                        decoration: InputDecoration(
                          hintText: _isListening
                              ? 'Listening…'
                              : '"2 eggs, toast" or "heavy push 60 min"',
                          hintStyle: AppTheme.text.bodySecondary.copyWith(
                            color: _isListening
                                ? AppTheme.textSecondary
                                : AppTheme.textDisabled,
                          ),
                          filled: true,
                          fillColor: AppTheme.surface,
                          isDense: true,
                          // Capsule: radius is at least half the field height.
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Radii.xxl),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Radii.xxl),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Radii.xxl),
                            borderSide: BorderSide(
                              color: AppTheme.accent,
                              width: 1.5,
                            ),
                          ),
                          contentPadding: const EdgeInsets.fromLTRB(
                            Space.s16,
                            Space.s12,
                            Space.s4,
                            Space.s12,
                          ),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  Icons.photo_camera_outlined,
                                  color: AppTheme.textSecondary,
                                  size: 22,
                                ),
                                onPressed: _pickImage,
                                tooltip: 'Log from photo',
                                visualDensity: VisualDensity.compact,
                              ),
                              IconButton(
                                icon: Icon(
                                  // Filled while recording (selected state).
                                  _isListening
                                      ? Icons.mic
                                      : Icons.mic_none_outlined,
                                  color: _isListening
                                      ? AppTheme.textPrimary
                                      : AppTheme.textSecondary,
                                  size: 22,
                                ),
                                onPressed: _toggleListening,
                                tooltip: _isListening
                                    ? 'Stop and send'
                                    : 'Dictate',
                                visualDensity: VisualDensity.compact,
                              ),
                              const SizedBox(width: Space.s4),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.s8),
                    _buildSendButton(),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const double _logAllHeight = 50;

  /// Circular send button: orange only when there's something to send.
  Widget _buildSendButton() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _inputController,
      builder: (context, value, _) {
        final canSend = value.text.trim().isNotEmpty;
        return Semantics(
          button: true,
          label: 'Send',
          child: GestureDetector(
            onTap: canSend ? _sendMessage : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: Space.s48,
              height: Space.s48,
              decoration: BoxDecoration(
                color: canSend ? AppTheme.accent : AppTheme.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_upward_rounded,
                color: canSend ? AppTheme.onAccent : AppTheme.textDisabled,
                size: 22,
              ),
            ),
          ),
        );
      },
    );
  }

  void _showAiLockCard({String? hint}) {
    if (mounted) {
      setState(() {
        _messages.add(ChatMessage.aiLock(hint: hint));
        _isResolving = false;
      });
    }
    _triggerDebouncedSave();
    _scrollToBottom();
  }
}
