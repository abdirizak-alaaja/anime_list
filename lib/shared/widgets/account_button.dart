import 'package:flutter/material.dart';

import '../../core/auth/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/di/app_scope.dart';
import '../../core/navigation/app_router.dart';
import 'google_sign_in_button.dart';
import 'user_avatar.dart';

/// Makes sure someone is signed in before they change their list.
///
/// Browsing is open to everyone; saving needs an account. If nobody is
/// signed in this slides up the sign-in sheet, and returns whether they
/// signed in. Call it first in any handler that adds, edits or removes the
/// user's data.
Future<bool> ensureSignedIn(BuildContext context) async {
  final auth = AppScope.of(context).auth;
  // No accounts on this platform: the list simply lives on the device.
  if (!auth.isAvailable || auth.user != null) return true;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _SignInSheet(auth: auth),
  );
  return auth.user != null;
}

/// App bar action for signing in with Google, or opening the signed-in
/// user's profile. Hidden on platforms where accounts aren't available.
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).auth;
    if (!auth.isAvailable) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final user = auth.user;
        if (user == null) {
          return IconButton(
            tooltip: 'Sign in',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => ensureSignedIn(context),
          );
        }
        return IconButton(
          tooltip: 'Profile',
          icon: UserAvatar(user: user, radius: 14),
          onPressed: () => AppRouter.openProfile(context),
        );
      },
    );
  }
}

/// Bottom sheet asking a guest to sign in with Google.
class _SignInSheet extends StatefulWidget {
  const _SignInSheet({required this.auth});

  final AuthService auth;

  @override
  State<_SignInSheet> createState() => _SignInSheetState();
}

class _SignInSheetState extends State<_SignInSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await widget.auth.signInWithGoogle();
    } on AuthFailure catch (e) {
      error = e.message;
    } on Exception {
      error = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;
    // Close on success so whatever asked for the sign-in can carry on.
    if (widget.auth.user != null) return Navigator.of(context).pop();
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Insets.xl,
          0,
          Insets.xl,
          Insets.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            // Keeps the button a sensible width on wide (web) screens.
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.bookmark_add_outlined,
                  size: 40,
                  color: scheme.primary,
                ),
                const SizedBox(height: Insets.md),
                Text(
                  'Sign in to save',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: Insets.sm),
                Text(
                  'You can browse freely. Sign in to keep your own list and '
                  'favorites, saved to your account and available on all '
                  'your devices.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: Insets.xl),
                GoogleSignInButton(onPressed: _signIn, busy: _busy),
                if (_error case final error?) ...[
                  const SizedBox(height: Insets.md),
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
