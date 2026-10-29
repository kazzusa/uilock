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
}