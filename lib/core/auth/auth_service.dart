import 'package:flutter/foundation.dart';

/// The signed-in account, as much of it as the UI needs.
@immutable
class AppUser {
  const AppUser({
    required this.uid,
    this.displayName,
    this.email,
    this.photoUrl,
  });

  final String uid;
  final String? displayName;
  final String? email;
  final String? photoUrl;

  /// Best available label for the account.
  String get label => displayName ?? email ?? 'Signed in';
}

/// Thrown when signing in fails for a reason worth showing the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Who is signed in. Notifies listeners whenever that changes.
abstract class AuthService extends ChangeNotifier {
  /// Whether accounts work on this platform at all. When `false` the
  /// sign-in UI is hidden and the app stays local-only.
  bool get isAvailable;

  /// Whether the previous session has been restored yet. Until then,
  /// [user] being `null` doesn't mean the user is signed out.
  bool get isReady;

  AppUser? get user;

  /// Signs in with Google. Returns quietly if the user cancels; throws
  /// [AuthFailure] otherwise.
  Future<void> signInWithGoogle();

  Future<void> signOut();
}

/// An [AuthService] with no accounts: used on platforms without Firebase
/// and as the default in tests.
class NoAuthService extends AuthService {
  @override
  bool get isAvailable => false;

  @override
  bool get isReady => true;

  @override
  AppUser? get user => null;

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signOut() async {}
}
