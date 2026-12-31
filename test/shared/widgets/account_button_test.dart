import 'package:anime_list/core/auth/auth_service.dart';
import 'package:anime_list/core/di/app_dependencies.dart';
import 'package:anime_list/core/storage/key_value_store.dart';
import 'package:anime_list/shared/widgets/account_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_app.dart';

class FakeAuth extends AuthService {
  AppUser? _user;

  @override
  bool get isAvailable => true;

  @override
  bool get isReady => true;

  @override
  AppUser? get user => _user;

  @override
  Future<void> signInWithGoogle() async {
    _user = const AppUser(uid: 'alice', displayName: 'Alice');
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    _user = null;
    notifyListeners();
  }
}

void main() {
  late FakeAuth auth;
  late List<bool> results;

  Future<void> pumpGate(WidgetTester tester) async {
    auth = FakeAuth();
    results = [];
    final deps = AppDependencies(store: InMemoryKeyValueStore(), auth: auth);
    addTearDown(deps.dispose);
    await tester.pumpWidget(
      testApp(
        deps,
        Scaffold(
          appBar: AppBar(actions: const [AccountButton()]),
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(await ensureSignedIn(context)),
              child: const Text('Save'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('a guest is asked to sign in, then the action continues', (
    tester,
  ) async {
    await pumpGate(tester);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(results, isEmpty);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsNothing);
    expect(results, [true]);

    // Already signed in: no prompt the second time.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsNothing);
    expect(results, [true, true]);
  });

  testWidgets('dismissing the sheet cancels the action', (tester) async {
    await pumpGate(tester);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(results, [false]);
  });

  testWidgets('the avatar opens the profile, which can sign out', (
    tester,
  ) async {
    await pumpGate(tester);
    await auth.signInWithGoogle();
    await tester.pump();

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Anime stats'), findsOneWidget);

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(auth.user, isNull);
    expect(find.byTooltip('Sign in'), findsOneWidget);
  });
}
