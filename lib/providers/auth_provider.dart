import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Simple local authentication provider.
///
/// This is a self-contained mock auth system: it stores a per-device
/// "account book" of email/password pairs in SharedPreferences, so the app
/// is usable without any backend. Replace [login]/[register]/[logout]
/// bodies with Firebase Auth or your own API calls when you're ready —
/// the rest of the app only talks to this provider, never to storage
/// directly, so the swap is isolated to this file.
class AuthProvider extends ChangeNotifier {
  static const _currentUserKey = 'current_user_email';
  static const _usersBookKey = 'registered_users_book';

  String? _currentUserEmail;
  bool _isLoading = true;
  String? _errorMessage;

  String? get currentUserEmail => _currentUserEmail;
  bool get isAuthenticated => _currentUserEmail != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AuthProvider() {
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUserEmail = prefs.getString(_currentUserKey);
    _isLoading = false;
    notifyListeners();
  }

  Future<Map<String, String>> _loadUsersBook(SharedPreferences prefs) async {
    final raw = prefs.getStringList(_usersBookKey) ?? [];
    final Map<String, String> book = {};
    for (final entry in raw) {
      final parts = entry.split('::');
      if (parts.length == 2) book[parts[0]] = parts[1];
    }
    return book;
  }

  Future<void> _saveUsersBook(
      SharedPreferences prefs, Map<String, String> book) async {
    final list = book.entries.map((e) => '${e.key}::${e.value}').toList();
    await prefs.setStringList(_usersBookKey, list);
  }

  /// Registers a new local account. Returns true on success.
  Future<bool> register(String email, String password) async {
    _errorMessage = null;
    final prefs = await SharedPreferences.getInstance();
    final book = await _loadUsersBook(prefs);
    final normalizedEmail = email.trim().toLowerCase();

    if (book.containsKey(normalizedEmail)) {
      _errorMessage = 'An account with this email already exists.';
      notifyListeners();
      return false;
    }

    book[normalizedEmail] = password;
    await _saveUsersBook(prefs, book);
    await prefs.setString(_currentUserKey, normalizedEmail);
    _currentUserEmail = normalizedEmail;
    notifyListeners();
    return true;
  }

  /// Logs in against locally stored credentials. Returns true on success.
  Future<bool> login(String email, String password) async {
    _errorMessage = null;
    final prefs = await SharedPreferences.getInstance();
    final book = await _loadUsersBook(prefs);
    final normalizedEmail = email.trim().toLowerCase();

    if (!book.containsKey(normalizedEmail)) {
      _errorMessage = 'No account found for this email. Please register.';
      notifyListeners();
      return false;
    }
    if (book[normalizedEmail] != password) {
      _errorMessage = 'Incorrect password. Please try again.';
      notifyListeners();
      return false;
    }

    await prefs.setString(_currentUserKey, normalizedEmail);
    _currentUserEmail = normalizedEmail;
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
    _currentUserEmail = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
