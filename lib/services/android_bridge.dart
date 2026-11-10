import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:uilock/models/app_info.dart';

/// Talks to the Kotlin code in MainActivity.kt.
/// This is the AndroidBridge from the project report's class diagram.
class AndroidBridge {
  AndroidBridge._(); // only used through its methods

  // Must match `channelName` in MainActivity.kt.
  static const _channel = MethodChannel('uilock/android_bridge');

  /// The apps installed on the device that have a launcher icon.
  /// Throws if the Kotlin call fails (for example MissingPluginException
  /// when the app was not fully restarted after editing the Kotlin file).
  static Future<List<AppInfo>> getInstalledApps() async {
    final raw = await _channel.invokeMethod<List<dynamic>>('getInstalledApps');

    return (raw ?? const [])
        .map((item) => AppInfo.fromMap(item as Map<dynamic, dynamic>))
        .toList();
  }

  /// Opens the app. Returns false when it could not be opened.
  static Future<bool> launchApp(String packageName) async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'launchApp',
        {'packageName': packageName},
      );
      return opened ?? false;
    } on PlatformException catch (e) {
      debugPrint('launchApp failed: ${e.message}');
      return false;
    }
  }

  /// Asks Android to make UILock the default home app.
  /// Returns "granted", "denied", "unsupported" (Android 8 or 9) or "unavailable".
  static Future<String> requestHomeRole() async {
    try {
      final answer = await _channel.invokeMethod<String>('requestHomeRole');
      return answer ?? 'unavailable';
    } on PlatformException catch (e) {
      debugPrint('requestHomeRole failed: ${e.message}');
      return 'unavailable';
    }
  }

  /// Calls [onHome] when the Home button is pressed while UILock is open.
  static void listenForHome(VoidCallback onHome) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'homePressed') onHome();
    });
  }

  /// True once after a cold start that was caused by the Home button.
  static Future<bool> wasLaunchedAsHome() async {
    try {
      return await _channel.invokeMethod<bool>('wasLaunchedAsHome') ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Starts another launcher. Returns false when none could be started.
  static Future<bool> openOtherLauncher() async {
    try {
      return await _channel.invokeMethod<bool>('openOtherLauncher') ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// EXPERIMENT (Stage 5b): sets one alarm [seconds] from now.
  /// Returns "scheduled", "needs_permission" or "error".
  static Future<String> scheduleTestAlarm({int seconds = 60}) async {
    try {
      return await _channel.invokeMethod<String>(
            'scheduleTestAlarm',
            {'seconds': seconds},
          ) ??
          'error';
    } on PlatformException catch (e) {
      debugPrint('scheduleTestAlarm failed: ${e.message}');
      return 'error';
    }
  }

  /// Saves the upcoming session start times (milliseconds since 1970) on the
  /// Android side and sets the alarm for the next one. Android keeps the list,
  /// so it can set the following alarm itself, also after a restart.
  /// Returns "scheduled", "none" (no future start), "needs_permission"
  /// or "error".
  static Future<String> saveStartTimes(List<int> times) async {
    try {
      return await _channel.invokeMethod<String>(
            'saveStartTimes',
            {'times': times},
          ) ??
          'error';
    } on PlatformException catch (e) {
      debugPrint('saveStartTimes failed: ${e.message}');
      return 'error';
    }
  }
}