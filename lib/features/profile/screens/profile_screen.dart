import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/app_scope.dart';
import '../../../core/navigation/app_router.dart';
import '../../../shared/models/anime.dart';
import '../../../shared/widgets/anime_card.dart';
import '../../../shared/widgets/poster_hero.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../library/models/watch_status.dart';
import '../models/user_profile.dart';
import '../widgets/status_breakdown.dart';

/// The signed-in user's own profile, kept up to date as their list changes.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([deps.auth, deps.library, deps.favorites]),
      builder: (context, _) {
        final user = deps.auth.user;
        // Signed out while the page was open (it's about to be popped).
        if (user == null) return const Scaffold();

        return ProfileView(
          profile: UserProfile(
            user: user,
            library: deps.library.entries,
            favorites: deps.favorites.entries,
          ),
          onSignOut: () async {
            final navigator = Navigator.of(context);
            await deps.auth.signOut();
            if (navigator.mounted) navigator.pop();
          },
        );
      },
    );
  }
}

/// A user's profile page: who they are, their stats, and what they watch.
///
/// Draws only from [profile], so it works for any user. [onSignOut] is
/// given for the viewer's own profile, which also shows private details
/// such as their email.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key, required this.profile, this.onSignOut});

  final UserProfile profile;
  final VoidCallback? onSignOut;

  bool get _isOwner => onSignOut != null;

  @override
  Widget build(BuildContext context) {
    final recent = [
      for (final entry in profile.library.take(12)) entry.anime.toAnime(),
    ];
    final favorites = [
      for (final entry in profile.favorites.take(12)) entry.anime.toAnime(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (_isOwner)
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded),
              onPressed: onSignOut,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: Insets.xxl),
        child: Center(
          child: ConstrainedBox(
            // A readable column on wide (web) screens.
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(profile: profile, showEmail: _isOwner),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
                  child: _StatsRow(profile: profile),
                ),
                const SectionHeader(title: 'Anime stats'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(Insets.lg),
                      child: StatusBreakdown(profile: profile),
                    ),
                  ),
                ),
                _AnimeStrip(
                  title: 'Favorites',
                  heroScope: 'profile-favorites',
                  anime: favorites,
                  emptyMessage: _isOwner
                      ? 'Tap the heart on any anime to show it here.'
                      : 'No favorites yet.',
                ),
                _AnimeStrip(
                  title: 'Recently updated',
                  heroScope: 'profile-recent',
                  anime: recent,
                  emptyMessage: _isOwner
                      ? 'Anime you add to your list show up here.'
                      : 'Nothing on their list yet.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profile, required this.showEmail});

  final UserProfile profile;
  final bool showEmail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final user = profile.user;
    final email = user.email;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Insets.lg,
        Insets.xl,
        Insets.lg,
        Insets.xl,
      ),
      child: Column(
        children: [
          // A ring in the accent color sets the photo off from the page.
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: scheme.primary, width: 2),
            ),
            child: UserAvatar(user: user, radius: 44),
          ),
          const SizedBox(height: Insets.md),
          Text(
            user.label,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          if (showEmail && email != null && email != user.label) ...[
            const SizedBox(height: Insets.xs),
            Text(
              email,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final stats = [
      ('Anime', profile.animeCount),
      ('Episodes', profile.episodesWatched),
      ('Completed', profile.countFor(WatchStatus.completed)),
      ('Favorites', profile.favorites.length),
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Insets.lg),
        child: Row(
          children: [
            for (final (label, value) in stats)
              Expanded(
                child: _Stat(label: label, value: value),
              ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            '$value',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Insets.xs),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// A titled, horizontally scrolling row of posters.
class _AnimeStrip extends StatelessWidget {
  const _AnimeStrip({
    required this.title,
    required this.heroScope,
    required this.anime,
    required this.emptyMessage,
  });

  final String title;
  final String heroScope;
  final List<Anime> anime;
  final String emptyMessage;

  static const _cardWidth = 128.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: title),
        if (anime.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
            child: Text(
              emptyMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          SizedBox(
            height: AnimeCard.heightFor(
              _cardWidth,
              MediaQuery.textScalerOf(context),
            ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
              itemCount: anime.length,
              separatorBuilder: (_, _) => const SizedBox(width: Insets.md),
              itemBuilder: (context, index) {
                final item = anime[index];
                final heroTag = posterHeroTag(heroScope, item.malId);
                return SizedBox(
                  width: _cardWidth,
                  child: AnimeCard(
                    anime: item,
                    heroTag: heroTag,
                    onTap: () => AppRouter.openAnimePreview(
                      context,
                      item,
                      heroTag: heroTag,
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
