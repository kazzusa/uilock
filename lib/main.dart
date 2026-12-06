import 'package:flutter/widgets.dart';
import 'app.dart';
import 'app_scope.dart';
import 'services/auth_service.dart';
import 'services/hive_storage_service.dart';
import 'services/launcher_controller.dart';
import 'services/permissions_service.dart';
import 'services/schedule_manager.dart';
import 'services/scheduler_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = HiveStorageService.instance;
  await storage.init();

  final settings = SettingsService(storage)..load();
  final auth = AuthService(settings);
  await auth.init();

  final navigatorKey = GlobalKey<NavigatorState>();
  final schedules = ScheduleManager(storage, settings);
  final launcher = LauncherController(navigatorKey);

  final services = AppServices(
    settings: settings,
    auth: auth,
    schedules: schedules,
    launcher: launcher,
    scheduler: SchedulerService(schedules, launcher),
    permissions: PermissionsService(),
  );

  runApp(
    AppScope(
      services: services,
      child: UILockApp(navigatorKey: navigatorKey),
    ),
  );
}
