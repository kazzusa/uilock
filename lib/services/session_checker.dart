import '../models/schedule.dart';

/// Decides which saved session (if any) is running at a given moment.
/// This class only answers questions. It does not touch the screen.
class SessionChecker {
  SessionChecker._(); // not meant to be created, only used through its methods

  /// Returns the first enabled session that is running at [now],
  /// or null when no session is running.
  static Schedule? findActive(List<Schedule> schedules, DateTime now) {
    for (final session in schedules) {
      if (isActive(session, now)) return session;
    }
    return null;
  }

  /// True when [session] is enabled and [now] falls inside its time window
  /// on one of its chosen days.
  static bool isActive(Schedule session, DateTime now) {
    if (!session.isEnabled) return false;

    return isWithin(
      startMinutes: session.start.hour * 60 + session.start.minute,
      endMinutes: session.end.hour * 60 + session.end.minute,
      days: session.days,
      now: now,
    );
  }

  /// The pure logic, written with plain numbers.
  ///
  /// Times are "minutes since midnight" (5:00 = 300, 14:00 = 840).
  /// Days use the app's numbering: 0 = Sunday ... 6 = Saturday.
  static bool isWithin({
    required int startMinutes,
    required int endMinutes,
    required Set<int> days,
    required DateTime now,
  }) {
    // A session with the same start and end has no length, so it never runs.
    if (startMinutes == endMinutes) return false;

    final nowMinutes = now.hour * 60 + now.minute;

    // Dart: Monday = 1 ... Sunday = 7. The app: Sunday = 0 ... Saturday = 6.
    final today = now.weekday % 7;
    final yesterday = (today + 6) % 7;

    if (startMinutes < endMinutes) {
      // Same-day session, for example 5:00 to 14:00.
      // The start minute counts, the end minute does not.
      return days.contains(today) &&
          nowMinutes >= startMinutes &&
          nowMinutes < endMinutes;
    }

    // Overnight session, for example 22:00 to 6:00.
    // It belongs to the day it STARTS on, so after midnight the check
    // looks at yesterday's day.
    return (days.contains(today) && nowMinutes >= startMinutes) ||
        (days.contains(yesterday) && nowMinutes < endMinutes);
  }
}
