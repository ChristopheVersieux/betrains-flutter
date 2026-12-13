import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/common.dart';
import '../models/connection.dart';
import '../utils/formatters.dart';
import 'web_theme.dart';

/// The selected journey, read top to bottom like a line diagram: each stop
/// is a dot on the line, each train a labelled segment, transfers break the
/// line. Station names and trains open their own pages.
class JourneyDetail extends StatelessWidget {
  const JourneyDetail({
    super.key,
    required this.connection,
    required this.onOpenStation,
    required this.onOpenTrain,
    this.alerts = const [],
    this.onShowAlerts,
  });

  final Connection connection;
  final void Function(ConnectionStop stop) onOpenStation;
  final void Function(Leg leg) onOpenTrain;
  final List<Alert> alerts;
  final VoidCallback? onShowAlerts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    final theme = Theme.of(context);
    final conn = connection;
    final legs = conn.legs;

    final items = <Widget>[];
    for (var i = 0; i < legs.length; i++) {
      final leg = legs[i];
      if (i == 0) {
        items.add(
          _StopRow(
            stop: leg.from,
            onTap: () => onOpenStation(leg.from),
          ),
        );
      } else {
        final via = conn.vias[i - 1];
        items.add(
          _TransferStationBlock(
            arrival: legs[i - 1].to,
            departure: leg.from,
            transferText: l10n.plannerTransferTime(
              formatDuration(via.realTimeBetween),
            ),
            risky: via.isAtRisk,
            onTap: () => onOpenStation(legs[i - 1].to),
          ),
        );
      }
      items.add(
        _LegRow(
          leg: leg,
          towards: leg.from.direction == null
              ? null
              : l10n.plannerTowards(leg.from.direction!),
          walkLabel: l10n.plannerWalk,
          onTap: leg.walking || leg.vehicle == null
              ? null
              : () => onOpenTrain(leg),
        ),
      );
    }
    if (legs.isNotEmpty) {
      items.add(
        _StopRow(
          stop: legs.last.to,
          onTap: () => onOpenStation(legs.last.to),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${formatClock(conn.departure.time)} – ${formatClock(conn.arrival.time)}',
          style: theme.textTheme.displaySmall,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            Text(
              formatDuration(conn.duration),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              conn.isDirect
                  ? l10n.plannerDirect
                  : l10n.plannerChanges(conn.changes),
              style: TextStyle(fontSize: 16, color: c.steel),
            ),
            if (conn.isCanceled)
              Text(
                l10n.plannerCancelled,
                style: TextStyle(
                  fontSize: 16,
                  color: c.delay,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        if (alerts.isNotEmpty) ...[
          const SizedBox(height: 16),
          Material(
            color: c.signalSoft,
            borderRadius: BorderRadius.circular(4),
            child: InkWell(
              onTap: onShowAlerts,
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        alerts.map((a) => stripHtml(a.header)).join('\n'),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            Divider(
              height: 1,
              thickness: 1,
              color: c.rail.withValues(alpha: 0.45),
            ),
          items[i],
        ],
      ],
    );
  }
}

const _lineX = 64.0;

class _StopRow extends StatelessWidget {
  const _StopRow({required this.stop, required this.onTap});

  final ConnectionStop stop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        hoverColor: c.ink.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(6),
        child: _StopRowContent(stop: stop),
      ),
    );
  }
}

class _StopRowContent extends StatelessWidget {
  const _StopRowContent({required this.stop});

  final ConnectionStop stop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
            SizedBox(
              width: _lineX - 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatClock(stop.time),
                    style: TextStyle(
                      fontFamily: WebType.condensed,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      fontFeatures: WebType.tabular,
                      color: stop.canceled ? c.delay : c.ink,
                      decoration: stop.canceled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (stop.delay > 0)
                    Text(
                      formatDelay(stop.delay),
                      style: TextStyle(
                        color: c.delay,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 32,
              child: Center(
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: c.platform,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.ink, width: 3),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Text(
                stop.station,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (stop.hasPlatform)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: stop.platformChanged ? c.delay : c.ink,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  l10n.plannerPlatform(stop.platform),
                  style: TextStyle(
                    color: stop.platformChanged
                        ? Colors.white
                        : (Theme.of(context).brightness == Brightness.dark
                              ? WebPalette.concourseDark
                              : Colors.white),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    fontFeatures: WebType.tabular,
                  ),
                ),
              ),
          ],
        ),
      );
  }
}

class _LegRow extends StatelessWidget {
  const _LegRow({
    required this.leg,
    required this.towards,
    required this.walkLabel,
    required this.onTap,
  });

  final Leg leg;
  final String? towards;
  final String walkLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    final name = leg.walking
        ? walkLabel
        : (leg.vehicleInfo?.shortName ?? formatTrainName(leg.vehicle));
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: ValueKey('detailTrain_${leg.vehicle}'),
        onTap: onTap,
        hoverColor: c.ink.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(6),
        child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _lineX - 16,
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  formatDuration(leg.duration),
                  style: TextStyle(color: c.steel, fontSize: 13),
                ),
              ),
            ),
            SizedBox(
              width: 32,
              child: Center(
                child: Container(
                  width: 6,
                  color: leg.walking ? c.rail : WebPalette.signal,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 8,
                ),
                child: Row(
                  children: [
                    Icon(
                      leg.walking ? Icons.directions_walk : Icons.train,
                      size: 18,
                      color: c.ink,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: name,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                              ),
                            ),
                            if (towards != null)
                              TextSpan(
                                text: '   $towards',
                                style: TextStyle(color: c.steel),
                              ),
                          ],
                        ),
                      ),
                    ),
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

class _TransferStationBlock extends StatelessWidget {
  const _TransferStationBlock({
    required this.arrival,
    required this.departure,
    required this.transferText,
    required this.risky,
    required this.onTap,
  });

  final ConnectionStop arrival;
  final ConnectionStop departure;
  final String transferText;
  final bool risky;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        hoverColor: c.ink.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StopRowContent(stop: arrival),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const SizedBox(width: _lineX - 16),
                  SizedBox(
                    width: 32,
                    child: Center(
                      child: Icon(Icons.more_vert, size: 18, color: c.steel),
                    ),
                  ),
                  Icon(
                    Icons.transfer_within_a_station,
                    size: 18,
                    color: risky ? c.delay : c.steel,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      transferText,
                      style: TextStyle(
                        color: risky ? c.delay : c.steel,
                        fontWeight: risky ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _StopRowContent(stop: departure),
          ],
        ),
      ),
    );
  }
}
