import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:uilock/models/app_info.dart';
import 'package:uilock/models/schedule.dart';

class PermissionState {
  final bool defaultHome;
  final bool notifications;
  final bool exactAlarms;
  final bool overlay;
  final bool battery;

  const PermissionState({
    this.defaultHome = false,
    this.notifications = false,
    this.exactAlarms = false,
    this.overlay = false,
    this.battery = false,
  });

  factory PermissionState.fromMap(Map<dynamic, dynamic> map) => PermissionState(
        defaultHome: map['defaultHome'] == true,
        notifications: map['notifications'] == true,
        exactAlarms: map['exactAlarms'] == true,
        overlay: map['overlay'] == true,
        battery: map['battery'] == true,
      );

  bool get essentialsGranted => defaultHome && notifications && exactAlarms;
}

class LauncherChoice {
  final String id;
  final String name;
  final bool selected;
  const LauncherChoice(this.id, this.name, this.selected);
}

class AndroidBridge {
  AndroidBridge._();

  // Must match channelName in MainActivity.kt.
  static const _channel = MethodChannel('uilock/android_bridge');

  static VoidCallback? _onShowFocus;
  static VoidCallback? _onSessionChanged;

  static void listen({VoidCallback? onShowFocus, VoidCallback? onSessionChanged}) {
    _onShowFocus = onShowFocus;
    _onSessionChanged = onSessionChanged;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'showFocus':
          _onShowFocus?.call();
        case 'sessionChanged':
          _onSessionChanged?.call();
      }
    });
  }

  static Future<List<AppInfo>> getInstalledApps() async {
    final raw = await _channel.invokeMethod<List<dynamic>>('getInstalledApps');
    return (raw ?? const [])
        .map((item) => AppInfo.fromMap(item as Map<dynamic, dynamic>))
        .toList();
  }

  static Future<Map<String, Uint8List>> getAppIcons(
    List<String> packages, {
    required int size,
  }) async {
    if (packages.isEmpty) return const {};
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getAppIcons',
        {'packages': packages, 'size': size},
      );
      return {
        for (final e in (raw ?? const {}).entries)
          if (e.key is String && e.value is Uint8List) e.key as String: e.value as Uint8List,
      };
    } catch (_) {
      return const {};
    }
  }

  static Future<bool> launchApp(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>(
            'launchApp',
            {'packageName': packageName},
          ) ??
          false;
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('launchApp failed: ${e.message}');
      return false;
    }
  }

  static Future<void> syncSessions(
    List<Schedule> sessions, {
    required int warningMinutes,
    required bool armed,
  }) async {
    try {
      await _channel.invokeMethod<bool>('syncSessions', {
        'sessions': jsonEncode([for (final s in sessions) s.toNativeJson()]),
        'warningMinutes': warningMinutes,
        'armed': armed,
      });
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('syncSessions failed: ${e.message}');
    } on MissingPluginException {
      // Widget tests run without Android.
    }
  }

  static Future<bool> wasOpenedForFocus() async {
    try {
      return await _channel.invokeMethod<bool>('wasOpenedForFocus') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> openNormalLauncher() async {
    try {
      return await _channel.invokeMethod<bool>('openNormalLauncher') ?? false;
    } on PlatformException {
      return false;
    }
  }

  static Future<List<LauncherChoice>> getLaunchers() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getLaunchers');
      return [
        for (final m in (raw ?? const []).cast<Map<dynamic, dynamic>>())
          LauncherChoice(m['id'] as String, m['name'] as String, m['selected'] == true),
      ];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> setNormalLauncher(String id) =>
      _channel.invokeMethod<bool>('setNormalLauncher', {'id': id});

  static Future<PermissionState> getPermissions() async {
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>('getPermissions');
      return PermissionState.fromMap(raw ?? const {});
    } on PlatformException {
      return const PermissionState();
    } on MissingPluginException {
      return const PermissionState();
    }
  }

  static Future<String> requestHomeRole() async {
    try {
      return await _channel.invokeMethod<String>('requestHomeRole') ?? 'unavailable';
    } on PlatformException {
      return 'unavailable';
    }
  }

  static Future<bool> requestNotifications() async {
    try {
      return await _channel.invokeMethod<bool>('requestNotifications') ?? false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> openExactAlarmSettings() => _open('openExactAlarmSettings');
  static Future<void> openOverlaySettings() => _open('openOverlaySettings');
  static Future<void> openBatterySettings() => _open('openBatterySettings');
  static Future<void> openNotificationSettings() => _open('openNotificationSettings');
  static Future<void> openHomeSettings() => _open('openHomeSettings');

  static Future<void> _open(String method) async {
    try {
      await _channel.invokeMethod<bool>(method);
    } catch (e) {
      if (kDebugMode) debugPrint('$method failed: $e');
    }
  }
}
