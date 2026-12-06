import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../firebase_options.dart';
import '../models/app_user.dart';
import 'settings_service.dart';

class AuthFailure implements Exception {
  final String title;
  final String message;
  const AuthFailure(this.title, this.message);

  @override
  String toString() => '$title: $message';
}

class AuthService {
  AuthService(this._settings);

  final SettingsService _settings;

  final user = ValueNotifier<AppUser?>(null);

  bool get isConfigured => _configured;
  bool _configured = false;
  bool _googleReady = false;

  StreamSubscription<User?>? _sub;

  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      _configured = true;
    } catch (e) {
      if (kDebugMode) debugPrint('Firebase not configured: $e');
    }

    if (_configured) {
      try {
        await GoogleSignIn.instance.initialize();
        _googleReady = true;
      } catch (e) {
        if (kDebugMode) debugPrint('Google Sign-In not available: $e');
      }
      _sub = FirebaseAuth.instance.authStateChanges().listen(_onFirebaseUser);
      _onFirebaseUser(FirebaseAuth.instance.currentUser);
    } else if (_settings.guest) {
      user.value = AppUser.guest;
    }
  }

  void dispose() => _sub?.cancel();

  void _onFirebaseUser(User? u) {
    if (u != null) {
      final provider = u.providerData.any((p) => p.providerId == 'google.com')
          ? 'google'
          : 'password';
      user.value = AppUser(
        uid: u.uid,
        email: u.email,
        displayName: u.displayName,
        authProvider: provider,
      );
    } else {
      user.value = _settings.guest ? AppUser.guest : null;
    }
  }

  void _requireConfigured() {
    if (!_configured) {
      throw const AuthFailure(
        'Sign-In Not Set Up',
        'This copy of UILock is not connected to Firebase yet. '
            'You can continue without an account for now.',
      );
    }
  }

  Future<bool> signInWithGoogle() async {
    _requireConfigured();
    if (!_googleReady || !GoogleSignIn.instance.supportsAuthenticate()) {
      throw const AuthFailure(
        'Google Sign-In Unavailable',
        'Google Sign-In is not available on this phone. Try signing in with email.',
      );
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailure('Couldn’t Sign In', 'Google did not return a sign-in token.');
      }
      await FirebaseAuth.instance.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      await _settings.setGuest(false);
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return false;
      }
      throw AuthFailure('Couldn’t Sign In', e.description ?? 'Google Sign-In failed. Please try again.');
    } on FirebaseAuthException catch (e) {
      throw _friendly(e);
    }
  }

  Future<void> signInWithEmail(String email, String password) async {
    _requireConfigured();
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _settings.setGuest(false);
    } on FirebaseAuthException catch (e) {
      throw _friendly(e);
    }
  }

  Future<void> createAccount(String email, String password) async {
    _requireConfigured();
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _settings.setGuest(false);
    } on FirebaseAuthException catch (e) {
      throw _friendly(e);
    }
  }

  Future<void> sendPasswordReset(String email) async {
    _requireConfigured();
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return;
      throw _friendly(e);
    }
  }

  Future<void> continueAsGuest() async {
    await _settings.setGuest(true);
    user.value = AppUser.guest;
  }

  Future<void> signOut() async {
    await _settings.setGuest(false);
    if (_configured) {
      try {
        if (_googleReady) await GoogleSignIn.instance.signOut();
      } catch (_) {
      }
      await FirebaseAuth.instance.signOut();
    }
    user.value = null;
  }

  AuthFailure _friendly(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return const AuthFailure('Invalid Email', 'Please check the email address.');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return const AuthFailure('Couldn’t Sign In', 'The email or password is incorrect.');
      case 'email-already-in-use':
        return const AuthFailure('Account Exists', 'An account with this email already exists. Try signing in instead.');
      case 'weak-password':
        return const AuthFailure('Weak Password', 'Use at least 8 characters, with letters and numbers.');
      case 'user-disabled':
        return const AuthFailure('Account Disabled', 'This account has been disabled.');
      case 'too-many-requests':
        return const AuthFailure('Too Many Attempts', 'Please wait a moment and try again.');
      case 'network-request-failed':
        return const AuthFailure('No Connection', 'Connect to the internet to sign in.');
      case 'operation-not-allowed':
        return const AuthFailure('Not Enabled', 'This sign-in method is turned off in Firebase.');
      default:
        return const AuthFailure('Couldn’t Sign In', 'Something went wrong. Please try again.');
    }
  }
}
