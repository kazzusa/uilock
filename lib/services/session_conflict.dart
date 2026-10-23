import 'package:flutter/material.dart';
import 'package:uilock/models/schedule.dart';

/// Finds saved sessions that overlap with a session the user is trying to save.
class SessionConflict {
  SessionConflict._(); // only used through its methods

  static const _minutesPerDay = 24 * 60;
  static const _minutesPerWeek = 7 * _minutesPerDay;

  /// Returns every saved session that overlaps with the given window and days.
  /// An empty list means there is no conflict.
  ///
  /// [ignore] is the session being edited, so it is not compared with itself.
  static List<Schedule> find({
    required TimeOfDay start,
    required TimeOfDay end,
    required Set<int> days,
    required List<Schedule> existing,
    Schedule? ignore,
  }) {
    final candidate = _weeklyRanges(
      start.hour * 60 + start.minute,
      end.hour * 60 + end.minute,
      days,
    );

    final conflicts = <Schedule>[];
    for (final other in existing) {
      if (identical(other, ignore)) continue;

      final otherRanges = _weeklyRanges(
        other.start.hour * 60 + other.start.minute,
        other.end.hour * 60 + other.end.minute,
        other.days,
      );

      if (_anyOverlap(candidate, otherRanges)) conflicts.add(other);
    }
    return conflicts;
  }

  /// Turns a session into time ranges on one shared weekly timeline.
  /// The timeline counts minutes from Sunday 00:00 (0) to Saturday 24:00 (10080).
  ///
  /// A session with 3 chosen days becomes 3 ranges. Overnight sessions
  /// (22:00 to 6:00) simply run past midnight into the next day. A range that
  /// runs past Saturday midnight continues at the start of the week.
  static List<_Range> _weeklyRanges(int startMin, int endMin, Set<int> days) {
    // A session with the same start and end has no length.
    if (startMin == endMin) return const [];

    final length = endMin > startMin
        ? endMin - startMin
        : endMin + _minutesPerDay - startMin; // overnight

    final ranges = <_Range>[];
    for (final day in days) {
      final begin = day * _minutesPerDay + startMin;
      final finish = begin + length;

      if (finish <= _minutesPerWeek) {
        ranges.add(_Range(begin, finish));
      } else {
        // Runs past Saturday midnight: split into two pieces.
        ranges.add(_Range(begin, _minutesPerWeek));
        ranges.add(_Range(0, finish - _minutesPerWeek));
      }
    }
    return ranges;
  }

  static bool _anyOverlap(List<_Range> a, List<_Range> b) {
    for (final x in a) {
      for (final y in b) {
        if (x.overlaps(y)) return true;
      }
    }
    return false;
  }
}

/// A stretch of time on the weekly timeline. The end minute is not included,
/// so a session ending at 14:00 does not conflict with one starting at 14:00.
class _Range {
  final int start;
  final int end;

  const _Range(this.start, this.end);

  bool overlaps(_Range other) => start < other.end && other.start < end;
}