import 'package:flutter/cupertino.dart';
import '../app_scope.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_kit.dart';

class EmailAuthScreen extends StatefulWidget {
  const EmailAuthScreen({super.key});

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

enum _Mode { signIn, create }

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  _Mode _mode = _Mode.signIn;
  bool _busy = false;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _emailOk => _emailPattern.hasMatch(_email.text.trim());

  bool get _passwordStrong =>
      _password.text.length >= 8 &&
      RegExp(r'[A-Za-z]').hasMatch(_password.text) &&
      RegExp(r'\d').hasMatch(_password.text);

  bool get _canSubmit {
    if (!_emailOk || _password.text.isEmpty) return false;
    if (_mode == _Mode.create) return _passwordStrong && _confirm.text == _password.text;
    return true;
  }

  Future<void> _submit() async {
    if (!_canSubmit || _busy) return;
    final auth = AppScope.of(context).auth;
    setState(() => _busy = true);
    try {
      if (_mode == _Mode.signIn) {
        await auth.signInWithEmail(_email.text, _password.text);
      } else {
        await auth.createAccount(_email.text, _password.text);
      }
    } on AuthFailure catch (e) {
      if (mounted) await showMessage(context, e.title, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    if (!_emailOk) {
      await showMessage(context, 'Enter Your Email', 'Type your email address above first.');
      return;
    }
    final auth = AppScope.of(context).auth;
    try {
      await auth.sendPasswordReset(_email.text);
      if (!mounted) return;
      await showMessage(
        context,
        'Check Your Email',
        'If an account exists for ${_email.text.trim()}, a link to reset the password is on its way.',
      );
    } on AuthFailure catch (e) {
      if (mounted) await showMessage(context, e.title, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final creating = _mode == _Mode.create;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.loginBackground,
      child: Column(
        children: [
          const TopBar(title: 'Log in with Email', color: AppColors.loginBackground),
          Expanded(
            child: SafeArea(
              top: false,
              child: AutofillGroup(
                child: ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(38, 12, 38, 32),
                  children: [
                    PillSwitch<_Mode>(
                      value: _mode,
                      options: const {_Mode.signIn: 'Log In', _Mode.create: 'Create Account'},
                      onChanged: (m) => setState(() => _mode = m),
                    ),
                    const SizedBox(height: 24),
                    FieldPill(
                      controller: _email,
                      hint: 'Email',
                      color: AppColors.button,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 10),
                    FieldPill(
                      controller: _password,
                      hint: 'Password',
                      color: AppColors.button,
                      obscure: true,
                      textInputAction: creating ? TextInputAction.next : TextInputAction.go,
                      autofillHints: [creating ? AutofillHints.newPassword : AutofillHints.password],
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) {
                        if (!creating) _submit();
                      },
                    ),
                    if (creating) ...[
                      const SizedBox(height: 10),
                      FieldPill(
                        controller: _confirm,
                        hint: 'Type the password again',
                        color: AppColors.button,
                        obscure: true,
                        textInputAction: TextInputAction.go,
                        autofillHints: const [AutofillHints.newPassword],
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _confirm.text.isNotEmpty && _confirm.text != _password.text
                            ? 'The passwords don’t match.'
                            : 'Use at least 8 characters, with letters and numbers.',
                        textAlign: TextAlign.center,
                        style: AppText.footnote(
                          context,
                          color: _confirm.text.isNotEmpty && _confirm.text != _password.text
                              ? AppColors.red
                              : AppColors.textDim,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    PillButton(
                      label: creating ? 'Create Account' : 'Log In',
                      expand: true,
                      loading: _busy,
                      onPressed: _canSubmit ? _submit : null,
                    ),
                    if (!creating)
                      Center(
                        child: TextAction(
                          label: 'Forgot password?',
                          color: AppColors.textDim,
                          size: 14,
                          onPressed: _forgotPassword,
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      'Your password is sent securely to Firebase Authentication '
                      'and is never stored on this phone.',
                      textAlign: TextAlign.center,
                      style: AppText.caption(context, color: AppColors.textFaint).copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
