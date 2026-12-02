import 'dart:convert';
import 'dart:developer' as dev;

import 'package:shared_preferences/shared_preferences.dart';

import 'package:fitme/core/storage/local_store.dart';

/// One-time import of data saved by the old guest mode (`guest_*` keys) into
/// [LocalStore]. Data that only lived in Firestore under an account is not
/// recoverable here; the app no longer talks to Firebase.
class LegacyDataImport {
  LegacyDataImport._();

  static const _doneKey = 'legacy_guest_import_done';

  static const _logs = 'guest_nutrition_logs';
  static const _customs = 'guest_custom_meals';
  static const _favorites = 'guest_favorites';
  static const _recents = 'guest_recents';
  static const _profile = 'guest_profile';
  static const _fitPoints = 'guest_fitpoints';

  static Future<void> runOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_doneKey) ?? false) return;

    try {
      await _importList(prefs, _logs, StoreKeys.logs, byName: false);
      await _importList(prefs, _customs, StoreKeys.customMeals, byName: true);
      await _importList(prefs, _favorites, StoreKeys.favorites, byName: true);
      await _importList(prefs, _recents, StoreKeys.recents, byName: true);

      final profile = prefs.getString(_profile);
      if (profile != null &&
          await LocalStore.getDoc(StoreKeys.profile) == null) {
        await LocalStore.setDoc(
          StoreKeys.profile,
          Map<String, dynamic>.from(jsonDecode(profile) as Map),
        );
      }

      for (final k in [_logs, _customs, _favorites, _recents, _profile, _fitPoints]) {
        await prefs.remove(k);
      }
      await prefs.setBool(_doneKey, true);
      dev.log('[LegacyDataImport] guest data imported', name: 'Storage');
    } catch (e) {
      // Leave the flag unset so the next launch retries.
      dev.log('[LegacyDataImport] failed: $e', name: 'Storage');
    }
  }

  static Future<void> _importList(
    SharedPreferences prefs,
    String oldKey,
    String collection, {
    required bool byName,
  }) async {
    final rows = prefs.getStringList(oldKey);
    if (rows == null || rows.isEmpty) return;
    final entries = <String, Map<String, dynamic>>{};
    for (final s in rows) {
      final m = Map<String, dynamic>.from(jsonDecode(s) as Map);
      final id = byName
          ? (m['name'] as String? ?? '').toLowerCase().trim().replaceAll(' ', '_')
          : (m['id'] as String? ?? '${entries.length}');
      if (id.isEmpty) continue;
      entries[id] = m;
    }
    await LocalStore.putAll(collection, entries);
  }
}
