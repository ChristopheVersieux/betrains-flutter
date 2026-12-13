import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/common.dart';
import '../models/composition.dart';
import '../models/connection.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'alerts_dialog.dart';
import 'platform_chip.dart';
import 'segmented_tile.dart';
import 'train_unit_image.dart';
import 'trip_track.dart';

/// A journey in the planner list (Android: `ConnectionAdapter`).
///
/// Collapsed: times, delays, platforms, duration, trip track and number of
/// changes. Expanded: every ride with its transfers.
class ConnectionCard extends StatelessWidget {
  const ConnectionCard({
    super.key,
    required this.connection,
    required this.position,
    required this.expanded,
    required this.onTap,
    this.ownAlerts = const [],
    this.onOpenStation,
    this.onOpenTrain,
  });

  /// Tap on a station of the expanded view (→ station board).
  final void Function(ConnectionStop stop)? onOpenStation;

  /// Tap on a train of the expanded view (→ train info).
  final void Function(Leg leg)? onOpenTrain;

  final Connection connection;
  final SegmentPosition position;
  final bool expanded;
  final VoidCallback onTap;

  /// Alerts of this connection that are not shown in the shared banner.
  final List<Alert> ownAlerts;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SegmentedTile(
      position: position,
      detached: expanded,
      color: expanded
          ? scheme.surfaceContainerHighest
          : scheme.surfaceContainer,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Summary(connection: connection, ownAlerts: ownAlerts),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: expanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _Details(
                        connection: connection,
                        onOpenStation: onOpenStation,
                        onOpenTrain: onOpenTrain,
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.connection, required this.ownAlerts});

  final Connection connection;
  final List<Alert> ownAlerts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = connection;
    final subtitle = c.isDirect
        ? '${l10n.plannerDirect} · ${formatTrainName(c.departure.vehicle)}'
        : l10n.plannerChanges(c.changes);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TimeColumn(stop: c.departure, alignEnd: false),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (c.isCanceled)
                    Text(
                      '${l10n.plannerCancelled} · ',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  Text(
                    formatDuration(c.duration),
                    style: theme.textTheme.labelLarge,
                  ),
                  _OccupancyIcon(occupancy: c.occupancy),
                  if (ownAlerts.isNotEmpty)
                    InkResponse(
                      radius: 18,
                      onTap: () => showAlertsDialog(context, ownAlerts),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: scheme.error,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TripTrack(connection: c),
              const SizedBox(height: 8),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _TimeColumn(stop: c.arrival, alignEnd: true),
      ],
    );
  }
}

class _TimeColumn extends StatelessWidget {
  const _TimeColumn({required this.stop, required this.alignEnd});

  final ConnectionStop stop;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final delay = formatDelay(stop.delay);
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          formatClock(stop.time),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: stop.canceled ? scheme.error : scheme.onSurface,
            decoration: stop.canceled ? TextDecoration.lineThrough : null,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        SizedBox(
          height: 18,
          child: delay.isEmpty
              ? null
              : Text(
                  delay,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.delay,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
        const SizedBox(height: 2),
        PlatformChip.stop(stop),
      ],
    );
  }
}

class _OccupancyIcon extends StatelessWidget {
  const _OccupancyIcon({required this.occupancy});

  final Occupancy occupancy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (color, count) = switch (occupancy) {
      Occupancy.low => (scheme.occupancyLow, 1),
      Occupancy.medium => (scheme.occupancyMedium, 2),
      Occupancy.high => (scheme.occupancyHigh, 3),
      Occupancy.unknown => (null, 0),
    };
    if (color == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(
              Icons.person,
              size: 12,
              color: i < count ? color : color.withValues(alpha: 0.25),
            ),
        ],
      ),
    );
  }
}

/// Expanded view: continuous vertical rail timeline (Android: `bg_itinerary`,
/// `row_planner_station`, `row_planner_leg`).
class _Details extends StatelessWidget {
  const _Details({
    required this.connection,
    this.onOpenStation,
    this.onOpenTrain,
  });

  final Connection connection;
  final void Function(ConnectionStop stop)? onOpenStation;
  final void Function(Leg leg)? onOpenTrain;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final legs = connection.legs;
    final children = <Widget>[];

