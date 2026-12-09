import 'package:flutter/cupertino.dart';

import '../app_scope.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_kit.dart';
import 'email_auth_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  bool _googleBusy = false;

  Future<void> _google() async {
    final auth = AppScope.of(context).auth;
    setState(() => _googleBusy = true);
    try {
      await auth.signInWithGoogle();
    } on AuthFailure catch (e) {
      if (mounted) await showMessage(context, e.title, e.message);
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  void _email() {
    final auth = AppScope.of(context).auth;
    if (!auth.isConfigured) {
      showMessage(
        context,
        'Sign-In Not Set Up',
        'This copy of UILock is not connected to Firebase yet. '
            'You can continue without an account for now.',
      );
      return;
    }
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const EmailAuthScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).auth;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.loginBackground,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final h = constraints.maxHeight;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 38),
              child: Column(
                children: [
                  SizedBox(height: h * 0.15),
                  const UILockLogo(size: 60),
                  SizedBox(height: h * 0.19),
                  PillButton(
                    label: 'Log in with Google',
                    expand: true,
                    color: AppColors.button,
                    foreground: AppColors.text,
                    loading: _googleBusy,
                    onPressed: _google,
                  ),
                  const SizedBox(height: 10),
                  PillButton(
                    label: 'Log in with Email',
                    expand: true,
                    color: AppColors.button,
                    foreground: AppColors.text,
                    onPressed: _email,
                  ),
                  const Spacer(),
                  TextAction(
                    label: 'Continue without an account',
                    color: AppColors.textDim,
                    size: 14,
                    onPressed: auth.continueAsGuest,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 2, 0, 18),
                    child: Text(
                      'Your sessions stay on this phone, encrypted. '
                      'Logging in only confirms who you are.',
                      textAlign: TextAlign.center,
                      style: AppText.caption(context, color: AppColors.textFaint).copyWith(fontSize: 12),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class UILockLogo extends StatelessWidget {
  const UILockLogo({super.key, this.size = 60, this.tagline = true});
  final double size;
  final bool tagline;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: size,
      fontWeight: FontWeight.w400,
      height: 1,
      decoration: TextDecoration.none,
    );
    return Semantics(
      label: tagline ? 'UILock. Be Productive.' : 'UILock',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: 'UI', style: style.copyWith(color: AppTheme.accent)),
                TextSpan(text: 'Lock', style: style.copyWith(color: AppTheme.accentPink)),
              ],
            ),
          ),
          if (tagline)
            Text(
              'Be Productive',
              style: AppText.caption(context, color: AppColors.textFaint).copyWith(fontSize: size * 0.18),
            ),
        ],
      ),
    );
  }
}
