import 'dart:async';
import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import '../models/launcher_mode.dart';
import 'launcher_controller.dart';
import 'schedule_manager.dart';
import 'session_checker.dart';

class SchedulerService with WidgetsBindingObserver {
  SchedulerService(this._manager, this._launcher);

  final ScheduleManager _manager;
  final LauncherController _launcher;

  Timer? _timer;
  bool _isRunning = false;
  bool _inForeground = true;

  bool get isRunning => _isRunning;

  void startMonitoring() {
    if (_isRunning) return;
    _isRunning = true;
    WidgetsBinding.instance.addObserver(this);
    _manager.addListener(checkCurrentTime);
    checkCurrentTime();
  }

  void stopMonitoring() {
    if (!_isRunning) return;
    _isRunning = false;
    WidgetsBinding.instance.removeObserver(this);
    _manager.removeListener(checkCurrentTime);
    _timer?.cancel();
    _timer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    if (_inForeground) checkCurrentTime();
  }

  void checkCurrentTime() {
    if (!_isRunning) return;
    final now = clock.now();
    final schedules = _manager.schedules;
    final active = SessionChecker.findActive(schedules, now);

    if (active != null) {
      _launcher.activateProductivityMode(active);
    } else {
      triggerModeSwitch(LauncherMode.normal);
    }

    _timer?.cancel();
    final next = SessionChecker.nextChange(schedules, now);
    if (next != null) {
      _timer = Timer(next.difference(now) + const Duration(milliseconds: 300), checkCurrentTime);
    }
  }

  void triggerModeSwitch(LauncherMode mode) {
    if (mode == LauncherMode.normal) {
      _launcher.activateNormalMode(appInForeground: _inForeground);
    } else {
      final active = SessionChecker.findActive(_manager.schedules, clock.now());
      if (active != null) _launcher.activateProductivityMode(active);
    }
  }
}
