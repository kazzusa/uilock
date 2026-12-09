import 'dart:math';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:uilock/models/app_info.dart';
import 'package:uilock/models/schedule.dart';
import 'package:uilock/services/session_checker.dart';
import 'package:uilock/services/session_conflict.dart';
import 'package:uilock/theme/app_theme.dart';

DateTime mon(int h, [int m = 0]) => DateTime(2026, 12, 7, h, m);

Schedule session({
  String id = 'a',
  int startH = 5,
  int startM = 0,
  int endH = 14,
  int endM = 0,
  Set<int> days = const {1},
  bool enabled = true,
  DateTime? skipUntil,
}) =>
    Schedule(
      id: id,
      name: 'Study',
      start: TimeOfDay(hour: startH, minute: startM),
      end: TimeOfDay(hour: endH, minute: endM),
      days: days,
      isEnabled: enabled,
      skipUntil: skipUntil,
    );

void main() {
  group('SessionChecker.isActive', () {
    test('same-day session: start counts, end does not', () {
      final s = session();
      expect(SessionChecker.isActive(s, mon(4, 59)), isFalse);
      expect(SessionChecker.isActive(s, mon(5, 0)), isTrue);
      expect(SessionChecker.isActive(s, mon(13, 59)), isTrue);
      expect(SessionChecker.isActive(s, mon(14, 0)), isFalse);
    });

    test('only on chosen days', () {
      final s = session(days: {2});
      expect(SessionChecker.isActive(s, mon(6)), isFalse);
      expect(SessionChecker.isActive(s, mon(6).add(const Duration(days: 1))), isTrue);
    });

    test('overnight session belongs to the day it starts', () {
      final s = session(startH: 22, endH: 6, days: {1});
      expect(SessionChecker.isActive(s, mon(23)), isTrue);
      final tuesday1am = DateTime(2026, 12, 8, 1);
      expect(SessionChecker.isActive(s, tuesday1am), isTrue);
      expect(SessionChecker.isActive(s, mon(1)), isFalse);
    });

    test('disabled and ended-early sessions are not active', () {
      expect(SessionChecker.isActive(session(enabled: false), mon(6)), isFalse);
      expect(SessionChecker.isActive(session(skipUntil: mon(14)), mon(6)), isFalse);
      expect(
        SessionChecker.isActive(session(skipUntil: mon(14)), mon(6).add(const Duration(days: 7))),
        isTrue,
      );
    });

    test('same start and end never runs', () {
      expect(SessionChecker.isActive(session(startH: 5, endH: 5), mon(5)), isFalse);
    });
  });

  group('SessionChecker.nextChange', () {
    test('before, during and after a run', () {
      final list = [session()];
      expect(SessionChecker.nextChange(list, mon(4)), mon(5));
      expect(SessionChecker.nextChange(list, mon(6)), mon(14));
      expect(SessionChecker.nextChange(list, mon(15)), mon(5).add(const Duration(days: 7)));
    });

    test('overnight end is the next morning', () {
      final list = [session(startH: 22, endH: 6)];
      expect(SessionChecker.nextChange(list, mon(23)), DateTime(2026, 12, 8, 6));
    });

    test('ignores disabled sessions; null when nothing will change', () {
      expect(SessionChecker.nextChange([session(enabled: false)], mon(4)), isNull);
      expect(SessionChecker.nextChange(const [], mon(4)), isNull);
    });
  });

  test('isActive and currentOccurrence always agree (random times)', () {
    final rnd = Random(42);
    for (var i = 0; i < 300; i++) {
      final days = {for (var d = 0; d < 7; d++) if (rnd.nextBool()) d};
      final s = session(
        startH: rnd.nextInt(24),
        startM: rnd.nextInt(60),
        endH: rnd.nextInt(24),
        endM: rnd.nextInt(60),
        days: days,
      );
      final t = mon(0).add(Duration(minutes: rnd.nextInt(7 * 24 * 60)));
      expect(
        SessionChecker.isActive(s, t),
        SessionChecker.currentOccurrence(s, t) != null,
        reason: '${s.toJson()} at $t',
      );
    }
  });

  group('SessionConflict', () {
    test('overlap is found, back-to-back is fine', () {
      final existing = [session(id: 'x', startH: 9, endH: 12, days: {1, 3})];
      expect(
        SessionConflict.find(
          start: const TimeOfDay(hour: 11, minute: 0),
          end: const TimeOfDay(hour: 13, minute: 0),
          days: {3},
          existing: existing,
        ),
        hasLength(1),
      );
      expect(
        SessionConflict.find(
          start: const TimeOfDay(hour: 12, minute: 0),
          end: const TimeOfDay(hour: 13, minute: 0),
          days: {1},
          existing: existing,
        ),
        isEmpty,
      );
    });

    test('Saturday night overlaps Sunday morning (week wrap)', () {
      final existing = [session(id: 'x', startH: 22, endH: 6, days: {6})];
      expect(
        SessionConflict.find(
          start: const TimeOfDay(hour: 5, minute: 0),
          end: const TimeOfDay(hour: 7, minute: 0),
          days: {0},
          existing: existing,
        ),
        hasLength(1),
      );
    });

    test('a session never conflicts with itself while editing', () {
      final s = session(id: 'x');
      expect(
        SessionConflict.find(
          start: s.start,
          end: s.end,
          days: s.days,
          existing: [s],
          ignore: s.copyWith(name: 'Renamed'),
        ),
        isEmpty,
      );
    });
  });

  group('Schedule JSON (Hive)', () {
    test('round trip keeps everything', () {
      final s = Schedule(
        id: 'abc',
        name: 'Deep work',
        start: const TimeOfDay(hour: 22, minute: 30),
        end: const TimeOfDay(hour: 6, minute: 15),
        days: {0, 6},
        isEnabled: false,
        shortcutApps: const [AppInfo(appName: 'Notes', packageName: 'com.notes')],
        wallpaperPath: '/data/x/wallpapers/guest/wp.jpg',
        skipUntil: DateTime(2026, 12, 8, 6, 15),
      );
      final back = Schedule.fromJson(s.toJson());
      expect(back.toJson(), s.toJson());
      expect(back.isOvernight, isTrue);
      expect(back.lengthMinutes, 7 * 60 + 45);
    });

    test('bad values are cleaned instead of crashing', () {
      final s = Schedule.fromJson({
        'id': 'z',
        'start': 99999,
        'end': -5,
        'days': [1, 9, 'x', 3],
        'apps': [
          {'name': 'A', 'packageName': 'a'},
          {'name': 'B', 'packageName': 'b'},
          {'name': 'C', 'packageName': 'c'},
          {'name': 'D', 'packageName': 'd'},
        ],
      });
      expect(s.days, {1, 3});
      expect(s.startMinutes, 24 * 60 - 1);
      expect(s.endMinutes, 0);
      expect(s.shortcutApps, hasLength(Schedule.maxShortcuts));
      expect(s.name, 'Session');
    });
  });

  test('TimeText.days gives short labels', () {
    expect(TimeText.days({0, 1, 2, 3, 4, 5, 6}), 'Every Day');
    expect(TimeText.days({1, 2, 3, 4, 5}), 'Weekdays');
    expect(TimeText.days({0, 6}), 'Weekends');
    expect(TimeText.days({3}), 'Every Wednesday');
    expect(TimeText.days({0, 1, 3}), 'Mon, Wed, Sun');
  });
}
