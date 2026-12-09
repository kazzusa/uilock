import 'package:clock/clock.dart';
import 'package:flutter/cupertino.dart';
import '../app_scope.dart';
import '../models/app_user.dart';
import '../services/android_bridge.dart';
import '../services/session_checker.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/end_early_dialog.dart';
import '../widgets/ui_kit.dart';
import 'onboarding_screen.dart' show PermissionList;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const appVersion = '2.0.0';

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final settings = services.settings;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: Column(
        children: [
          const TopBar(title: 'Settings'),
          Expanded(
            child: ListenableBuilder(
              listenable: settings,
              builder: (context, _) => ListView(
                padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.paddingOf(context).bottom + 32),
                children: [
                  const GroupLabel('Account'),
                  ValueListenableBuilder<AppUser?>(
                    valueListenable: services.auth.user,
                    builder: (context, user, _) => _AccountCard(user: user),
                  ),
                  const GroupLabel('Sessions'),
                  CardGroup(
                    children: [
                      SettingRow(
                        icon: CupertinoIcons.bell,
                        title: 'Heads-up',
                        subtitle: 'A notification before Focus turns on',
                        value: _warningLabel(settings.warningMinutes),
                        chevron: true,
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(builder: (_) => const _WarningPicker()),
                        ),
                      ),
                    ],
                  ),
                  const GroupLabel('Theme'),
                  PillSwitch<AppearanceMode>(
                    value: settings.appearance,
                    trackColor: AppColors.card,
                    options: const {
                      AppearanceMode.system: 'System',
                      AppearanceMode.light: 'Light',
                      AppearanceMode.dark: 'Dark',
                    },
                    onChanged: settings.setAppearance,
                  ),
                  const GroupLabel('Home screen'),
                  const _LauncherCard(),
                  const _Note('Outside sessions, the Home button opens this launcher.'),
                  const GroupLabel('Permissions'),
                  ValueListenableBuilder<PermissionState>(
                    valueListenable: services.permissions.state,
                    builder: (context, state, _) => Column(
                      children: [
                        PermissionList(state: state, onChanged: services.permissions.refresh),
                        const SizedBox(height: 12),
                        CardGroup(
                          children: [
                            SettingRow(
                              icon: CupertinoIcons.battery_full,
                              title: 'Battery use',
                              subtitle: state.battery ? 'Unrestricted' : 'Optimised',
                              chevron: true,
                              onTap: AndroidBridge.openBatterySettings,
                            ),
                          ],
                        ),
                        const _Note(
                          'Some phones (for example Xiaomi and Samsung) stop the alarms of '
                          'apps that are “optimised”. Choose Unrestricted for UILock.',
                        ),
                      ],
                    ),
                  ),
                  const GroupLabel('Privacy'),
                  const _PrivacyCard(),
                  const _Note(
                    'Sessions, chosen apps and wallpapers are stored only on this phone, '
                    'encrypted with a key kept in the Android Keystore. They are not '
                    'included in backups and are never uploaded. UILock has no ads and no analytics.',
                  ),
                  const SizedBox(height: 18),
                  Center(child: Text('UILock $appVersion', style: AppText.footnote(context))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _warningLabel(int minutes) => switch (minutes) {
        0 => 'Off',
        1 => '1 min',
        _ => '$minutes min',
      };
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
        child: Text(text, style: AppText.footnote(context)),
      );
}

Future<void> logOutWithCheck(BuildContext context) async {
  final services = AppScope.of(context);
  final guest = services.auth.user.value?.isGuest ?? true;
  final running = SessionChecker.findActive(services.schedules.schedules, clock.now());
  if (running != null) {
    final stop = await confirmEndEarly(
      context,
      sessionName: running.name,
      action: 'Continue',
      message: 'A session is running now. Logging out ends it straight away.',
    );
    if (!stop || !context.mounted) return;
  }
  final ok = await confirm(
    context,
    title: 'Log out?',
    message: guest
        ? 'You’ll go back to the login screen. Your sessions stay on this phone '
            'and move into your account when you log in.'
        : 'Focus sessions stop until you log in again. Your sessions stay saved on this phone.',
    action: 'Log Out',
    destructive: true,
  );
  if (!ok || !context.mounted) return;
  await services.auth.signOut();
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.user});
  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    final u = user;
    final guest = u?.isGuest ?? true;
    final title = guest
        ? 'Not logged in'
        : (u?.displayName?.isNotEmpty == true ? u!.displayName! : (u?.email ?? ''));
    final subtitle = guest
        ? 'Using UILock without an account'
        : (u?.authProvider == 'google' ? 'Logged in with Google' : (u?.email ?? 'Logged in with email'));

    return CardGroup(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: AppTheme.accent),
                child: guest || (u?.initials.isEmpty ?? true)
                    ? const Icon(CupertinoIcons.person_fill, color: CupertinoColors.white, size: 28)
                    : Text(u!.initials, style: AppText.title3(context, color: CupertinoColors.white)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.headline(context)),
                    const SizedBox(height: 2),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.footnote(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
        SettingRow(
          title: guest ? 'Log In' : 'Log Out',
          titleColor: guest ? AppTheme.accent : AppColors.red,
          onTap: () => logOutWithCheck(context),
        ),
      ],
    );
  }
}

