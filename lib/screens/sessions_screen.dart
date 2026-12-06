import 'package:clock/clock.dart';
import 'package:flutter/cupertino.dart';
import '../app_scope.dart';
import '../models/schedule.dart';
import '../services/session_checker.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/day_picker.dart';
import '../widgets/ui_kit.dart';
import 'session_detail_screen.dart';
import 'session_editor_screen.dart';
import 'settings_screen.dart';

class SessionsScreen extends StatelessWidget {
  const SessionsScreen({super.key});

  static const _menuSize = 76.0;

  Future<void> _openMenu(BuildContext context) async {
    final services = AppScope.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom + 24 + _menuSize + 16;
    final choice = await showChipMenu<String>(
      context,
      left: 28,
      bottom: bottom,
      items: const [
        ChipItem('Change Theme', 'theme'),
        ChipItem('Settings', 'settings'),
        ChipItem('Log Out', 'logout'),
      ],
    );
    if (!context.mounted || choice == null) return;
    switch (choice) {
      case 'theme':
        final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
        tick();
        await services.settings.setAppearance(dark ? AppearanceMode.light : AppearanceMode.dark);
      case 'settings':
        await Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const SettingsScreen()));
      case 'logout':
        await logOutWithCheck(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final manager = services.schedules;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: Stack(
        children: [
          Column(
            children: [
              const TopBar(brand: true),
              Expanded(
                child: ListenableBuilder(
                  listenable: Listenable.merge([manager, services.launcher]),
                  builder: (context, _) {
                    final sessions = manager.schedules;
                    final active = SessionChecker.findActive(sessions, clock.now());
                    return ListView(
                      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + _menuSize + 48),
                      children: [
                        for (final s in sessions)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: SessionCard(
                              key: ValueKey(s.id),
                              session: s,
                              running: active?.id == s.id,
                            ),
                          ),
                        SizedBox(height: sessions.isEmpty ? 24 : 18),
                        const _AddButton(),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
          Positioned(
            left: 28,
            bottom: bottomInset + 24,
            child: RoundButton(
              size: _menuSize,
              semanticLabel: 'Menu',
              onPressed: () => _openMenu(context),
              child: const MenuMark(width: 40),
            ),
          ),
        ],
      ),
    );
  }
}

class SessionCard extends StatelessWidget {
  const SessionCard({super.key, required this.session, required this.running});

  final Schedule session;
  final bool running;

  @override
  Widget build(BuildContext context) {
    final on = session.isEnabled;
    final timeColor = on ? AppColors.text : AppColors.textDim;

    Widget column(String label, int h, int m) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: AppText.caption(context)),
            const SizedBox(height: 2),
            Text(TimeText.format(context, h, m), style: AppText.bigTime(context, color: timeColor)),
          ],
        );

    return Semantics(
      button: true,
      label: '${session.name}, ${TimeText.format(context, session.start.hour, session.start.minute)} '
          'to ${TimeText.format(context, session.end.hour, session.end.minute)}, '
          '${TimeText.days(session.days)}, ${on ? 'active' : 'off'}${running ? ', running now' : ''}',
      excludeSemantics: true,
      child: DarkCard(
        onTap: () => Navigator.of(context).push(
          CupertinoPageRoute(builder: (_) => SessionDetailScreen(sessionId: session.id)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 26, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            session.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.subheadline(context, color: on ? AppColors.text : AppColors.textDim)
                                .copyWith(fontWeight: FontWeight.w500),
                          ),
                        ),
                        if (running) ...[
                          const SizedBox(width: 10),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Now',
                            style: AppText.caption(context, color: AppColors.green)
                                .copyWith(fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        column('Time Start', session.start.hour, session.start.minute),
                        const SizedBox(width: 22),
                        column('Time End', session.end.hour, session.end.minute),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6, left: 8),
                          child: DayLetters(days: session.days, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 5,
                child: ColoredBox(color: on ? AppColors.green : AppColors.red),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        RoundButton(
          size: 64,
          semanticLabel: 'Add new schedule',
          onPressed: () => showSessionEditor(context),
          child: const PlusMark(size: 34),
        ),
        const SizedBox(height: 10),
        Text('Add new schedule', style: AppText.caption(context, color: AppColors.textFaint).copyWith(fontSize: 12)),
      ],
    );
  }
}
