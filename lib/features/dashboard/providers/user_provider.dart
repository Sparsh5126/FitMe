import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/core/storage/local_store.dart';

/// The single on-device user profile.
class ProfileRepository {
  ProfileRepository._();

  static Future<UserProfile?> get() async {
    final data = await LocalStore.getDoc(StoreKeys.profile);
    return data == null ? null : UserProfile.fromMap(data);
  }

  static Stream<UserProfile?> watch() => LocalStore.watchDoc(
    StoreKeys.profile,
  ).map((data) => data == null ? null : UserProfile.fromMap(data));

  /// Replaces the whole profile.
  static Future<void> save(UserProfile profile) =>
      LocalStore.setDoc(StoreKeys.profile, profile.toMap());

  /// Updates individual fields (e.g. streak counters, dynamic goals).
  static Future<void> update(Map<String, dynamic> fields) =>
      LocalStore.mergeDoc(StoreKeys.profile, fields);

  /// Raw profile map, for fields that aren't on [UserProfile].
  static Future<Map<String, dynamic>> raw() async =>
      await LocalStore.getDoc(StoreKeys.profile) ?? <String, dynamic>{};
}

/// `null` until onboarding has saved a profile.
final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  return ProfileRepository.watch();
});
