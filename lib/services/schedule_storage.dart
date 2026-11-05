import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:uilock/models/schedule.dart';

/// Saves and loads the session list with Hive.
/// The box must be opened in main() before this class is used.
class ScheduleStorage {
  static const boxName = 'uilock';
  static const _key = 'sessions';

  static Box get _box => Hive.box(boxName);

  /// Reads all saved sessions. A damaged entry is skipped, not fatal.
    static List<Schedule> loadAll() {
    final raw = _box.get(_key);
    debugPrint('HIVE load: raw = $raw');
    if (raw == null) return [];

    final result = <Schedule>[];
    for (final item in raw as List) {
      try {
        result.add(Schedule.fromMap(Map<String, dynamic>.from(item as Map)));
      } catch (e) {
        debugPrint('Skipped a damaged saved session: $e');
      }
    }
    debugPrint('HIVE load: ${result.length} sessions');
    return result;
  }

  static Future<void> saveAll(List<Schedule> sessions) async {
    try {
      await _box.put(_key, sessions.map((s) => s.toMap()).toList());
      debugPrint('HIVE save: ${sessions.length} sessions');
    } catch (e) {
      debugPrint('HIVE save FAILED: $e');
    }
  }
}