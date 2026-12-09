import 'package:flutter/material.dart' show TimeOfDay;
import 'package:uilock/models/schedule.dart';

class SessionConflict {
  SessionConflict._();

  static const _minutesPerDay = 24 * 60;
  static const _minutesPerWeek = 7 * _minutesPerDay;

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
      if (ignore != null && other.id == ignore.id) continue;

      final otherRanges = _weeklyRanges(
        other.startMinutes,
        other.endMinutes,
        other.days,
      );

      if (_anyOverlap(candidate, otherRanges)) conflicts.add(other);
    }
    return conflicts;
  }

  static List<_Range> _weeklyRanges(int startMin, int endMin, Set<int> days) {
    if (startMin == endMin) return const [];

    final length = endMin > startMin
        ? endMin - startMin
        : endMin + _minutesPerDay - startMin;

    final ranges = <_Range>[];
    for (final day in days) {
      final begin = day * _minutesPerDay + startMin;
      final finish = begin + length;

      if (finish <= _minutesPerWeek) {
        ranges.add(_Range(begin, finish));
      } else {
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

class _Range {
  final int start;
  final int end;

  const _Range(this.start, this.end);

  bool overlaps(_Range other) => start < other.end && other.start < end;
}