import 'package:anime_list/core/auth/auth_service.dart';
import 'package:anime_list/core/storage/key_value_store.dart';
import 'package:anime_list/features/favorites/data/favorites_storage.dart';
import 'package:anime_list/features/favorites/repositories/favorites_repository.dart';
import 'package:anime_list/features/library/data/library_storage.dart';
import 'package:anime_list/features/library/models/watch_status.dart';
import 'package:anime_list/features/library/repositories/library_repository.dart';
import 'package:anime_list/features/profile/models/user_profile.dart';
import 'package:anime_list/features/profile/screens/profile_screen.dart';
import 'package:anime_list/shared/models/anime.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_app.dart';

Anime anime(int id, {int? episodes}) =>
    Anime.fromJson({'mal_id': id, 'title': 'Anime $id', 'episodes': episodes})!;

Future<UserProfile> buildProfile() async {
  final library = LibraryRepository(LibraryStorage(InMemoryKeyValueStore()));
  final favorites = FavoritesRepository(
    FavoritesStorage(InMemoryKeyValueStore()),
  );
  await library.add(anime(1, episodes: 12), status: WatchStatus.completed);
  await library.add(anime(2, episodes: 24), status: WatchStatus.watching);
  await library.setEpisodesWatched(2, 5);
  await library.add(anime(3));
  await favorites.add(anime(7));

  return UserProfile(
    user: const AppUser(
      uid: 'alice',
      displayName: 'Alice',
      email: 'alice@example.com',
    ),
    library: library.entries,
    favorites: favorites.entries,
  );
}

void main() {
  test('stats are derived from the list', () async {
    final profile = await buildProfile();

    expect(profile.animeCount, 3);
    expect(profile.episodesWatched, 17);
    expect(profile.countFor(WatchStatus.completed), 1);
    expect(profile.countFor(WatchStatus.planToWatch), 1);
  });

  testWidgets('own profile shows stats, email and sign out', (tester) async {
    final profile = await buildProfile();
    var signedOut = false;
    await tester.pumpWidget(
      testApp(
        testDependencies(),
        ProfileView(profile: profile, onSignOut: () => signedOut = true),
      ),
    );

    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('alice@example.com'), findsOneWidget);
    expect(find.text('Episodes'), findsOneWidget);
    expect(find.text('17'), findsOneWidget);
    expect(find.text('Anime 7'), findsOneWidget);

    await tester.tap(find.byTooltip('Sign out'));
    expect(signedOut, isTrue);
  });

  testWidgets("someone else's profile hides email and sign out", (
    tester,
  ) async {
    final profile = await buildProfile();
    await tester.pumpWidget(
      testApp(testDependencies(), ProfileView(profile: profile)),
    );

    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('alice@example.com'), findsNothing);
    expect(find.byTooltip('Sign out'), findsNothing);
  });
}