    for (var i = 0; i < legs.length; i++) {
      final leg = legs[i];
      if (i == 0) {
        children.add(
          _TimelineStationRow(
            stop: leg.from,
            isEndpoint: true,
            onTap: onOpenStation,
          ),
        );
      } else {
        final via = connection.vias[i - 1];
        children.add(
          _TimelineStationRow(
            stop: via.arrival,
            isEndpoint: false,
            onTap: onOpenStation,
          ),
        );
      }

      children.add(
        _TimelineLegRow(
          leg: leg,
          transferVia: i > 0 ? connection.vias[i - 1] : null,
          onOpenTrain: onOpenTrain,
          onOpenTransferStation: onOpenStation,
        ),
      );

      if (i == legs.length - 1) {
        children.add(
          _TimelineStationRow(
            stop: leg.to,
            isEndpoint: true,
            isDestination: true,
            onTap: onOpenStation,
          ),
        );
      }
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 12,
                  endIndent: 12,
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _TimelineStationRow extends StatelessWidget {
  const _TimelineStationRow({
    required this.stop,
    required this.isEndpoint,
    this.isDestination = false,
    this.onTap,
  });

  final ConnectionStop stop;
  final bool isEndpoint;
  final bool isDestination;
  final void Function(ConnectionStop stop)? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final delay = formatDelay(stop.delay);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap == null ? null : () => onTap!(stop),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatClock(stop.time),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      decoration: stop.canceled
                          ? TextDecoration.lineThrough
                          : null,
                      color: stop.canceled ? scheme.error : scheme.onSurface,
                    ),
                  ),
                  if (delay.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        delay,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: isDestination ? scheme.surface : scheme.primary,
                shape: BoxShape.circle,
                border: isDestination
                    ? Border.all(color: scheme.primary, width: 3)
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                stop.station,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: isEndpoint ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            PlatformChip.stop(stop),
          ],
        ),
      ),
    );
  }
}

class _TimelineLegRow extends StatelessWidget {
  const _TimelineLegRow({
    required this.leg,
    this.transferVia,
    this.onOpenTrain,
    this.onOpenTransferStation,
  });

  final Leg leg;
  final Via? transferVia;
  final void Function(Leg leg)? onOpenTrain;
  final void Function(ConnectionStop stop)? onOpenTransferStation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = leg.walking
        ? l10n.plannerWalk
        : (leg.vehicleInfo?.shortName ?? formatTrainName(leg.vehicle));
    final rideDuration = leg.to.time.difference(leg.from.time);

    return InkWell(
      key: ValueKey('train_${leg.vehicle}'),
      borderRadius: BorderRadius.circular(12),
      onTap: leg.walking || leg.vehicle == null || onOpenTrain == null
          ? null
          : () => onOpenTrain!(leg),
      child: IntrinsicHeight(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Aligns 4dp rail centered under the 14dp dot (52 + 12 + 5 = 69)
              const SizedBox(width: 69),
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: leg.walking
                      ? scheme.outlineVariant
                      : scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (transferVia != null) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: onOpenTransferStation == null
                              ? null
                              : () => onOpenTransferStation!(
                                  transferVia!.departure,
                                ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: transferVia!.isAtRisk
                                  ? scheme.errorContainer
                                  : scheme.tertiaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule,
                                  size: 16,
                                  color: transferVia!.isAtRisk
                                      ? scheme.onErrorContainer
                                      : scheme.onTertiaryContainer,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.plannerTransferTime(
                                    formatDuration(
                                      transferVia!.realTimeBetween,
                                    ),
                                  ),
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: transferVia!.isAtRisk
                                        ? scheme.onErrorContainer
                                        : scheme.onTertiaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Icon(
                            leg.walking
                                ? Icons.directions_walk
                                : Icons.train,
                            size: 18,
                            color: leg.walking
                                ? scheme.onSurface
                                : scheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: leg.walking
                                  ? scheme.onSurface
                                  : scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (!rideDuration.isNegative) ...[
                            const SizedBox(width: 8),
                            Text(
                              '· ${formatDuration(rideDuration)}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                          const Spacer(),
                          if (!leg.walking && onOpenTrain != null)
                            Icon(
                              Icons.chevron_right,
                              size: 20,
                              color: scheme.onSurfaceVariant,
                            ),
                        ],
                      ),
                      if (!leg.walking && leg.vehicle != null)
                        _LegCompositionPreview(vehicleId: leg.vehicle!),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegCompositionPreview extends StatefulWidget {
  const _LegCompositionPreview({required this.vehicleId});

  final String vehicleId;

  @override
  State<_LegCompositionPreview> createState() => _LegCompositionPreviewState();
}

class _LegCompositionPreviewState extends State<_LegCompositionPreview> {
  Future<TrainComposition?>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= AppScope.of(context)
        .api
        .getComposition(widget.vehicleId)
        .then<TrainComposition?>((c) => c, onError: (_) => null);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TrainComposition?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(minHeight: 2),
          );
        }
        final units = snapshot.data?.units ?? const <CompositionUnit>[];
        if (units.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < units.length; i++) ...[
                  if (i > 0) const SizedBox(width: 1),
                  TrainUnitImage(unit: units[i], scale: 2.2),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
