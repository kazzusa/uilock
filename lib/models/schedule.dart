// saved schedule model

import 'package:flutter/material.dart' show TimeOfDay;

import 'app_info.dart';

class Schedule {
  final String id; // id for every sessions
  final String name;
  final TimeOfDay start;
  final TimeOfDay end;
  final Set<int> days;

  final bool isEnabled;
  final List<AppInfo> shortcutApps;
  final String? wallpaperPath;
  final DateTime? skipUntil;

  static const maxShortcuts = 3;
  static const maxNameLength = 30;

  const Schedule({
    required this.id,
    required this.name,
    required this.start,
    required this.end,
    required this.days,
    this.isEnabled = true,
    this.shortcutApps = const [],
    this.wallpaperPath,
    this.skipUntil,
  });

  int get startMinutes => start.hour * 60 + start.minute;
  int get endMinutes => end.hour * 60 + end.minute;
  bool get isOvernight => endMinutes < startMinutes; // allows after midnight sessions

  int get lengthMinutes =>
      isOvernight ? endMinutes + 24 * 60 - startMinutes : endMinutes - startMinutes;

  Schedule copyWith({
    String? name,
    TimeOfDay? start,
    TimeOfDay? end,
    Set<int>? days,
    bool? isEnabled,
    List<AppInfo>? shortcutApps,
    String? wallpaperPath,
    bool clearWallpaper = false,
    DateTime? skipUntil,
    bool clearSkip = false,
  }) {
    return Schedule(
      id: id,
      name: name ?? this.name,
      start: start ?? this.start,
      end: end ?? this.end,
      days: days ?? this.days,
      isEnabled: isEnabled ?? this.isEnabled,
      shortcutApps: shortcutApps ?? this.shortcutApps,
      wallpaperPath: clearWallpaper ? null : (wallpaperPath ?? this.wallpaperPath),
      skipUntil: clearSkip ? null : (skipUntil ?? this.skipUntil),
    );
  }

// things that are sent to Hive
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'start': startMinutes,
        'end': endMinutes,
        'days': (days.toList()..sort()),
        'enabled': isEnabled,
        'apps': [for (final app in shortcutApps) app.toJson()],
        'wallpaper': wallpaperPath,
        'skipUntil': skipUntil?.millisecondsSinceEpoch,
      };

// things that are sent to Android
  Map<String, dynamic> toNativeJson() => {
        'id': id,
        'name': name,
        'start': startMinutes,
        'end': endMinutes,
        'days': (days.toList()..sort()),
        'enabled': isEnabled,
        'skipUntil': skipUntil?.millisecondsSinceEpoch ?? 0,
      };


  factory Schedule.fromJson(Map<String, dynamic> json) {
    TimeOfDay time(Object? minutes) {
      final m = (minutes as num).toInt().clamp(0, 24 * 60 - 1);
      return TimeOfDay(hour: m ~/ 60, minute: m % 60);
    }

    final skip = json['skipUntil'];
    return Schedule(
      id: json['id'] as String,
      name: (json['name'] as String? ?? 'Session'),
      start: time(json['start']),
      end: time(json['end']),
      days: {
        for (final d in (json['days'] as List? ?? const []))
          if (d is num && d >= 0 && d <= 6) d.toInt(),
      },
      isEnabled: json['enabled'] as bool? ?? true,
      shortcutApps: [
        for (final a in (json['apps'] as List? ?? const []))
          if (a is Map) AppInfo.fromMap(a),
      ].take(maxShortcuts).toList(),
      wallpaperPath: json['wallpaper'] as String?,
      skipUntil: skip is num ? DateTime.fromMillisecondsSinceEpoch(skip.toInt()) : null,
    );
  }
}
