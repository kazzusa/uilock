import 'dart:async';
import 'package:clock/clock.dart';
import 'package:flutter/cupertino.dart';
import '../app_scope.dart';
import '../models/app_info.dart';
import '../models/schedule.dart';
import '../services/android_bridge.dart';
import '../services/session_checker.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/end_early_dialog.dart';
import '../widgets/ui_kit.dart';
import '../widgets/wallpaper.dart';
import 'focus_menu_screen.dart';
import 'sessions_screen.dart';
import 'settings_screen.dart';

class FocusHomeScreen extends StatelessWidget {
  const FocusHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final session = services.launcher.session;
    if (session == null) return const SizedBox.shrink();

    return PopScope(
      canPop: false,
      child: CupertinoPageScaffold(
        backgroundColor: const Color(0xFF000000),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: WallpaperView(path: session.wallpaperPath)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x59000000), Color(0x00000000), Color(0x00000000), Color(0x66000000)],
                  stops: [0, 0.35, 0.7, 1],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 28),
                child: Column(
                  children: [
                    const SizedBox(height: 90),
                    const RepaintBoundary(child: _Clock()),
                    const Spacer(flex: 2),
                    _Shortcuts(apps: session.shortcutApps),
                    const Spacer(flex: 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Semantics(
                          button: true,
                          label: 'Focus options',
                          excludeSemantics: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _showOptions(context, session),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(CupertinoIcons.gear, color: CupertinoColors.white, size: 44),
                            ),
                          ),
                        ),
                        PillButton(
                          label: 'Menu',
                          height: 46,
                          onPressed: () => Navigator.of(context).push(
                            CupertinoPageRoute(builder: (_) => const FocusMenuScreen()),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showOptions(BuildContext context, Schedule session) async {
    final services = AppScope.of(context);
    final run = SessionChecker.currentOccurrence(session, clock.now());
    final until = run == null ? '' : ' · until ${TimeText.format(context, run.end.hour, run.end.minute)}';
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final choice = await showChipMenu<String>(
      context,
      title: '${session.name}$until',
      left: 32,
      bottom: bottomInset + 28 + 60,
      items: const [
        ChipItem('Sessions', 'sessions'),
        ChipItem('Settings', 'settings'),
        ChipItem('End Focus Early', 'end', destructive: true),
      ],
    );
    if (!context.mounted || choice == null) return;

    switch (choice) {
      case 'sessions':
        Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const SessionsScreen()));
      case 'settings':
        Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const SettingsScreen()));
      case 'end':
        final ok = await confirmEndEarly(context, sessionName: session.name);
        if (ok) await services.schedules.endEarly(session.id);
    }
  }
}

class _Clock extends StatefulWidget {
  const _Clock();

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  DateTime _now = clock.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleTick();
  }

  void _scheduleTick() {
    final now = clock.now();
    final nextMinute = DateTime(now.year, now.month, now.day, now.hour, now.minute + 1);
    _timer = Timer(nextMinute.difference(now), () {
      if (!mounted) return;
      setState(() => _now = clock.now());
      _scheduleTick();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final use24 = MediaQuery.alwaysUse24HourFormatOf(context);
    final hour = use24 ? _now.hour : (_now.hour % 12 == 0 ? 12 : _now.hour % 12);
    final time = '$hour:${_now.minute.toString().padLeft(2, '0')}';
    final date = TimeText.longDate(_now);
    const shadow = [Shadow(color: Color(0x40000000), blurRadius: 12)];

    return Semantics(
      label: '$time, $date',
      excludeSemantics: true,
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 88,
                fontWeight: FontWeight.w400,
                letterSpacing: 8,
                height: 1.05,
                color: CupertinoColors.white,
                shadows: shadow,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            date,
            style: AppText.title3(context, color: CupertinoColors.white).copyWith(
              fontSize: 18,
              shadows: shadow,
            ),
          ),
        ],
      ),
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.apps});
  final List<AppInfo> apps;

  Future<void> _open(BuildContext context, AppInfo app) async {
    final opened = await AndroidBridge.launchApp(app.packageName);
    if (!opened && context.mounted) {
      await showMessage(
        context,
        'Couldn’t Open ${app.appName}',
        'It may have been uninstalled. You can choose another app for this session.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (apps.isEmpty) {
      return Text(
        'Choose up to three apps for this screen in your session.',
        textAlign: TextAlign.center,
        style: AppText.callout(context, color: const Color(0xCCFFFFFF)),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final app in apps)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Semantics(
              button: true,
              label: 'Open ${app.appName}',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => _open(context, app),
                child: AppIcon(app: app, size: 60),
              ),
            ),
          ),
      ],
    );
  }
}
