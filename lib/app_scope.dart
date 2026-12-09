import 'package:flutter/widgets.dart';
import 'services/auth_service.dart';
import 'services/launcher_controller.dart';
import 'services/permissions_service.dart';
import 'services/schedule_manager.dart';
import 'services/scheduler_service.dart';
import 'services/settings_service.dart';

class AppServices {
  final SettingsService settings;
  final AuthService auth;
  final ScheduleManager schedules;
  final LauncherController launcher;
  final SchedulerService scheduler;
  final PermissionsService permissions;

  const AppServices({
    required this.settings,
    required this.auth,
    required this.schedules,
    required this.launcher,
    required this.scheduler,
    required this.permissions,
  });
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
