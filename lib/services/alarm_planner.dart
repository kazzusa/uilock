import 'package:flutter/foundation.dart';
import 'package:uilock/models/schedule.dart';
import 'package:uilock/services/android_bridge.dart';
 
/// Works out when sessions will start and gives the list to the Android side,
/// which keeps ONE alarm set for the next start (also after a restart).
/// Call [update] every time the session list changes and when the app starts.
class AlarmPlanner {
  AlarmPlanner._(); // only used through its methods
 
  /// Every moment in the next [days] days (after [now]) when an enabled
  /// session starts, sorted from the earliest. At most [limit] entries.
  static List<DateTime> upcomingStarts(
    List<Schedule> sessions,
    DateTime now, {
    int days = 14,
    int limit = 100,
  }) {
    final starts = <DateTime>{}; // a Set, so equal times appear only once
 
    for (final s in sessions) {
      if (!s.isEnabled) continue; // disabled sessions never start
      if (s.start == s.end) continue; // start equal to end never runs
 
      for (var offset = 0; offset < days; offset++) {
        final candidate = DateTime(
          now.year,
          now.month,
          now.day + offset,
          s.start.hour,
          s.start.minute,
        );
        // Dart: Monday 1 ... Sunday 7. UILock: Sunday 0 ... Saturday 6.
        if (!s.days.contains(candidate.weekday % 7)) continue;
        if (!candidate.isAfter(now)) continue; // already in the past
        starts.add(candidate);
      }
    }
 
    final sorted = starts.toList()..sort();
    return sorted.length > limit ? sorted.sublist(0, limit) : sorted;
  }
 
  /// Sends the upcoming start times to Android, which sets the alarm.
  /// Returns "scheduled", "none", "needs_permission" or "error".
  static Future<String> update(List<Schedule> sessions) async {
    try {
      final starts = upcomingStarts(sessions, DateTime.now());
      final answer = await AndroidBridge.saveStartTimes(
        starts.map((d) => d.millisecondsSinceEpoch).toList(),
      );
      debugPrint(
        'ALARM $answer, ${starts.length} start times saved, '
        'next: ${starts.isEmpty ? 'none' : starts.first}',
      );
      return answer;
    } catch (e) {
      debugPrint('ALARM update failed: $e');
      return 'error';
    }
  }
}