import 'package:flutter/material.dart';

import '../../core/auth/auth_service.dart';

/// A user's photo, falling back to their initial.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, required this.radius});

  final AppUser user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final photo = user.photoUrl;
    final initial = user.label.characters.first.toUpperCase();

    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.primaryContainer,
      foregroundImage: photo == null ? null : NetworkImage(photo),
      // Shown while the photo loads, and if it fails to.
      onForegroundImageError: photo == null ? null : (_, _) {},
      child: Text(
        initial,
        style: TextStyle(
          fontSize: radius * 0.9,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}
