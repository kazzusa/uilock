import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/schedule.dart';
import 'session_checker.dart';

/// Checks the clock every second and reports when a session starts or ends.
/// It reports only CHANGES, so the callbacks run once per start and once
/// per end, and not on every check.
class SessionWatcher {
  /// Gives the watcher the current list of sessions each time it checks.
  final List<Schedule> Function() getSchedules;

  /// Called when a session starts running.
  final void Function(Schedule session) onSessionStarted;

  /// Called when the running session ends (or is disabled).
  final VoidCallback onSessionEnded;

  Schedule? _current; // the session running right now, or null
  Timer? _timer;

  SessionWatcher({
    required this.getSchedules,
    required this.onSessionStarted,
    required this.onSessionEnded,
  });

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _check());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _check() {
    final active = SessionChecker.findActive(getSchedules(), DateTime.now());

    // Same answer as last time: nothing changed, so do nothing.
    if (identical(active, _current)) return;

    _current = active;

    if (active != null) {
      debugPrint('SESSION STARTED: ${active.name}');
      onSessionStarted(active);
    } else {
      debugPrint('SESSION ENDED');
      onSessionEnded();
    }
  }
}
