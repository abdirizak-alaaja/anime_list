import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/auth/firebase_auth_service.dart';
import 'core/di/app_dependencies.dart';
import 'core/network/jikan_http_client.dart';
import 'core/network/saved_responses.dart';
import 'core/storage/key_value_store.dart';
import 'core/sync/firebase_cloud_store.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final (prefs, savedResponses) = await (
    SharedPreferences.getInstance(),
    openSavedResponseStore(),
  ).wait;
  final firebaseReady = await _initFirebase();
  final dependencies = AppDependencies(
    store: SharedPreferencesKeyValueStore(prefs),
    httpClient: JikanHttpClient(savedResponses: savedResponses),
    auth: firebaseReady ? FirebaseAuthService(FirebaseAuth.instance) : null,
    cloud: firebaseReady ? FirebaseCloudStore(FirebaseDatabase.instance) : null,
  );

  runApp(AnimeListApp(dependencies: dependencies));
}

/// Starts Firebase, or returns `false` on platforms it isn't configured
/// for, where the app keeps working as a local-only guest.
Future<bool> _initFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (!kIsWeb) {
      // Queue writes made offline on disk so they survive a restart.
      FirebaseDatabase.instance.setPersistenceEnabled(true);
    }
    return true;
  } on UnsupportedError {
    return false;
  } on Exception catch (e) {
    debugPrint('Firebase unavailable, running local-only: $e');
    return false;
  }
}
