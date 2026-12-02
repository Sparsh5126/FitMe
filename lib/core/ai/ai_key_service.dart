import 'dart:developer' as dev;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// The user's own Gemini API key.
///
/// The key is entered once, kept in the platform keystore (Android Keystore /
/// iOS Keychain) and held in memory after [load], so AI calls never wait on
/// storage. It is sent only to Google's Generative Language API, in the
/// `x-goog-api-key` header rather than the URL, so it doesn't end up in URL
/// logs. It is never written to SharedPreferences, logs or analytics.
class AiKeyService {
  AiKeyService._();

  static const _storageKey = 'gemini_api_key';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static String? _cached;

  /// Current key, or `null` if none is set. Call [load] at startup first.
  static String? get key => _cached;
  static bool get hasKey => (_cached ?? '').isNotEmpty;

  /// Headers for a Gemini REST call made with the user's key.
  static Map<String, String> headers() => {
    'Content-Type': 'application/json',
    'x-goog-api-key': _cached ?? '',
  };

  static Future<void> load() async {
    try {
      _cached = await _storage.read(key: _storageKey);
    } catch (e) {
      // A corrupted keystore entry shouldn't stop the app from starting.
      dev.log('[AiKeyService] read failed: ${e.runtimeType}', name: 'AI');
      _cached = null;
    }
  }

  static Future<void> save(String key) async {
    final trimmed = key.trim();
    await _storage.write(key: _storageKey, value: trimmed);
    _cached = trimmed;
  }

  static Future<void> clear() async {
    await _storage.delete(key: _storageKey);
    _cached = null;
  }

  /// Checks a key with one cheap call (list models) before saving it, so a
  /// typo is caught at setup instead of at the first meal log.
  static Future<KeyCheck> verify(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return KeyCheck.invalid;
    try {
      final res = await http
          .get(
            Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models?pageSize=1',
            ),
            headers: {'x-goog-api-key': trimmed},
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return KeyCheck.ok;
      if (res.statusCode == 400 ||
          res.statusCode == 401 ||
          res.statusCode == 403) {
        return KeyCheck.invalid;
      }
      return KeyCheck.unreachable;
    } catch (_) {
      return KeyCheck.unreachable;
    }
  }
}

enum KeyCheck { ok, invalid, unreachable }

/// Optional personal key for the USDA FoodData Central search.
///
/// Without one, search uses api.data.gov's shared `DEMO_KEY`, which is
/// rate-limited per IP but needs no setup. A personal key (free at
/// api.data.gov/signup) lifts the limit. Like the Gemini key it lives in the
/// platform keystore, never in app assets.
class UsdaKeyService {
  UsdaKeyService._();

  static const demoKey = 'DEMO_KEY';
  static const _storageKey = 'usda_api_key';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static String? _cached;

  static bool get hasPersonalKey => (_cached ?? '').isNotEmpty;

  /// The key to send: the personal one if saved, otherwise [demoKey].
  static String get key => hasPersonalKey ? _cached! : demoKey;

  static Future<void> load() async {
    try {
      _cached = await _storage.read(key: _storageKey);
    } catch (e) {
      dev.log('[UsdaKeyService] read failed: ${e.runtimeType}', name: 'AI');
      _cached = null;
    }
  }

  static Future<void> save(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return clear();
    await _storage.write(key: _storageKey, value: trimmed);
    _cached = trimmed;
  }

  static Future<void> clear() async {
    await _storage.delete(key: _storageKey);
    _cached = null;
  }
}

/// Whether an AI key is set. Watch this to show or hide AI features.
class AiKeyNotifier extends Notifier<bool> {
  @override
  bool build() => AiKeyService.hasKey;

  Future<void> save(String key) async {
    await AiKeyService.save(key);
    state = AiKeyService.hasKey;
  }

  Future<void> clear() async {
    await AiKeyService.clear();
    state = false;
  }
}

final hasAiKeyProvider = NotifierProvider<AiKeyNotifier, bool>(
  AiKeyNotifier.new,
);
