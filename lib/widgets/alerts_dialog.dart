import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/common.dart';
import '../utils/formatters.dart';

/// Shows iRail alerts (headers + descriptions, HTML stripped).
Future<void> showAlertsDialog(BuildContext context, List<Alert> alerts) {
  final l10n = AppLocalizations.of(context);
  final theme = Theme.of(context);
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded),
      title: Text(l10n.plannerAlerts),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final alert in alerts) ...[
              Text(stripHtml(alert.header), style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(stripHtml(alert.description)),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.ok),
        ),
      ],
    ),
  );
}
