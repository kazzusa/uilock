import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uilock/app_scope.dart';
import 'package:uilock/models/app_info.dart';
import 'package:uilock/models/app_user.dart';
import 'package:uilock/models/schedule.dart';
import 'package:uilock/screens/focus_home_screen.dart';
import 'package:uilock/screens/email_auth_screen.dart';
import 'package:uilock/screens/focus_menu_screen.dart';
import 'package:uilock/screens/onboarding_screen.dart';
import 'package:uilock/screens/session_detail_screen.dart';
import 'package:uilock/screens/sessions_screen.dart';
import 'package:uilock/screens/settings_screen.dart';
import 'package:uilock/screens/sign_in_screen.dart';
import 'package:uilock/services/auth_service.dart';
import 'package:uilock/services/hive_storage_service.dart';
import 'package:uilock/services/launcher_controller.dart';
import 'package:uilock/services/permissions_service.dart';
import 'package:uilock/services/schedule_manager.dart';
import 'package:uilock/services/scheduler_service.dart';
import 'package:uilock/services/settings_service.dart';
import 'package:uilock/theme/app_theme.dart';
import 'package:uilock/widgets/ui_kit.dart';

class MemoryStore implements KeyValueStore {
  final data = <String, Object?>{};
  @override
  Object? read(String key) => data[key];
  @override
  Future<void> write(String key, Object? value) async => data[key] = value;
  @override
  Future<void> delete(String key) async => data.remove(key);
}

const _apps = [
  ('Calendar', 'com.cal', Color(0xFFFF3B30)),
  ('Notes', 'com.notes', Color(0xFFFFCC00)),
  ('Spotify', 'com.spotify', Color(0xFF1DB954)),
  ('Instagram', 'com.insta', Color(0xFFE1306C)),
  ('Gmail', 'com.gmail', Color(0xFFEA4335)),
  ('Maps', 'com.maps', Color(0xFF34A853)),
  ('Telegram', 'com.telegram', Color(0xFF2AABEE)),
  ('TikTok', 'com.tiktok', Color(0xFF111111)),
  ('UILock', 'com.example.uilock', Color(0xFF5856D6)),
  ('WhatsApp', 'com.whatsapp', Color(0xFF25D366)),
  ('YouTube', 'com.youtube', Color(0xFFFF0000)),
  ('Zoom', 'com.zoom', Color(0xFF2D8CFF)),
  ('Authenticator', 'com.auth', Color(0xFF8E8E93)),
  ('Books', 'com.books', Color(0xFFFF9500)),
];

final _icons = <String, Uint8List>{};

final _now = DateTime(2026, 12, 6, 9, 41);

Future<Uint8List> _icon(Color color) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 96, 96), Paint()..color = color);
  canvas.drawCircle(
    const Offset(48, 48),
    22,
    Paint()..color = const Color(0xCCFFFFFF),
  );
  final image = await recorder.endRecording().toImage(96, 96);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

Future<void> _loadFonts() async {
  final font = FontLoader(AppTheme.fontFamily);
  for (final w in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) {
    font.addFont(rootBundle.load('assets/fonts/Outfit-$w.ttf'));
  }
  await font.load();
  final icons = FontLoader('packages/cupertino_icons/CupertinoIcons')
    ..addFont(
      rootBundle.load('packages/cupertino_icons/assets/CupertinoIcons.ttf'),
    );
  await icons.load();
}

void _mockAndroid() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('uilock/android_bridge'), (
        call,
      ) async {
        switch (call.method) {
          case 'getInstalledApps':
            return [
              for (final a in _apps)
                {
                  'name': a.$1,
                  'packageName': a.$2,
                  'isSelf': a.$2 == 'com.example.uilock',
                },
            ];
          case 'getAppIcons':
            final pkgs = (call.arguments as Map)['packages'] as List;
            return {
              for (final p in pkgs)
                if (_icons[p] != null) p: _icons[p],
            };
          case 'getPermissions':
            return {
              'defaultHome': true,
              'notifications': true,
              'exactAlarms': false,
              'overlay': false,
              'battery': false,
            };
          case 'getLaunchers':
            return [
              {'id': 'a/b', 'name': 'Pixel Launcher', 'selected': true},
            ];
          default:
            return true;
        }
      });
}

