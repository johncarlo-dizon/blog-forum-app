import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  User? get currentUser => _supabase.auth.currentUser;
  bool get isLoggedIn => currentUser != null;

  String? errorMessage;
  bool isLoading = false;

  AuthProvider() {
    // Listen to Supabase's own auth stream so we notify listeners
    // (and go_router) whenever the user logs in or out.
    _supabase.auth.onAuthStateChange.listen((_) {
      notifyListeners();
    });
  }

  Future<bool> register(String email, String password) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _supabase.auth.signUp(email: email, password: password);
      isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      errorMessage = _mapAuthError(e.message);
      isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      errorMessage = 'Something went wrong. Please try again.';
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _supabase.auth.signInWithPassword(email: email, password: password);
      isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      errorMessage = _mapAuthError(e.message);
      isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      errorMessage = 'Something went wrong. Please try again.';
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  String _mapAuthError(String rawMessage) {
    final msg = rawMessage.toLowerCase();

    if (msg.contains('invalid login credentials')) {
      return 'Incorrect email or password. Please try again.';
    }
    if (msg.contains('user already registered')) {
      return 'An account with this email already exists. Try logging in instead.';
    }
    if (msg.contains('password should be at least')) {
      return 'Password must be at least 6 characters.';
    }
    if (msg.contains('unable to validate email') ||
        msg.contains('invalid email')) {
      return 'Please enter a valid email address.';
    }
    if (msg.contains('email rate limit') || msg.contains('too many requests')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }

    // Fallback: show the raw message so nothing gets silently swallowed
    return rawMessage;
  }

  Future<void> logout() async {
    await _supabase.auth.signOut();
    notifyListeners();
  }
}
