import 'package:flutter_test/flutter_test.dart';
import 'package:unstalk/state/progress_stats.dart';

ProgressEvent _e(DateTime t, String type) => ProgressEvent(t, type);

void main() {
  final now = DateTime(2026, 12, 6, 15, 30);
  int ms(DateTime d) => d.millisecondsSinceEpoch;

  test('no history: everything is zero and nothing is invented', () {
    final s = ProgressStats.compute(events: [], protectionSinceMs: 0, now: now);
    expect(s.caught, 0);
    expect(s.protectionStarted, isFalse);
    expect(s.daysProtected, 0);
    expect(s.calmStreakDays, 0);
    expect(s.hasEvents, isFalse);
    expect(s.caughtLast7, List.filled(7, 0));
    expect(s.last7Days.last, DateTime(2026, 12, 6));
  });

  test('protection started today counts as day 1 with a 0-day streak', () {
    final s = ProgressStats.compute(
      events: [],
      protectionSinceMs: ms(DateTime(2026, 12, 6, 9)),
      now: now,
    );
    expect(s.daysProtected, 1);
    expect(s.calmStreakDays, 0);
  });

  test('streak runs from protection start when there was never a slip', () {
    final s = ProgressStats.compute(
      events: [_e(DateTime(2026, 12, 3, 10), ProgressEvent.shown)],
      protectionSinceMs: ms(DateTime(2026, 12, 1, 8)),
      now: now,
    );
    expect(s.daysProtected, 6); // Dec 1..6 inclusive
    expect(s.calmStreakDays, 5);
  });

  test('"Continue anyway" resets the streak to that day', () {
    final s = ProgressStats.compute(
      events: [
        _e(DateTime(2026, 12, 2, 10), ProgressEvent.continueAnyway),
        _e(DateTime(2026, 12, 4, 21), ProgressEvent.continueAnyway),
      ],
      protectionSinceMs: ms(DateTime(2026, 12, 1, 8)),
      now: now,
    );
    expect(s.calmStreakDays, 2); // Dec 4 -> Dec 6
    expect(s.continuedAnyway, 2);
  });

  test('a slip from before the current protected period is ignored', () {
    final s = ProgressStats.compute(
      events: [_e(DateTime(2026, 11, 20), ProgressEvent.continueAnyway)],
      protectionSinceMs: ms(DateTime(2026, 12, 1, 8)),
      now: now,
    );
    expect(s.calmStreakDays, 5);
  });

  test('counts each outcome separately and fills the 7-day chart', () {
    final s = ProgressStats.compute(
      events: [
        _e(DateTime(2026, 12, 6, 10), ProgressEvent.shown),
        _e(DateTime(2026, 12, 6, 10), ProgressEvent.pauseStarted),
        _e(DateTime(2026, 12, 6, 10), ProgressEvent.pauseCompleted),
        _e(DateTime(2026, 12, 6, 10), ProgressEvent.takeMeBack),
        _e(DateTime(2026, 12, 5, 22), ProgressEvent.shown),
        _e(DateTime(2026, 12, 5, 22), ProgressEvent.walkedAway),
        _e(DateTime(2026, 11, 1, 22), ProgressEvent.shown), // outside the week
      ],
      protectionSinceMs: ms(DateTime(2026, 11, 1)),
      now: now,
    );
    expect(s.caught, 3);
    expect(s.pausesStarted, 1);
    expect(s.pausesCompleted, 1);
    expect(s.wentBack, 1);
    expect(s.walkedAway, 1);
    expect(s.caughtLast7, [0, 0, 0, 0, 0, 1, 1]); // Dec 5 and Dec 6
    expect(s.hasEventsThisWeek, isTrue);
  });

  test('day counting is unaffected by a daylight-saving change', () {
    // 2026-03-29 is a DST change in Europe; the diff must still be whole days.
    final s = ProgressStats.compute(
      events: [],
      protectionSinceMs: ms(DateTime(2026, 3, 28, 12)),
      now: DateTime(2026, 3, 30, 12),
    );
    expect(s.daysProtected, 3);
    expect(s.calmStreakDays, 2);
  });
}
