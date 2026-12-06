import 'package:flutter/services.dart';
import '../state/progress_stats.dart';

/// Dart side of the "com.unstalk/native" channel (see MainActivity.kt).
///
/// Every call degrades gracefully when the native side isn't there (widget
/// tests, desktop, hot-restart races): reads return null/false and writes are
/// ignored, so the UI never crashes because of the bridge.
class NativeBridge {
  static const MethodChannel _channel = MethodChannel('com.unstalk/native');

  static Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// The saved avoid-list, or null if the native layer isn't available.
  static Future<List<String>?> getTargets() async {
    final raw = await _call<List<Object?>>('getTargets');
    return raw?.whereType<String>().toList();
  }

  static Future<void> setTargets(List<String> targets) =>
      _call<void>('setTargets', {'targets': targets});

  static Future<bool?> getProtection() => _call<bool>('getProtection');

  static Future<void> setProtection(bool on) =>
      _call<void>('setProtection', {'on': on});

  static Future<bool> isAccessibilityEnabled() async =>
      (await _call<bool>('isAccessibilityEnabled')) ?? false;

  static Future<void> openAccessibilitySettings() =>
      _call<void>('openAccessibilitySettings');

  static Future<bool?> getSiren() => _call<bool>('getSiren');

  static Future<void> setSiren(bool on) => _call<void>('setSiren', {'on': on});

  /// Plays the siren once so the user can check the volume. Returns false if
  /// it was muted (phone on silent/vibrate) or couldn't play.
  static Future<bool> previewSiren() async =>
      (await _call<bool>('previewSiren')) ?? false;

  /// Recorded interventions (no usernames), oldest first.
  static Future<List<ProgressEvent>?> getEvents() async {
    final raw = await _call<List<Object?>>('getEvents');
    if (raw == null) return null;
    final events = <ProgressEvent>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final t = item['t'];
      final type = item['type'];
      if (t is int && type is String) {
        events.add(ProgressEvent(DateTime.fromMillisecondsSinceEpoch(t), type));
      }
    }
    return events;
  }

  /// Epoch millis when the current protected period began; 0 if not protecting.
  static Future<int> getProtectionSince() async =>
      (await _call<int>('getProtectionSince')) ?? 0;

  static Future<void> clearHistory() => _call<void>('clearHistory');
}
