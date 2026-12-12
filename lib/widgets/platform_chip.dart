import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/connection.dart';

/// "Voie 6" chip; switches to the error container when the platform changed
/// (Android: `ConnectionAdapter.bindPlatform`). Hidden when unknown ("?").
class PlatformChip extends StatelessWidget {
  const PlatformChip({super.key, required this.platform, this.changed = false});

  PlatformChip.stop(ConnectionStop stop, {Key? key})
    : this(key: key, platform: stop.platform, changed: stop.platformChanged);

  final String platform;
  final bool changed;

  @override
  Widget build(BuildContext context) {
    if (platform.isEmpty || platform == '?') return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: changed ? scheme.errorContainer : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        AppLocalizations.of(context).plannerPlatform(platform),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: changed
              ? scheme.onErrorContainer
              : scheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