class _LauncherCard extends StatefulWidget {
  const _LauncherCard();

  @override
  State<_LauncherCard> createState() => _LauncherCardState();
}

class _LauncherCardState extends State<_LauncherCard> {
  List<LauncherChoice> _launchers = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await AndroidBridge.getLaunchers();
    if (mounted) setState(() => _launchers = list);
  }

  @override
  Widget build(BuildContext context) {
    String current = 'None';
    for (final l in _launchers) {
      if (l.selected) current = l.name;
    }
    return CardGroup(
      children: [
        SettingRow(
          icon: CupertinoIcons.square_grid_2x2,
          title: 'Launcher',
          value: current,
          chevron: _launchers.isNotEmpty,
          onTap: _launchers.isEmpty
              ? null
              : () async {
                  await Navigator.of(context).push(
                    CupertinoPageRoute(builder: (_) => _LauncherPicker(choices: _launchers)),
                  );
                  _load();
                },
        ),
      ],
    );
  }
}

class _TickList extends StatelessWidget {
  const _TickList({required this.title, required this.rows, this.note});

  final String title;
  final List<({String label, bool selected, VoidCallback onTap})> rows;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: Column(
        children: [
          TopBar(title: title),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                CardGroup(
                  children: [
                    for (final r in rows)
                      SettingRow(
                        title: r.label,
                        onTap: r.onTap,
                        trailing: r.selected
                            ? const Icon(CupertinoIcons.checkmark_alt, color: AppTheme.accent)
                            : null,
                      ),
                  ],
                ),
                if (note != null) _Note(note!),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LauncherPicker extends StatefulWidget {
  const _LauncherPicker({required this.choices});
  final List<LauncherChoice> choices;

  @override
  State<_LauncherPicker> createState() => _LauncherPickerState();
}

class _LauncherPickerState extends State<_LauncherPicker> {
  late String? _selected = widget.choices.where((c) => c.selected).map((c) => c.id).firstOrNull;

  @override
  Widget build(BuildContext context) {
    return _TickList(
      title: 'Normal Home Screen',
      rows: [
        for (final c in widget.choices)
          (
            label: c.name,
            selected: c.id == _selected,
            onTap: () async {
              tick();
              setState(() => _selected = c.id);
              await AndroidBridge.setNormalLauncher(c.id);
            },
          ),
      ],
    );
  }
}

class _WarningPicker extends StatelessWidget {
  const _WarningPicker();

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => _TickList(
        title: 'Heads-up',
        note: 'How long before a session starts UILock lets you know.',
        rows: [
          for (final m in SettingsService.warningChoices)
            (
              label: m == 0 ? 'None' : (m == 1 ? '1 minute before' : '$m minutes before'),
              selected: settings.warningMinutes == m,
              onTap: () {
                tick();
                settings.setWarningMinutes(m);
              },
            ),
        ],
      ),
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) {
    final manager = AppScope.of(context).schedules;
    return CardGroup(
      children: [
        SettingRow(
          icon: CupertinoIcons.trash,
          title: 'Erase all sessions',
          titleColor: AppColors.red,
          onTap: () async {
            final running = SessionChecker.findActive(manager.schedules, clock.now());
            if (running != null) {
              final stop = await confirmEndEarly(
                context,
                sessionName: running.name,
                action: 'Continue',
                message: 'A session is running now. Erasing everything ends it straight away.',
              );
              if (!stop || !context.mounted) return;
            }
            final ok = await confirm(
              context,
              title: 'Erase all sessions?',
              message: 'Every session and its wallpaper will be deleted from this phone. '
                  'This can’t be undone.',
              action: 'Erase',
              destructive: true,
            );
            if (ok) await manager.deleteAll();
          },
        ),
      ],
    );
  }
}
