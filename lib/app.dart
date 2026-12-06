import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'app_scope.dart';
import 'models/app_user.dart';
import 'screens/sign_in_screen.dart';
import 'services/android_bridge.dart';
import 'services/app_repository.dart';
import 'theme/app_theme.dart';
import 'widgets/ui_kit.dart';
import 'screens/onboarding_screen.dart';

class UILockApp extends StatefulWidget {
  const UILockApp({super.key, required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  State<UILockApp> createState() => _UILockAppState();
}

class _UILockAppState extends State<UILockApp> {
  late final AppServices _services = AppScope.of(context);
  bool _started = false;
  bool _firstUserEvent = true;
  String? _currentUid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    _services.permissions.start();
    _services.auth.user.addListener(_onUserChanged);
    _onUserChanged();

    AndroidBridge.listen(
      onShowFocus: _services.launcher.showFocusRoot,
      onSessionChanged: _services.scheduler.checkCurrentTime,
    );

    AppRepository.instance.refresh().catchError((_) {});
  }

  @override
  void dispose() {
    _services.auth.user.removeListener(_onUserChanged);
    _services.scheduler.stopMonitoring();
    _services.permissions.stop();
    super.dispose();
  }

  Future<void> _onUserChanged() async {
    final AppUser? user = _services.auth.user.value;
    if (!_firstUserEvent && user?.uid == _currentUid) return;
    _firstUserEvent = false;
    _currentUid = user?.uid;

    widget.navigatorKey.currentState?.popUntil((r) => r.isFirst);

    if (user == null) {
      _services.scheduler.stopMonitoring();
      _services.launcher.activateNormalMode(appInForeground: false);
      await _services.schedules.unload();
    } else {
      await _services.schedules.load(user.uid);
      _services.scheduler.startMonitoring();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = _services.settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => CupertinoApp(
        title: 'UILock',
        navigatorKey: widget.navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(brightness: settings.brightness),
        home: const _RootGate(),
      ),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    return ValueListenableBuilder<AppUser?>(
      valueListenable: services.auth.user,
      builder: (context, user, _) {
        if (user == null) return const SignInScreen();
        return ListenableBuilder(
          listenable: Listenable.merge([services.settings, services.launcher]),
          builder: (context, _) {
            // TEMPORARY (iteration 9): Sessions comes in iteration 10, Focus in 11.
            final Widget page = services.settings.onboardingDone
                ? const _WorkInProgress()
                : const OnboardingScreen();
            final overlay = services.launcher.isFocus
                ? SystemUiOverlayStyle.light
                : (CupertinoTheme.brightnessOf(context) == Brightness.dark
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark);
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlay.copyWith(
                systemNavigationBarColor: const Color(0x00000000),
                statusBarColor: const Color(0x00000000),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: KeyedSubtree(
                  key: ValueKey(page.runtimeType),
                  child: page,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// TEMPORARY (iterations 8-9): stands in for the Sessions screen, which
/// arrives in iteration 10. Delete it then.
class _WorkInProgress extends StatelessWidget {
  const _WorkInProgress();

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('You are logged in.', style: AppText.title3(context)),
            const SizedBox(height: 20),
            PillButton(
              label: 'Log Out',
              onPressed: () => AppScope.of(context).auth.signOut(),
            ),
          ],
        ),
      ),
    );
  }
}
