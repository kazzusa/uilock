import 'package:flutter/material.dart';

/// One saved schedule (session). This is what the home screen keeps in its list.
class Schedule {
  /// The name of the saved session, e.g. "Study time".
  String name;

  TimeOfDay start;
  TimeOfDay end;

  /// 0 = Sunday, 1 = Monday, ... 6 = Saturday
  Set<int> days;

  /// Controls the status bar on the saved card.
  /// true  = green bar (schedule is active)
  /// false = red bar (schedule is disabled)
  bool isEnabled;

  Schedule({
    required this.name,
    required this.start,
    required this.end,
    required this.days,
    this.isEnabled = true,
  });

  /// Turns the session into a plain Map that Hive can store.
  Map<String, dynamic> toMap() => {
        'name': name,
        'startHour': start.hour,
        'startMinute': start.minute,
        'endHour': end.hour,
        'endMinute': end.minute,
        'days': (days.toList()..sort()),
        'isEnabled': isEnabled,
      };

  /// Rebuilds a session from a Map that was read from Hive.
  factory Schedule.fromMap(Map<String, dynamic> map) {
    return Schedule(
      name: map['name'] as String,
      start: TimeOfDay(
        hour: map['startHour'] as int,
        minute: map['startMinute'] as int,
      ),
      end: TimeOfDay(
        hour: map['endHour'] as int,
        minute: map['endMinute'] as int,
      ),
      days: (map['days'] as List).map((d) => d as int).toSet(),
      isEnabled: map['isEnabled'] as bool,
    );
  }
}