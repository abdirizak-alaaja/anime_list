import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../library/models/watch_status.dart';
import '../models/user_profile.dart';

/// How a user's list splits across watch statuses: a proportional bar
/// with a count for each status underneath.
class StatusBreakdown extends StatelessWidget {
  const StatusBreakdown({super.key, required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final counts = {
      for (final status in WatchStatus.values) status: profile.countFor(status),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: profile.animeCount == 0
                ? ColoredBox(color: theme.colorScheme.surfaceContainerHighest)
                : Row(
                    children: [
                      for (final MapEntry(key: status, value: count)
                          in counts.entries)
                        if (count > 0)
                          Expanded(
                            flex: count,
                            child: ColoredBox(
                              color: status.colorFor(brightness),
                            ),
                          ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: Insets.md),
        for (final MapEntry(key: status, value: count) in counts.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Insets.xs),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: status.colorFor(brightness),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: Insets.md),
                Expanded(
                  child: Text(status.label, style: theme.textTheme.bodyMedium),
                ),
                Text('$count', style: theme.textTheme.titleSmall),
              ],
            ),
          ),
      ],
    );
  }
}