AppInfo _app(int i) => AppInfo(appName: _apps[i].$1, packageName: _apps[i].$2);

Schedule _s(
  String id,
  String name,
  int sh,
  int eh,
  Set<int> days, {
  bool on = true,
  List<AppInfo> apps = const [],
}) => Schedule(
  id: id,
  name: name,
  start: TimeOfDay(hour: sh, minute: 0),
  end: TimeOfDay(hour: eh, minute: sh == 22 ? 30 : 0),
  days: days,
  isEnabled: on,
  shortcutApps: apps,
);

class _Harness {
  final store = MemoryStore();
  late final settings = SettingsService(store);
  late final auth = AuthService(settings);
  late final schedules = ScheduleManager(store, settings);
  final navKey = GlobalKey<NavigatorState>();
  late final launcher = LauncherController(navKey);
  late final services = AppServices(
    settings: settings,
    auth: auth,
    schedules: schedules,
    launcher: launcher,
    scheduler: SchedulerService(schedules, launcher),
    permissions: PermissionsService(),
  );

  Future<void> withSessions(List<Schedule> list) async {
    await store.write('sessions_u1', [for (final s in list) s.toJson()]);
    await schedules.load('u1');
  }

  Widget app(Widget home, {Brightness brightness = Brightness.light}) =>
      AppScope(
        services: services,
        child: MediaQuery(
          data: const MediaQueryData(alwaysUse24HourFormat: true),
          child: CupertinoApp(
            navigatorKey: navKey,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.build(brightness: brightness),
            home: home,
          ),
        ),
      );
}

