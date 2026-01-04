import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider for authentication state management.
/// Handles login/logout state persistence.
class AuthProvider extends ChangeNotifier {
  bool _isLoggedIn = false;
  bool _isLoading = true;
  String? _errorMessage;

  // Getters
  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;

  AuthProvider() {
    _loadAuthState();
  }

  /// Load authentication state from SharedPreferences
  Future<void> _loadAuthState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isLoggedIn = prefs.getBool('mr_is_logged_in') ?? false;
    } catch (e) {
      debugPrint('AuthProvider._loadAuthState error: $e');
      _errorMessage = 'Failed to load auth state: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Login the user
  Future<void> login() async {
    try {
      _isLoggedIn = true;
      notifyListeners();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('mr_is_logged_in', true);
    } catch (e) {
      _errorMessage = 'Failed to save login state: $e';
      notifyListeners();
    }
  }

  /// Logout the user
  Future<void> logout() async {
    try {
      _isLoggedIn = false;
      notifyListeners();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('mr_is_logged_in', false);
    } catch (e) {
      _errorMessage = 'Failed to save logout state: $e';
      notifyListeners();
    }
  }

  /// Clear any error messages
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
