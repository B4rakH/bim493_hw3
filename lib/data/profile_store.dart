import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Same limit as the Firestore security rules enforce on `sender`.
const maxNicknameLength = 30;

/// Returns an error message for an invalid nickname, or null if it is valid.
String? validateNickname(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Please enter a nickname';
  if (name.length > maxNicknameLength) {
    return 'Max $maxNicknameLength characters';
  }
  return null;
}

/// Local, per-device user profile: the chosen nickname and a random tag.
/// Abstract so widget tests can use an in-memory fake.
abstract class ProfileStore {
  Future<String?> getNickname();

  Future<void> setNickname(String nickname);

  /// 4 lowercase hex chars, generated once per device and then kept forever.
  Future<String> getTag();
}

class SharedPrefsProfileStore implements ProfileStore {
  SharedPrefsProfileStore({SharedPreferencesAsync? prefs})
    : _prefs = prefs ?? SharedPreferencesAsync();

  static const _nicknameKey = 'nickname';
  static const _tagKey = 'device_tag';

  final SharedPreferencesAsync _prefs;

  @override
  Future<String?> getNickname() => _prefs.getString(_nicknameKey);

  @override
  Future<void> setNickname(String nickname) =>
      _prefs.setString(_nicknameKey, nickname);

  @override
  Future<String> getTag() async {
    final saved = await _prefs.getString(_tagKey);
    if (saved != null) return saved;
    final tag = Random.secure()
        .nextInt(0x10000)
        .toRadixString(16)
        .padLeft(4, '0');
    await _prefs.setString(_tagKey, tag);
    return tag;
  }
}