Future<void> _frames(WidgetTester t) async {
  for (var i = 0; i < 30; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 50));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pump(const Duration(milliseconds: 500));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    for (final a in _apps) {
      _icons[a.$2] = await _icon(a.$3);
    }
  });

  setUp(_mockAndroid);

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget Function(_Harness h) build, {
    Brightness brightness = Brightness.light,
    Future<void> Function(_Harness h)? before,
    Future<void> Function(WidgetTester t)? after,
  }) =>
      withClock(Clock.fixed(_now), () async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        final h = _Harness();
        await before?.call(h);
        await tester.pumpWidget(h.app(build(h), brightness: brightness));
        await _settle(tester);
        if (after != null) {
          await after(tester);
          await _settle(tester);
        }
        await expectLater(
          find.byType(CupertinoApp),
          matchesGoldenFile('goldens/$name.png'),
        );
      });

  final week = [
    _s(
      '1',
      'Morning Study',
      5,
      7,
      {1, 2, 3, 4, 5},
      apps: [_app(1), _app(0), _app(9)],
    ),
    _s('2', 'Deep Work', 9, 12, {1, 3, 5}),
    _s('3', 'Wind Down', 22, 6, {0, 1, 2, 3, 4, 5, 6}, on: false),
  ];
  final runningToday = _s(
    '9',
    'Final Year Project',
    0,
    23,
    {_now.weekday % 7},
    apps: [_app(1), _app(0), _app(9)],
  );

  for (final b in Brightness.values) {
    final tag = b.name;

    testWidgets(
      'sign in $tag',
      (t) =>
          shot(t, 'sign_in_$tag', (_) => const SignInScreen(), brightness: b),
    );

    testWidgets(
      'sessions $tag',
      (t) => shot(
        t,
        'sessions_$tag',
        (_) => const SessionsScreen(),
        brightness: b,
        before: (h) => h.withSessions(week),
      ),
    );

    testWidgets(
      'focus home $tag',
      (t) => shot(
        t,
        'focus_home_$tag',
        (_) => const FocusHomeScreen(),
        brightness: b,
        before: (h) async {
          await h.withSessions([runningToday]);
          h.launcher.activateProductivityMode(runningToday);
        },
      ),
    );

    testWidgets(
      'settings $tag',
      (t) => shot(
        t,
        'settings_$tag',
        (_) => const SettingsScreen(),
        brightness: b,
        before: (h) async {
          h.auth.user.value = const AppUser(
            uid: 'u1',
            email: 'student@example.com',
            displayName: 'Adli Amadi',
            authProvider: 'google',
          );
          await h.services.permissions.refresh();
        },
      ),
    );
  }

  testWidgets(
    'sessions empty',
    (t) => shot(
      t,
      'sessions_empty',
      (_) => const SessionsScreen(),
      before: (h) => h.withSessions(const []),
    ),
  );

  testWidgets(
    'sessions running',
    (t) => shot(
      t,
      'sessions_running',
      (_) => const SessionsScreen(),
      before: (h) => h.withSessions([runningToday, ...week.skip(1)]),
    ),
  );

  testWidgets(
    'session editor',
    (t) => shot(
      t,
      'session_editor',
      (_) => const SessionsScreen(),
      before: (h) => h.withSessions(week),
      after: (t) async {
        await t.tap(find.byType(PlusMark));
        await _frames(t);
        await t.tap(find.text('Time Start'));
        await t.pump(const Duration(milliseconds: 600));
      },
    ),
  );

  testWidgets(
    'session detail',
    (t) => shot(
      t,
      'session_detail',
      (_) => const SessionDetailScreen(sessionId: '1'),
      before: (h) => h.withSessions(week),
    ),
  );

  testWidgets(
    'app picker',
    (t) => shot(
      t,
      'app_picker',
      (_) => const SessionsScreen(),
      before: (h) => h.withSessions(week),
      after: (t) async {
        await t.tap(find.text('Deep Work'));
        await _frames(t);
        await t.tap(find.text('Change Apps & Wallpaper'));
        await _frames(t);
        await t.tap(find.text('Add').first);
        await _frames(t);
        await t.tap(find.text('Notes'));
        await t.tap(find.text('Spotify'));
        await t.pump(const Duration(milliseconds: 300));
      },
    ),
  );

  testWidgets(
    'focus menu',
    (t) => shot(
      t,
      'focus_menu',
      (_) => const FocusMenuScreen(),
      brightness: Brightness.dark,
    ),
  );

  testWidgets(
    'onboarding welcome',
    (t) => shot(t, 'onboarding_welcome', (_) => const OnboardingScreen()),
  );

  testWidgets(
    'onboarding permissions',
    (t) => shot(
      t,
      'onboarding_permissions',
      (_) => const OnboardingScreen(),
      before: (h) => h.services.permissions.refresh(),
      after: (t) async {
        await t.tap(find.text('Continue'));
        await _frames(t);
      },
    ),
  );

  testWidgets(
    'session editor apps',
    (t) => shot(
      t,
      'session_editor_apps',
      (_) => const SessionDetailScreen(sessionId: '1'),
      brightness: Brightness.dark,
      before: (h) => h.withSessions(week),
      after: (t) async {
        await t.tap(find.text('Change Apps & Wallpaper'));
        await _frames(t);
      },
    ),
  );

  testWidgets(
    'sessions menu open',
    (t) => shot(
      t,
      'sessions_menu_open',
      (_) => const SessionsScreen(),
      brightness: Brightness.dark,
      before: (h) => h.withSessions(week),
      after: (t) async {
        await t.tap(find.byType(MenuMark));
        await _frames(t);
      },
    ),
  );

  testWidgets(
    'focus home options',
    (t) => shot(
      t,
      'focus_home_options',
      (_) => const FocusHomeScreen(),
      brightness: Brightness.dark,
      before: (h) async {
        await h.withSessions([runningToday]);
        h.launcher.activateProductivityMode(runningToday);
      },
      after: (t) async {
        await t.tap(find.bySemanticsLabel('Focus options'));
        await _frames(t);
      },
    ),
  );

  testWidgets(
    'end early dialog',
    (t) => shot(
      t,
      'end_early_dialog',
      (_) => const SessionDetailScreen(sessionId: '9'),
      brightness: Brightness.dark,
      before: (h) => h.withSessions([runningToday]),
      after: (t) async {
        await t.tap(find.text('End Early…'));
        await _frames(t);
      },
    ),
  );

  testWidgets(
    'email login',
    (t) => shot(t, 'email_login', (_) => const EmailAuthScreen(), brightness: Brightness.dark),
  );
}
