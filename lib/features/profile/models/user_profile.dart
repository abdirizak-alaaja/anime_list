import '../../../core/auth/auth_service.dart';
import '../../favorites/models/favorite_entry.dart';
import '../../library/models/library_entry.dart';
import '../../library/models/watch_status.dart';

/// Everything a profile page shows about one user.
///
/// Plain data with no ties to the signed-in session, so the same page can
/// later show someone else's profile loaded from the cloud.
class UserProfile {
  const UserProfile({
    required this.user,
    required this.library,
    required this.favorites,
  });

  final AppUser user;

  /// List entries, most recently updated first.
  final List<LibraryEntry> library;

  /// Favorites, most recently added first.
  final List<FavoriteEntry> favorites;

  int get animeCount => library.length;

  int get episodesWatched =>
      library.fold(0, (sum, entry) => sum + entry.episodesWatched);

  int countFor(WatchStatus status) =>
      library.where((entry) => entry.status == status).length;
}
