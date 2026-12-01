import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden in main()');
});

final authStorageServiceProvider = Provider<AuthStorageService>((ref) {
  return AuthStorageService(ref.watch(sharedPreferencesProvider));
});

class AuthStorageService {
  AuthStorageService(this._prefs, {this._secureStorage});

  final SharedPreferences _prefs;
  final FlutterSecureStorage? _secureStorage;
  String? _cachedToken;

  static const _tokenKey = 'yukdiet_access_token';
  static const _userKey = 'yukdiet_auth_user';
  static const _quietStartKey = 'yukdiet_quiet_start';
  static const _quietEndKey = 'yukdiet_quiet_end';
  static const _snoozeDateKey = 'yukdiet_recal_snooze_at';
  static const _snoozeDeltaKey = 'yukdiet_recal_snooze_delta';

  Future<void> init() async {
    final secure = _secureStorage;
    if (secure == null) return;
    try {
      final stored = await secure.read(key: _tokenKey);
      if (stored != null && stored.isNotEmpty) {
        _cachedToken = stored;
        if (_prefs.containsKey(_tokenKey)) {
          await _prefs.remove(_tokenKey);
        }
        return;
      }
      final legacy = _prefs.getString(_tokenKey);
      if (legacy != null && legacy.isNotEmpty) {
        _cachedToken = legacy;
        await secure.write(key: _tokenKey, value: legacy);
        await _prefs.remove(_tokenKey);
      }
    } catch (_) {}
  }

  String? getToken() {
    if (_cachedToken != null && _cachedToken!.isNotEmpty) {
      return _cachedToken;
    }
    if (_secureStorage == null) {
      return _prefs.getString(_tokenKey);
    }
    return null;
  }

  Future<void> saveToken(String token) async {
    _cachedToken = token;
    final secure = _secureStorage;
    if (secure != null) {
      await secure.write(key: _tokenKey, value: token);
      if (_prefs.containsKey(_tokenKey)) {
        await _prefs.remove(_tokenKey);
      }
    } else {
      await _prefs.setString(_tokenKey, token);
    }
  }

  Map<String, dynamic>? getUserJson() {
    final raw = _prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUserJson(Map<String, dynamic> user) async {
    await _prefs.setString(_userKey, jsonEncode(user));
  }

  Future<void> clearSession() async {
    _cachedToken = null;
    try {
      await _secureStorage?.delete(key: _tokenKey);
    } catch (_) {}
    await _prefs.remove(_tokenKey);
    await _prefs.remove(_userKey);
  }

  (String start, String end) getQuietHours() {
    return (
      _prefs.getString(_quietStartKey) ?? '22:00',
      _prefs.getString(_quietEndKey) ?? '06:00',
    );
  }

  Future<void> saveQuietHours(String start, String end) async {
    await _prefs.setString(_quietStartKey, start);
    await _prefs.setString(_quietEndKey, end);
  }

  (DateTime? snoozedAt, double? deltaKg) getRecalibrationSnooze() {
    final iso = _prefs.getString(_snoozeDateKey);
    final delta = _prefs.getDouble(_snoozeDeltaKey);
    return (iso != null ? DateTime.tryParse(iso) : null, delta);
  }

  Future<void> saveRecalibrationSnooze(double deltaKg) async {
    await _prefs.setString(_snoozeDateKey, DateTime.now().toIso8601String());
    await _prefs.setDouble(_snoozeDeltaKey, deltaKg);
  }

  Future<void> clearRecalibrationSnooze() async {
    await _prefs.remove(_snoozeDateKey);
    await _prefs.remove(_snoozeDeltaKey);
  }
}
