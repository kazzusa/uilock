import 'package:flutter/widgets.dart';
import '../models/launcher_mode.dart';
import '../models/schedule.dart';
import 'android_bridge.dart';

class LauncherController extends ChangeNotifier {
  LauncherController(this.navigatorKey);

  final GlobalKey<NavigatorState> navigatorKey;

  LauncherMode _mode = LauncherMode.normal;
  Schedule? _session;

  LauncherMode getCurrentMode() => _mode;
  bool get isFocus => _mode == LauncherMode.productivity;

  Schedule? get session => _session;

  void activateProductivityMode(Schedule schedule) {
    final wasFocus = isFocus;
    _mode = LauncherMode.productivity;
    _session = schedule;
    if (!wasFocus) _closeEverythingOnTop();
    notifyListeners();
  }

  void activateNormalMode({required bool appInForeground}) {
    if (!isFocus) return;
    final focusWasOnTop = !(navigatorKey.currentState?.canPop() ?? false);
    _mode = LauncherMode.normal;
    _session = null;
    notifyListeners();
    if (appInForeground && focusWasOnTop) AndroidBridge.openNormalLauncher();
  }

  void showFocusRoot() {
    if (isFocus) _closeEverythingOnTop();
  }

  void _closeEverythingOnTop() {
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
  }
}
