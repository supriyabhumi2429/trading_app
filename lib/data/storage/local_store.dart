import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin JSON key-value wrapper over [SharedPreferences].
///
/// Corrupt or unexpected data is treated as missing, so a bad write can never
/// stop the app from starting.
class LocalStore {
  LocalStore(this._prefs);

  static Future<LocalStore> open() async =>
      LocalStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  Map<String, Object?>? readJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, Object?> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  Future<void> writeJson(String key, Map<String, Object?> value) =>
      _prefs.setString(key, jsonEncode(value));
}
