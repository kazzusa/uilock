import '../models/schedule.dart';

class Occurrence {
  final Schedule session;
  final DateTime start;
  final DateTime end;
  const Occurrence(this.session, this.start, this.end);
}

// The same rules are in SessionStore.kt. Change both together.
class SessionChecker {
  SessionChecker._();

  static Schedule? findActive(List<Schedule> schedules, DateTime now) {
    for (final session in schedules) {
      if (isActive(session, now)) return session;
    }
    return null;
  }

  static bool isActive(Schedule session, DateTime now) {
    if (!session.isEnabled) return false;
    final skip = session.skipUntil;
    if (skip != null && now.isBefore(skip)) return false;

    return isWithin(
      startMinutes: session.startMinutes,
      endMinutes: session.endMinutes,
      days: session.days,
      now: now,
    );
  }

  static bool isWithin({
    required int startMinutes,
    required int endMinutes,
    required Set<int> days,
    required DateTime now,
  }) {
    if (startMinutes == endMinutes) return false;

    final nowMinutes = now.hour * 60 + now.minute;

    final today = now.weekday % 7;
    final yesterday = (today + 6) % 7;

    if (startMinutes < endMinutes) {
      return days.contains(today) &&
          nowMinutes >= startMinutes &&
          nowMinutes < endMinutes;
    }

    return (days.contains(today) && nowMinutes >= startMinutes) ||
        (days.contains(yesterday) && nowMinutes < endMinutes);
  }

  static List<Occurrence> occurrences(Schedule session, DateTime now) {
    if (session.startMinutes == session.endMinutes || session.days.isEmpty) {
      return const [];
    }
    final result = <Occurrence>[];
    for (var offset = -1; offset <= 7; offset++) {
      final date = DateTime(now.year, now.month, now.day + offset);
      if (!session.days.contains(date.weekday % 7)) continue;
      final start = DateTime(
        date.year,
        date.month,
        date.day,
        session.start.hour,
        session.start.minute,
      );
      final end = start.add(Duration(minutes: session.lengthMinutes));
      result.add(Occurrence(session, start, end));
    }
    return result;
  }

  static Occurrence? currentOccurrence(Schedule session, DateTime now) {
    for (final o in occurrences(session, now)) {
      if (!now.isBefore(o.start) && now.isBefore(o.end)) return o;
    }
    return null;
  }

  static Occurrence? nextStart(List<Schedule> schedules, DateTime now) {
    Occurrence? best;
    for (final s in schedules) {
      if (!s.isEnabled) continue;
      for (final o in occurrences(s, now)) {
        if (o.start.isAfter(now) && (best == null || o.start.isBefore(best.start))) {
          best = o;
        }
      }
    }
    return best;
  }

  static DateTime? nextChange(List<Schedule> schedules, DateTime now) {
    DateTime? best;
    void consider(DateTime t) {
      if (t.isAfter(now) && (best == null || t.isBefore(best!))) best = t;
    }

    for (final s in schedules) {
      if (!s.isEnabled) continue;
      final skip = s.skipUntil;
      if (skip != null) consider(skip);
      for (final o in occurrences(s, now)) {
        consider(o.start);
        consider(o.end);
      }
    }
    return best;
  }
}
