import 'dart:math';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import '../models/schedule.dart';
import 'android_bridge.dart';
import 'hive_storage_service.dart';
import 'session_checker.dart';
import 'settings_service.dart';
import 'wallpaper_store.dart';

class ScheduleManager extends ChangeNotifier {
  ScheduleManager(this._storage, this._settings) {
    _settings.addListener(_syncNative);
  }

  final KeyValueStore _storage;
  final SettingsService _settings;

  String? _uid;
  List<Schedule> _schedules = const [];

  List<Schedule> get schedules => _schedules;

  String? get uid => _uid;

  static String _keyFor(String uid) => 'sessions_$uid';

  Future<void> load(String uid) async {
    _uid = uid;
    var list = _readList(uid);

    if (uid != 'guest' && list.isEmpty && _storage.read(_keyFor(uid)) == null) {
      final guestList = _readList('guest');
      if (guestList.isNotEmpty) {
        list = [
          for (final s in guestList)
            s.copyWith(wallpaperPath: await WallpaperStore.moveTo(s.wallpaperPath, uid)),
        ];
        await _storage.delete(_keyFor('guest'));
      }
    }

    _schedules = _sorted(list);
    await _persist();
    WallpaperStore.cleanUp(uid, _schedules.map((s) => s.wallpaperPath));
  }

  Future<void> unload() async {
    _uid = null;
    _schedules = const [];
    notifyListeners();
    await _syncNative();
  }

  List<Schedule> _readList(String uid) {
    final raw = _storage.read(_keyFor(uid));
    if (raw is! List) return [];
    final result = <Schedule>[];
    for (final item in raw) {
      try {
        if (item is Map) result.add(Schedule.fromJson(item.cast<String, dynamic>()));
      } catch (e) {
        if (kDebugMode) debugPrint('Skipped a damaged session: $e');
      }
    }
    return result;
  }

  static List<Schedule> _sorted(List<Schedule> list) =>
      List.unmodifiable([...list]..sort((a, b) => a.startMinutes.compareTo(b.startMinutes)));

  Future<void> _persist() async {
    notifyListeners();
    final uid = _uid;
    if (uid == null) return;
    await _storage.write(_keyFor(uid), [for (final s in _schedules) s.toJson()]);
    await _syncNative();
  }

  Future<void> _syncNative() => AndroidBridge.syncSessions(
        _schedules,
        warningMinutes: _settings.warningMinutes,
        armed: _uid != null,
      );

  Schedule? byId(String id) {
    for (final s in _schedules) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<Schedule> getActiveSchedules() => [for (final s in _schedules) if (s.isEnabled) s];

  static String newId() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
  }

  Future<void> addSchedule(Schedule schedule) {
    _schedules = _sorted([..._schedules, schedule]);
    return _persist();
  }

  Future<void> updateSchedule(Schedule updated) async {
    final old = byId(updated.id);
    if (old == null) return;
    final timesChanged = old.startMinutes != updated.startMinutes ||
        old.endMinutes != updated.endMinutes ||
        !setEquals(old.days, updated.days);
    final next = timesChanged ? updated.copyWith(clearSkip: true) : updated;

    _schedules = _sorted([for (final s in _schedules) s.id == next.id ? next : s]);
    await _persist();
    if (old.wallpaperPath != next.wallpaperPath) {
      await WallpaperStore.delete(old.wallpaperPath);
    }
  }

  Future<void> deleteSchedule(String id) async {
    final old = byId(id);
    _schedules = _sorted([for (final s in _schedules) if (s.id != id) s]);
    await _persist();
    await WallpaperStore.delete(old?.wallpaperPath);
  }

  Future<void> toggleActive(String id, bool enabled) async {
    final old = byId(id);
    if (old == null) return;
    await updateSchedule(old.copyWith(isEnabled: enabled, clearSkip: true));
  }

  Future<void> endEarly(String id) async {
    final old = byId(id);
    if (old == null) return;
    final run = SessionChecker.currentOccurrence(old, clock.now());
    if (run == null) return;
    _schedules = _sorted([
      for (final s in _schedules) s.id == id ? s.copyWith(skipUntil: run.end) : s,
    ]);
    await _persist();
  }

  Future<void> deleteAll() async {
    final old = _schedules;
    _schedules = const [];
    await _persist();
    for (final s in old) {
      await WallpaperStore.delete(s.wallpaperPath);
    }
  }

  @override
  void dispose() {
    _settings.removeListener(_syncNative);
    super.dispose();
  }
}
