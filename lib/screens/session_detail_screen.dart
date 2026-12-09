import 'package:clock/clock.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show TimeOfDay;

import '../app_scope.dart';
import '../models/schedule.dart';
import '../services/session_checker.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/day_picker.dart';
import '../widgets/end_early_dialog.dart';
import '../widgets/focus_preview.dart';
import '../widgets/ui_kit.dart';
import 'session_editor_screen.dart';

class SessionDetailScreen extends StatelessWidget {
  const SessionDetailScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context) {
    final manager = AppScope.of(context).schedules;

    return ListenableBuilder(
      listenable: manager,
      builder: (context, _) {
        final session = manager.byId(sessionId);
        if (session == null) {
          final route = ModalRoute.of(context);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && route != null && route.isActive) {
              Navigator.of(context).removeRoute(route);
            }
          });
          return const CupertinoPageScaffold(child: SizedBox.shrink());
        }
        return _Body(session: session);
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.session});
  final Schedule session;

  Future<void> _toggleActive(BuildContext context, bool running) async {
    final manager = AppScope.of(context).schedules;
    final on = !session.isEnabled;
    if (!on && running) {
      final ok = await confirmEndEarly(
        context,
        sessionName: session.name,
        action: 'Turn Off',
        message: 'This session is running now. Turning it off also stops it on '
            'every other day until you turn it back on.',
      );
      if (!ok) return;
    }
    tick();
    await manager.toggleActive(session.id, on);
  }

  @override
  Widget build(BuildContext context) {
    final manager = AppScope.of(context).schedules;
    final running = SessionChecker.isActive(session, clock.now());
    String fmt(TimeOfDay t) => TimeText.format(context, t.hour, t.minute);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: Column(
        children: [
          TopBar(title: session.name),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.paddingOf(context).bottom + 32),
              children: [
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PanelTitle('Apps Selected'),
                      const SizedBox(height: 14),
                      if (session.shortcutApps.isEmpty)
                        Center(
                          child: Text(
                            'No apps chosen yet',
                            style: AppText.callout(context, color: AppColors.onPanelDim),
                          ),
                        )
                      else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final app in session.shortcutApps)
                              LabeledAppIcon(app: app, size: 54, labelColor: AppColors.onPanel),
                          ],
                        ),
                      const SizedBox(height: 18),
                      const PanelTitle('Wallpaper', align: TextAlign.start),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          FocusPreview(session: session, width: 140),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              children: [
                                TimeBox(label: 'Time Start', time: fmt(session.start)),
                                const SizedBox(height: 14),
                                TimeBox(
                                  label: session.isOvernight ? 'Time End (next day)' : 'Time End',
                                  time: fmt(session.end),
                                ),
                                const SizedBox(height: 16),
                                DayLetters(days: session.days, fontSize: 15, offColor: AppColors.onPanel),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      PillButton(
                        label: 'Change Apps & Wallpaper',
                        onPressed: () => showSessionEditor(
                          context,
                          existing: session,
                          section: EditorSection.apps,
                        ),
                      ),
                      const SizedBox(height: 10),
                      PillButton(
                        label: 'Change Time',
                        onPressed: () => showSessionEditor(
                          context,
                          existing: session,
                          section: EditorSection.time,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          PillButton(
                            label: session.isEnabled ? 'Active' : 'Not Active',
                            color: session.isEnabled ? AppColors.green : const Color(0xFF9A9A9A),
                            onPressed: () => _toggleActive(context, running),
                          ),
                          const Spacer(),
                          TextAction(label: 'Close', onPressed: () => Navigator.of(context).pop()),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  running
                      ? 'This session is running now.'
                      : session.isEnabled
                          ? 'Active: the Focus Home Screen turns on by itself at the start time.'
                          : 'Not active: this session won’t turn on until you make it active.',
                  textAlign: TextAlign.center,
                  style: AppText.footnote(context),
                ),
                if (running)
                  Center(
                    child: TextAction(
                      label: 'End Early…',
                      color: AppColors.red,
                      size: 16,
                      onPressed: () async {
                        final ok = await confirmEndEarly(context, sessionName: session.name);
                        if (ok) await manager.endEarly(session.id);
                      },
                    ),
                  ),
                Center(
                  child: TextAction(
                    label: 'Delete Schedule',
                    color: AppColors.red,
                    size: 16,
                    onPressed: () => deleteSessionWithCheck(context, session),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> deleteSessionWithCheck(BuildContext context, Schedule session) async {
  final manager = AppScope.of(context).schedules;
  final running = SessionChecker.isActive(session, clock.now());
  final ok = running
      ? await confirmEndEarly(
          context,
          sessionName: session.name,
          action: 'Delete',
          message: 'This session is running now. Deleting it ends Focus straight away.',
        )
      : await confirm(
          context,
          title: 'Delete “${session.name}”?',
          message: 'This can’t be undone.',
          action: 'Delete',
          destructive: true,
        );
  if (ok) await manager.deleteSchedule(session.id);
}
