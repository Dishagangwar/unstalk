import 'package:flutter/foundation.dart';
import '../native/native_bridge.dart';
import 'progress_stats.dart';

/// App state for the UI.
///
/// The avoid-list, the protection switch and the intervention history are
/// persisted on the device by the native layer and read/written by the
/// accessibility service, so they survive restarts and need no network.
/// Phase 4 will additionally sync them to Firestore.
class AppState extends ChangeNotifier {
  bool protectionOn = true;
  bool accessibilityEnabled = false;
  bool sirenOn = true;
  final List<String> accounts = [];

  List<ProgressEvent> _events = [];
  int _protectionSinceMs = 0;

  /// Real numbers computed from recorded events (never sample data).
  ProgressStats get stats => ProgressStats.compute(
        events: _events,
        protectionSinceMs: _protectionSinceMs,
        now: DateTime.now(),
      );

  static final RegExp _usernameRule = RegExp(r'^[a-z0-9._]{1,30}$');

  /// Loads the saved list/switch/history from the device and checks the permission.
  Future<void> load() async {
    final saved = await NativeBridge.getTargets();
    if (saved != null) {
      accounts
        ..clear()
        ..addAll(saved);
    }
    protectionOn = await NativeBridge.getProtection() ?? protectionOn;
    sirenOn = await NativeBridge.getSiren() ?? sirenOn;
    accessibilityEnabled = await NativeBridge.isAccessibilityEnabled();
    await _loadProgress();
    notifyListeners();
  }

  Future<void> _loadProgress() async {
    _events = await NativeBridge.getEvents() ?? _events;
    _protectionSinceMs = await NativeBridge.getProtectionSince();
  }

  /// Re-reads the history (new interventions happen while the app is closed).
  Future<void> refreshProgress() async {
    await _loadProgress();
    notifyListeners();
  }

  /// Re-checks the accessibility permission (call when the app resumes).
  Future<void> refreshAccessibility() async {
    final enabled = await NativeBridge.isAccessibilityEnabled();
    if (enabled != accessibilityEnabled) {
      accessibilityEnabled = enabled;
      notifyListeners();
    }
  }

  /// Deletes all recorded interventions from this device.
  Future<void> clearHistory() async {
    await NativeBridge.clearHistory();
    await refreshProgress();
  }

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
    NativeBridge.setProtection(value).then((_) => refreshProgress());
  }

  void setSiren(bool value) {
    sirenOn = value;
    notifyListeners();
    NativeBridge.setSiren(value);
  }

  void addAccount(String raw) {
    if (validateUsername(raw) != null) return;
    accounts.add(normalize(raw));
    notifyListeners();
    NativeBridge.setTargets(List.of(accounts)).then((_) => refreshProgress());
  }

  void removeAccount(String username) {
    accounts.remove(username);
    notifyListeners();
    NativeBridge.setTargets(List.of(accounts)).then((_) => refreshProgress());
  }
}

final AppState appState = AppState();
