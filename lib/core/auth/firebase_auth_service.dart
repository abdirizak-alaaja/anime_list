import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'auth_service.dart';

/// Google sign-in backed by Firebase Authentication.
class FirebaseAuthService extends AuthService {
  FirebaseAuthService(this._auth) {
    _subscription = _auth.userChanges().listen((user) {
      _user = user == null
          ? null
          : AppUser(
              uid: user.uid,
              displayName: user.displayName,
              email: user.email,
              photoUrl: user.photoURL,
            );
      _ready = true;
      notifyListeners();
    });
  }

  final FirebaseAuth _auth;
  late final StreamSubscription<User?> _subscription;
  Future<void>? _googleInit;
  AppUser? _user;
  bool _ready = false;

  @override
  bool get isAvailable => true;

  @override
  bool get isReady => _ready;

  @override
  AppUser? get user => _user;

  @override
  Future<void> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        await _auth.signInWithPopup(GoogleAuthProvider());
        return;
      }
      await (_googleInit ??= GoogleSignIn.instance.initialize());
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailure('Google did not return a sign-in token.');
      }
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      throw AuthFailure(
        e.description ?? 'Google sign-in failed (${e.code.name}).',
      );
    } on FirebaseAuthException catch (e) {
      const dismissed = {
        'popup-closed-by-user',
        'cancelled-popup-request',
        'user-cancelled',
      };
      if (dismissed.contains(e.code)) return;
      throw AuthFailure(e.message ?? 'Sign-in failed (${e.code}).');
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb && _googleInit != null) {
      // Forget the Google account too, so the next sign-in shows the
      // account chooser instead of silently reusing this one.
      try {
        await GoogleSignIn.instance.signOut();
      } on GoogleSignInException {
        // The Firebase session is already gone; nothing more to do.
      }
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
