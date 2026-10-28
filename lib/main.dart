import 'package:flutter/material.dart';
import 'package:uilock/models/schedule.dart';
import 'package:uilock/screens/productivity_home_screen.dart';
import 'package:uilock/services/session_watcher.dart';
import 'package:uilock/widgets/circle_button.dart';
import 'package:uilock/widgets/saved_schedule_card.dart';
import 'package:uilock/widgets/schedule_card.dart';
import 'package:uilock/widgets/schedule_info_card.dart';

void main() {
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
  // Every saved schedule lives in this list.
  final List<Schedule> _schedules = [];

  // Checks the clock every second and reports when a session starts or ends.
  late final SessionWatcher _watcher;

  @override
  void initState() {
    super.initState();
    _watcher = SessionWatcher(
      getSchedules: () => _schedules,
      onSessionStarted: (session) => _enterProductivityMode(),
      onSessionEnded: _leaveProductivityMode,
    )..start();
  }

  @override
  void dispose() {
    _watcher.stop(); // stop the timer when the screen is closed
    super.dispose();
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

  void _leaveProductivityMode() {
    if (!mounted) return;
    // Back to the normal screen.
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 29, 30, 31),
        title: Text(
          widget.title,
          style: TextStyle(color: const Color.fromARGB(255, 119, 5, 250)),
        ),
        actions: [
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
                  onChanged: () => setState(() {}),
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
    );
  }
}