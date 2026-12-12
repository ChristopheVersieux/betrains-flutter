import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/irail_exception.dart';
import '../theme/app_theme.dart';

/// Localised title and detail for an iRail error
/// (Android: `PlannerFragment.showErrorDialog`).
(String title, String? detail) describeError(
  AppLocalizations l10n,
  Object error,
) => switch (error) {
  IrailNetworkException() => (l10n.checkConnection, null),
  IrailHttpException(isStationNotFound: true) => (
    l10n.searchNoResult,
    error.message,
  ),
  IrailHttpException(isServerError: true) => (
    l10n.irailIssue,
    l10n.irailIssueDetail,
  ),
  IrailHttpException(:final statusCode, :final message) => (
    '${l10n.apiErrorTitle} (HTTP $statusCode)',
    message,
  ),
  IrailFormatException(:final message) => (l10n.irailIssue, message),
  _ => (l10n.genericError, null),
};

/// Error container card with a retry button.
class ErrorCard extends StatelessWidget {
  const ErrorCard({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (title, detail) = describeError(l10n, error);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(AppTheme.groupRadius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.error_outline, color: scheme.onErrorContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              if (detail != null)
                Padding(
                  padding: const EdgeInsets.only(left: 36, top: 4, right: 8),
                  child: Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onErrorContainer,
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: onRetry, child: Text(l10n.retry)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Centred message with an icon (empty states).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}
