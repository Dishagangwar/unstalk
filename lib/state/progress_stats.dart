/// One recorded moment, as written by the native layer. Holds no usernames.
class ProgressEvent {
  final DateTime time;
  final String type;
  const ProgressEvent(this.time, this.type);

  static const shown = 'SHOWN';
  static const pauseStarted = 'PAUSE_STARTED';
  static const pauseCompleted = 'PAUSE_COMPLETED';
  static const takeMeBack = 'TAKE_ME_BACK';
  static const continueAnyway = 'CONTINUE_ANYWAY';
  static const walkedAway = 'WALKED_AWAY';
}

/// Numbers shown on the Progress screen, computed from recorded events.
///
/// Definitions are deliberately plain and are repeated in the UI:
///  - caught:          times the card appeared (a listed username was searched)
///  - pausesCompleted: the 30-second pause ran to the end
///  - wentBack:        user chose "Take me back"
///  - continuedAnyway: user chose "Continue anyway"
///  - walkedAway:      user left the search themselves while the card showed
///  - daysProtected:   calendar days (today included) since protection began
///  - calmStreakDays:  full days since the last "Continue anyway", or since
///                     protection began if there never was one
/// None of these claims that behaviour changed; they only count what happened.
class ProgressStats {
  final int caught;
  final int pausesStarted;
  final int pausesCompleted;
  final int wentBack;
  final int continuedAnyway;
  final int walkedAway;
  final bool protectionStarted;
  final int daysProtected;
  final int calmStreakDays;

  /// Oldest first; the last entry is today.
  final List<DateTime> last7Days;
  final List<int> caughtLast7;

  const ProgressStats({
    required this.caught,
    required this.pausesStarted,
    required this.pausesCompleted,
    required this.wentBack,
    required this.continuedAnyway,
    required this.walkedAway,
    required this.protectionStarted,
    required this.daysProtected,
    required this.calmStreakDays,
    required this.last7Days,
    required this.caughtLast7,
  });

  bool get hasEvents => caught > 0;
  bool get hasEventsThisWeek => caughtLast7.any((c) => c > 0);

  static int _dayDiff(DateTime from, DateTime to) {
    // UTC dates avoid daylight-saving making a "day" 23 or 25 hours long.
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    final d = b.difference(a).inDays;
    return d < 0 ? 0 : d;
  }

  static ProgressStats compute({
    required List<ProgressEvent> events,
    required int protectionSinceMs,
    required DateTime now,
  }) {
    int count(String type) => events.where((e) => e.type == type).length;

    final started = protectionSinceMs > 0;
    final since = DateTime.fromMillisecondsSinceEpoch(protectionSinceMs);

    var daysProtected = 0;
    var streak = 0;
    if (started) {
      daysProtected = _dayDiff(since, now) + 1;
      // Only slips inside the current protected period count.
      var baseline = since;
      for (final e in events) {
        if (e.type == ProgressEvent.continueAnyway &&
            !e.time.isBefore(since) &&
            e.time.isAfter(baseline)) {
          baseline = e.time;
        }
      }
      streak = _dayDiff(baseline, now);
    }

    final days = [
      for (var back = 6; back >= 0; back--)
        DateTime(now.year, now.month, now.day - back),
    ];
    final perDay = [
      for (final d in days)
        events
            .where((e) =>
                e.type == ProgressEvent.shown &&
                e.time.year == d.year &&
                e.time.month == d.month &&
                e.time.day == d.day)
            .length,
    ];

    return ProgressStats(
      caught: count(ProgressEvent.shown),
      pausesStarted: count(ProgressEvent.pauseStarted),
      pausesCompleted: count(ProgressEvent.pauseCompleted),
      wentBack: count(ProgressEvent.takeMeBack),
      continuedAnyway: count(ProgressEvent.continueAnyway),
      walkedAway: count(ProgressEvent.walkedAway),
      protectionStarted: started,
      daysProtected: daysProtected,
      calmStreakDays: streak,
      last7Days: days,
      caughtLast7: perDay,
    );
  }
}
