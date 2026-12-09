import 'package:flutter/cupertino.dart';
import '../app_scope.dart';
import '../services/android_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_kit.dart';
import 'sign_in_screen.dart' show UILockLogo;

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _showPermissions = false;

  Future<void> _finish() => AppScope.of(context).settings.setOnboardingDone(true);

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _showPermissions
              ? _PermissionsStep(key: const ValueKey('perm'), onDone: _finish)
              : _WelcomeStep(
                  key: const ValueKey('welcome'),
                  onContinue: () => setState(() => _showPermissions = true),
                ),
        ),
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                const SizedBox(height: 48),
                Text('Welcome to', textAlign: TextAlign.center, style: AppText.title3(context)),
                const SizedBox(height: 10),
                const Center(child: UILockLogo(size: 52)),
                const SizedBox(height: 40),
                const _Feature(
                  icon: CupertinoIcons.calendar,
                  title: 'Plan your focus',
                  text: 'Choose the hours and days when your phone should help you focus.',
                ),
                const _Feature(
                  icon: CupertinoIcons.moon,
                  title: 'Turns on by itself',
                  text: 'At the start time, a calm home screen with just three apps takes over, '
                      'then steps aside when the session ends.',
                ),
                const _Feature(
                  icon: CupertinoIcons.list_bullet,
                  title: 'Never locked out',
                  text: 'Every other app is still one tap away in the Menu. '
                      'It just takes a moment longer to reach.',
                ),
                const _Feature(
                  icon: CupertinoIcons.lock_shield,
                  title: 'Private by design',
                  text: 'Your sessions are encrypted and stay on this phone.',
                ),
              ],
            ),
          ),
          PillButton(label: 'Continue', expand: true, height: 50, onPressed: onContinue),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52,
            child: Icon(icon, size: 30, color: AppTheme.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.headline(context)),
                const SizedBox(height: 2),
                Text(text, style: AppText.subheadline(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionsStep extends StatelessWidget {
  const _PermissionsStep({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final permissions = AppScope.of(context).permissions;
    return ValueListenableBuilder<PermissionState>(
      valueListenable: permissions.state,
      builder: (context, state, _) {
        return Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  const SizedBox(height: 40),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      children: [
                        Text(
                          'Let UILock switch\non time',
                          textAlign: TextAlign.center,
                          style: AppText.title1(context).copyWith(height: 1.15),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'UILock needs a few permissions so it can turn Focus on '
                          'and off by itself, even when the app is closed.',
                          textAlign: TextAlign.center,
                          style: AppText.subheadline(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: PermissionList(state: state, onChanged: permissions.refresh),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(26, 10, 26, 0),
                    child: Text(PermissionList.explanation, style: AppText.footnote(context)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 0),
              child: PillButton(
                label: state.essentialsGranted ? 'Continue' : 'Continue anyway',
                expand: true,
                height: 50,
                onPressed: onDone,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 8, 28, 16),
              child: Text(
                'You can change these at any time in UILock Settings.',
                textAlign: TextAlign.center,
                style: AppText.footnote(context),
              ),
            ),
          ],
        );
      },
    );
  }
}

class PermissionList extends StatelessWidget {
  const PermissionList({super.key, required this.state, required this.onChanged});

  final PermissionState state;
  final Future<void> Function() onChanged;

  Future<void> _home(BuildContext context) async {
    final answer = await AndroidBridge.requestHomeRole();
    if (answer == 'unavailable') await AndroidBridge.openHomeSettings();
    await onChanged();
  }

  Future<void> _notifications() async {
    final granted = await AndroidBridge.requestNotifications();
    if (!granted) await AndroidBridge.openNotificationSettings();
    await onChanged();
  }

  static const explanation =
      'Android only lets the default home app open a screen by itself, '
      'which is why UILock asks to be it. Outside sessions, the Home button '
      'takes you straight to your usual home screen.';

  @override
  Widget build(BuildContext context) {
    return CardGroup(
      children: [
        _PermissionRow(
          icon: CupertinoIcons.house,
          title: 'Default home app',
          subtitle: 'Shows Focus when you press Home',
          granted: state.defaultHome,
          onTap: () => _home(context),
        ),
        _PermissionRow(
          icon: CupertinoIcons.bell,
          title: 'Notifications',
          subtitle: 'A heads-up before each session',
          granted: state.notifications,
          onTap: _notifications,
        ),
        _PermissionRow(
          icon: CupertinoIcons.alarm,
          title: 'Alarms & reminders',
          subtitle: 'Starts and ends on the exact minute',
          granted: state.exactAlarms,
          onTap: AndroidBridge.openExactAlarmSettings,
        ),
        _PermissionRow(
          icon: CupertinoIcons.rectangle_stack,
          title: 'Open over other apps',
          subtitle: 'Optional backup for some phones',
          granted: state.overlay,
          onTap: AndroidBridge.openOverlaySettings,
        ),
      ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SettingRow(
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: granted ? null : onTap,
      trailing: granted
          ? const Icon(CupertinoIcons.checkmark_alt_circle_fill, color: AppColors.green, size: 26)
          : PillButton(label: 'Allow', height: 32, onPressed: onTap),
    );
  }
}
