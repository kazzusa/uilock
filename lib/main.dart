import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:uilock/models/schedule.dart';
import 'package:uilock/screens/productivity_home_screen.dart';
import 'package:uilock/services/alarm_planner.dart';
import 'package:uilock/services/android_bridge.dart';
import 'package:uilock/services/schedule_storage.dart';
import 'package:uilock/services/session_checker.dart';
import 'package:uilock/services/session_watcher.dart';
import 'package:uilock/widgets/circle_button.dart';
import 'package:uilock/widgets/saved_schedule_card.dart';
import 'package:uilock/widgets/schedule_card.dart';
import 'package:uilock/widgets/schedule_info_card.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox(ScheduleStorage.boxName);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      home: const MyHomePage(title: 'UILock'),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  // Every saved schedule lives in this list. It starts with what Hive saved.
  final List<Schedule> _schedules = ScheduleStorage.loadAll();

  // Checks the clock every second and reports when a session starts or ends.
  late final SessionWatcher _watcher;

  @override
  void initState() {
    super.initState();
    _watcher = SessionWatcher(
      getSchedules: () => _schedules,
      onSessionStarted: (session) {
        if (mounted) setState(() {}); // refreshes the back button rule
        _enterProductivityMode();
      },
      onSessionEnded: () {
        if (mounted) setState(() {});
        final wasOnProductivityScreen = _leaveProductivityMode();
        AlarmPlanner.update(_schedules); // plan the next start

        // The session is over: give the phone back to the normal launcher.
        // Only when the user was looking at the productivity screens and
        // UILock is on screen (not when they are inside another app).
        final appIsOnScreen =
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
        if (wasOnProductivityScreen && appIsOnScreen) {
          _handOverToNormalLauncher();
        }
      },
    )..start();

    // The Home button: while the app is open, and when it was started by it.
    AndroidBridge.listenForHome(_handleHome);
    AndroidBridge.wasLaunchedAsHome().then((launched) {
      if (launched) _handleHome();
    });

    // Every start of the app sends the upcoming start times to Android again.
    AlarmPlanner.update(_schedules);
  }

  @override
  void dispose() {
    _watcher.stop(); // stop the timer when the screen is closed
    super.dispose();
  }

  /// Saves the sessions to Hive and plans the alarm for the next start.
  /// Call this after every change to [_schedules].
  void _persist() {
    ScheduleStorage.saveAll(_schedules);
    AlarmPlanner.update(_schedules);
  }

  Future<void> _addSchedule() async {
    final result = await showScheduleCard(
      context,
      existingSessions: _schedules, // used to detect conflicts
    );
    if (result == null || !mounted) return; // Back was pressed

    setState(() {
      _schedules.add(
        Schedule(
          name: result.name,
          start: result.start,
          end: result.end,
          days: result.days,
        ),
      );
    });
    _persist();
  }

  void _enterProductivityMode() {
    if (!mounted) return;
    // Close everything on top of the main screen, then open the Home screen.
    Navigator.popUntil(context, (route) => route.isFirst);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProductivityHomeScreen()),
    );
  }

  /// Closes everything above the main screen.
  /// Returns true when a full-screen page (productivity Home or Menu) was
  /// showing, and false when the user was on the main screen or in a dialog.
  bool _leaveProductivityMode() {
    if (!mounted) return false;
    var wasOnPage = false;
    var firstCheck = true;
    Navigator.popUntil(context, (route) {
      if (firstCheck) {
        // The first route checked is the one on top.
        wasOnPage = route is PageRoute && !route.isFirst;
        firstCheck = false;
      }
      return route.isFirst;
    });
    return wasOnPage;
  }

  /// End of a session: starts the normal launcher, the same way as the
  /// Home button does outside a session.
  Future<void> _handOverToNormalLauncher() async {
    final opened = await AndroidBridge.openOtherLauncher();
    debugPrint('SESSION END: handed over to the normal launcher: $opened');
  }

  /// Home button: show productivity Home during a session,
  /// otherwise hand over to the normal launcher.
  Future<void> _handleHome() async {
    if (!mounted) return;
    final active = SessionChecker.findActive(_schedules, DateTime.now());
    debugPrint(
      'HOME pressed. Sessions: ${_schedules.length}, active: ${active?.name}',
    );
    if (active != null) {
      _enterProductivityMode();
      return;
    }
    final opened = await AndroidBridge.openOtherLauncher();
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No other launcher found')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // During a session, the back button must not close the app.
    final inSession =
        SessionChecker.findActive(_schedules, DateTime.now()) != null;

    return PopScope(
      canPop: !inSession,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color.fromARGB(255, 29, 30, 31),
          title: Text(
            widget.title,
            style: TextStyle(color: const Color.fromARGB(255, 119, 5, 250)),
          ),
          actions: [
            // TEMPORARY (Stage 5b experiment): alarm in 60 seconds.
            IconButton(
              icon: const Icon(Icons.alarm, color: Colors.white54),
              tooltip: 'Test alarm in 60 s (temporary)',
              onPressed: () async {
                final answer = await AndroidBridge.scheduleTestAlarm();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Alarm: $answer')),
                );
              },
            ),
            // TEMPORARY: asks Android to make UILock the default home app.
            IconButton(
              icon: const Icon(Icons.home_outlined, color: Colors.white54),
              tooltip: 'Set as default home app (temporary)',
              onPressed: () async {
                final answer = await AndroidBridge.requestHomeRole();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Home role: $answer')),
                );
              },
            ),
            // TEMPORARY: manual way into productivity mode, for testing.
            IconButton(
              icon: const Icon(Icons.visibility, color: Colors.white54),
              tooltip: 'Preview productivity mode (temporary)',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ProductivityHomeScreen(),
                ),
              ),
            ),
          ],
        ),
        // The add button is the LAST item of the list, so it moves down
        // by itself every time a card is added above it.
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final schedule in _schedules)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SavedScheduleCard(
                  schedule: schedule,
                  onTap: () => showScheduleInfo(
                    context,
                    schedule,
                    existingSessions: _schedules, // used to detect conflicts
                    onChanged: () {
                      setState(() {});
                      _persist();
                    },
                  ),
                ),
              ),
            // Center is needed: a ListView forces its children to full width,
            // and Center lets the button keep its own circle size.
            Center(
              child: CircleButton(
                onPressed: _addSchedule,
                child: Icon(Icons.add),
              ),
            ),
          ],
        ),
        backgroundColor: const Color.fromARGB(255, 44, 45, 47),
      ),
    );
  }
}