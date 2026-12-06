import 'package:flutter/foundation.dart';

/// In-memory app state for the UI phase.
///
/// Phase 4 replaces this with Firestore, and Phase 5 mirrors [accounts] to the
/// Kotlin accessibility service. The seed values below are SAMPLE DATA so the
/// dashboard looks like the design; they are not real progress.
class AppState extends ChangeNotifier {
  bool protectionOn = true;
  final List<String> accounts = ['sample.account', 'another.sample', 'demo_user'];

  // SAMPLE DATA (see note above).
  int daysProtected = 7;
  final List<int> weekCalmMinutes = [20, 35, 15, 50, 40, 65, 55];

  static final RegExp _usernameRule = RegExp(r'^[a-z0-9._]{1,30}$');

  /// Returns null when [raw] is a valid, new Instagram username; otherwise an
  /// error message for the form field.
  String? validateUsername(String raw) {
    final u = normalize(raw);
    if (u.isEmpty) return 'Enter an Instagram username';
    if (!_usernameRule.hasMatch(u)) {
      return 'Use letters, numbers, dots and underscores (max 30)';
    }
    if (accounts.contains(u)) return 'Already on your list';
    return null;
  }

  String normalize(String raw) {
    var u = raw.trim().toLowerCase();
    if (u.startsWith('@')) u = u.substring(1);
    return u;
  }

  void setProtection(bool value) {
    protectionOn = value;
    notifyListeners();
  }

  void addAccount(String raw) {
    if (validateUsername(raw) != null) return;
    accounts.add(normalize(raw));
    notifyListeners();
  }

  void removeAccount(String username) {
    accounts.remove(username);
    notifyListeners();
  }
}

final AppState appState = AppState();
