import 'package:flutter/foundation.dart' show kDebugMode;

/// Temporary sign-in for testing until Firebase Authentication (Phase 4).
///
/// These are made-up values, not a real account. They only work in debug
/// builds, so a release build has no built-in way in. Delete this file when
/// real sign-in lands.
class DemoAccount {
  static const String email = 'demo@unstalk.test';
  static const String password = 'Unstalk-demo-1';

  static bool matches(String enteredEmail, String enteredPassword) =>
      kDebugMode &&
      enteredEmail.trim().toLowerCase() == email &&
      enteredPassword == password;
}
