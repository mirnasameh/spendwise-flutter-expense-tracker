import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/app_constants.dart';

/// Local guest session model and profile summary used by the UI.
class LocalUserSession {
  final String name;
  final String email;
  final bool isLoggedIn;
  final bool isCloudUser;

  const LocalUserSession({
    required this.name,
    required this.email,
    required this.isLoggedIn,
    this.isCloudUser = false,
  });

  static const LocalUserSession empty = LocalUserSession(
    name: '',
    email: '',
    isLoggedIn: false,
  );

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'isLoggedIn': isLoggedIn,
      'isCloudUser': isCloudUser,
    };
  }

  factory LocalUserSession.fromMap(Map<String, dynamic> map) {
    return LocalUserSession(
      name: (map['name'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      isLoggedIn: (map['isLoggedIn'] as bool?) ?? false,
      isCloudUser: (map['isCloudUser'] as bool?) ?? false,
    );
  }
}

/// Centralized local persistence abstraction over [SharedPreferences].
/// Keeps all UI screens and providers decoupled from SharedPreferences directly.
class LocalStorageService {
  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<List<Map<String, dynamic>>> readJsonList(String key) async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {
      return [];
    }
    return [];
  }

  Future<void> writeJsonList(
    String key,
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await _getPrefs();
    await prefs.setString(key, jsonEncode(items));
  }

  Future<Set<String>> readStringSet(String key) async {
    final prefs = await _getPrefs();
    final list = prefs.getStringList(key);
    return list == null ? <String>{} : list.toSet();
  }

  Future<void> writeStringSet(String key, Set<String> values) async {
    final prefs = await _getPrefs();
    await prefs.setStringList(key, values.toList());
  }

  Future<LocalUserSession> readUserSession() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(AppConstants.userSessionStorageKey);
    if (raw == null || raw.isEmpty) return LocalUserSession.empty;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return LocalUserSession.fromMap(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      return LocalUserSession.empty;
    }
    return LocalUserSession.empty;
  }

  Future<void> saveUserSession(LocalUserSession session) async {
    final prefs = await _getPrefs();
    await prefs.setString(
      AppConstants.userSessionStorageKey,
      jsonEncode(session.toMap()),
    );
  }

  Future<void> clearUserSession() async {
    final prefs = await _getPrefs();
    await prefs.remove(AppConstants.userSessionStorageKey);
  }

  Future<void> removeKey(String key) async {
    final prefs = await _getPrefs();
    await prefs.remove(key);
  }
}
