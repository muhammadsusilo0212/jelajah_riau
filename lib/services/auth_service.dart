import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Manages local user registration, login session, and profile updates
/// persisted via [SharedPreferences].
class AuthService {
  static const _accountsKey = 'auth_accounts_v1';
  static const _sessionEmailKey = 'auth_session_email_v1';

  static const _defaultEmail = 'admin@jelajahriau.id';
  static const _defaultPassword = 'admin123';
  static const _defaultName = 'admin';

  Future<Map<String, Map<String, String>>> _loadAccounts(
    SharedPreferences prefs,
  ) async {
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) {
      final seeded = <String, Map<String, String>>{
        _defaultEmail: {
          'name': _defaultName,
          'password': _defaultPassword,
        },
      };
      await prefs.setString(_accountsKey, jsonEncode(seeded));
      return seeded;
    }

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (key, value) => MapEntry(
        key,
        Map<String, String>.from(value as Map),
      ),
    );
  }

  Future<UserProfile?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_sessionEmailKey);
    if (email == null || email.isEmpty) return null;

    final accounts = await _loadAccounts(prefs);
    final account = accounts[email];
    if (account == null) return null;

    return UserProfile(
      name: account['name'] ?? _defaultName,
      email: email,
    );
  }

  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final accounts = await _loadAccounts(prefs);

    final account = accounts[normalizedEmail];
    if (account == null) {
      throw const AuthException('Email belum terdaftar');
    }
    if (account['password'] != password) {
      throw const AuthException('Password salah');
    }

    await prefs.setString(_sessionEmailKey, normalizedEmail);
    return UserProfile(
      name: account['name'] ?? normalizedEmail.split('@').first,
      email: normalizedEmail,
    );
  }

  Future<UserProfile> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim();

    final prefs = await SharedPreferences.getInstance();
    final accounts = await _loadAccounts(prefs);

    if (accounts.containsKey(normalizedEmail)) {
      throw const AuthException('Email sudah terdaftar');
    }

    accounts[normalizedEmail] = {
      'name': trimmedName,
      'password': password,
    };

    await prefs.setString(_accountsKey, jsonEncode(accounts));
    await prefs.setString(_sessionEmailKey, normalizedEmail);

    return UserProfile(name: trimmedName, email: normalizedEmail);
  }

  Future<UserProfile> updateDisplayName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) {
      throw const AuthException('Nama tidak boleh kosong');
    }

    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_sessionEmailKey);
    if (email == null) {
      throw const AuthException('Sesi login tidak ditemukan');
    }

    final accounts = await _loadAccounts(prefs);
    final account = accounts[email];
    if (account != null) {
      account['name'] = trimmed;
      await prefs.setString(_accountsKey, jsonEncode(accounts));
    }

    return UserProfile(name: trimmed, email: email);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionEmailKey);
  }
}
