import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/connection.dart';
import '../utils/formatters.dart';
import 'web_theme.dart';

/// Time window shown by the [JourneyTimeline]: from the first departure to
/// the last arrival (delays included), rounded out to whole hours.
class TimelineWindow {
  const TimelineWindow(this.start, this.end);

  factory TimelineWindow.of(List<Connection> connections) {
    var first = connections.first.departure.time;
    var last = connections.first.arrival.realTime;
    for (final c in connections) {
      if (c.departure.time.isBefore(first)) first = c.departure.time;
      if (c.arrival.realTime.isAfter(last)) last = c.arrival.realTime;
    }
    // Whole hours: Belgium is a whole number of hours from UTC.
    const hour = 60 * 60 * 1000;
    final s = first.millisecondsSinceEpoch ~/ hour * hour;
    final e = (last.millisecondsSinceEpoch + hour - 1) ~/ hour * hour;
    return TimelineWindow(
      DateTime.fromMillisecondsSinceEpoch(s, isUtc: true),
      DateTime.fromMillisecondsSinceEpoch(math.max(e, s + hour), isUtc: true),
    );
  }

  final DateTime start;
  final DateTime end;

  Duration get span => end.difference(start);

  /// Position of [t] between 0 (start) and 1 (end).
  double fraction(DateTime t) =>
      (t.difference(start).inSeconds / span.inSeconds).clamp(0.0, 1.0);

  /// Whole hours (and half hours when the window is short) for gridlines.
  /// Assumes [start] is on a whole hour.
  List<DateTime> ticks() {
    final step = span.inMinutes <= 180 ? 30 : 60;
    final out = <DateTime>[];
    var t = start;
    while (!t.isAfter(end)) {
      out.add(t);
      t = t.add(Duration(minutes: step));
    }
    return out;
  }
}

/// Every proposed journey on one shared time axis: each row is a journey,
/// each bar a train, gaps are transfers. Lets you compare departure,
/// duration and number of changes at a glance.
class JourneyTimeline extends StatelessWidget {
  const JourneyTimeline({
    super.key,
    required this.connections,
    required this.selected,
    required this.onSelect,
    this.now,
  });

  final List<Connection> connections;
  final int? selected;
  final ValueChanged<int> onSelect;

  /// Current time, drawn as a marker when it falls inside the window.
  final DateTime? now;

  static const labelWidth = 196.0;
  static const rowHeight = 64.0;

  @override
  Widget build(BuildContext context) {
    final window = TimelineWindow.of(connections);
    final c = WebColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final trackWidth = constraints.maxWidth - labelWidth - 16;
        final ticks = window.ticks();
        final nowFraction =
            now != null &&
                now!.isAfter(window.start) &&
                now!.isBefore(window.end)
            ? window.fraction(now!)
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hour scale.
            SizedBox(
              height: 28,
              child: Stack(
                children: [
                  for (final t in ticks)
                    Positioned(
                      left: labelWidth + window.fraction(t) * trackWidth - 20,
                      width: 40,
                      bottom: 6,
                      child: Text(
                        formatClock(t),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: c.steel,
                          fontFeatures: WebType.tabular,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Stack(
              children: [
                // Gridlines behind the rows.
                Positioned.fill(
                  child: CustomPaint(
                    painter: _GridPainter(
                      xs: [
                        for (final t in ticks)
                          labelWidth + window.fraction(t) * trackWidth,
                      ],
                      nowX: nowFraction == null
                          ? null
                          : labelWidth + nowFraction * trackWidth,
                      line: c.rail,
                      nowColor: c.delay,
                    ),
                  ),
                ),
                Column(
                  children: [
                    for (var i = 0; i < connections.length; i++)
                      _Row(
                        key: ValueKey('journey_$i'),
                        connection: connections[i],
                        window: window,
                        trackWidth: trackWidth,
                        selected: selected == i,
                        onTap: () => onSelect(i),
                      ),
                  ],
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.xs,
    required this.nowX,
    required this.line,
    required this.nowColor,
  });

  final List<double> xs;
  final double? nowX;
  final Color line;
  final Color nowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = line
      ..strokeWidth = 1;
    for (final x in xs) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    if (nowX != null) {
      final n = Paint()
        ..color = nowColor
        ..strokeWidth = 2;
      canvas.drawLine(Offset(nowX!, 0), Offset(nowX!, size.height), n);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.xs != xs || old.nowX != nowX || old.line != line;
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.connection,
    required this.window,
    required this.trackWidth,
    required this.selected,
    required this.onTap,
  });

  final Connection connection;
  final TimelineWindow window;
  final double trackWidth;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    final conn = connection;
    final dep = conn.departure;
    final arr = conn.arrival;
    final changes = conn.isDirect
        ? l10n.plannerDirect
        : l10n.plannerChanges(conn.changes);
    final semantics =
        '${formatClock(dep.time)} – ${formatClock(arr.time)}, '
        '${formatDuration(conn.duration)}, $changes'
        '${conn.isCanceled ? ', ${l10n.plannerCancelled}' : ''}';

    final timeStyle = TextStyle(
      fontFamily: WebType.condensed,
      fontSize: 28,
      fontWeight: FontWeight.w600,
      height: 1,
      color: conn.isCanceled ? c.delay : c.ink,
      decoration: conn.isCanceled ? TextDecoration.lineThrough : null,
      fontFeatures: WebType.tabular,
    );

    return Semantics(
      button: true,
      selected: selected,
      label: semantics,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? c.platform.withValues(alpha: 0.82)
            : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: JourneyTimeline.rowHeight,
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: selected ? c.signal : Colors.transparent,
                  width: 4,
                ),
                bottom: BorderSide(color: c.rail.withValues(alpha: 0.6)),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: JourneyTimeline.labelWidth - 4,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16, right: 12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Scales down rather than overflow with large fonts.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(formatClock(dep.time), style: timeStyle),
                                if (dep.delay > 0) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    formatDelay(dep.delay),
                                    style: TextStyle(
                                      color: c.delay,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 14),
                                Text(
                                  formatClock(arr.time),
                                  style: timeStyle.copyWith(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w500,
                                    color: c.steel,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              formatDuration(conn.duration),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                changes,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13, color: c.steel),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: trackWidth,
                  height: JourneyTimeline.rowHeight,
                  child: _Track(
                    connection: conn,
                    window: window,
                    width: trackWidth,
                    selected: selected,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The bars of one journey, placed on the shared time axis.
class _Track extends StatelessWidget {
  const _Track({
    required this.connection,
    required this.window,
    required this.width,
    required this.selected,
  });

  final Connection connection;
  final TimelineWindow window;
  final double width;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    final legs = connection.legs;
    final canceled = connection.isCanceled;
    final children = <Widget>[];
    for (var i = 0; i < legs.length; i++) {
      final leg = legs[i];
      final x0 = window.fraction(leg.from.time) * width;
      final x1 = window.fraction(leg.to.time) * width;
      final w = math.max(x1 - x0, 6.0);
      final fill = canceled
          ? c.delay.withValues(alpha: 0.25)
          : leg.walking
          ? c.rail
          : (selected ? c.signal : c.ink);
      children.add(
        Positioned(
          left: x0,
          top: 22,
          width: w,
          height: 20,
          child: Container(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(3),
              border: selected && !canceled
                  ? Border.all(color: WebPalette.ink, width: 1.5)
                  : null,
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: w > 62 && !leg.walking
                ? Text(
                    leg.vehicleInfo?.shortName ?? formatTrainName(leg.vehicle),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected || canceled
                          ? WebPalette.ink
                          : (Theme.of(context).brightness == Brightness.dark
                                ? WebPalette.concourseDark
                                : Colors.white),
                    ),
                  )
                : null,
          ),
        ),
      );
      // Arrival delay: a red extension after the scheduled end.
      if (leg.to.delay > 0 && !canceled) {
        final xd = window.fraction(leg.to.realTime) * width;
        children.add(
          Positioned(
            left: x1,
            top: 29,
            width: math.max(xd - x1, 3.0),
            height: 6,
            child: ColoredBox(color: c.delay),
          ),
        );
      }
    }
    return Stack(clipBehavior: Clip.none, children: children);
  }
}
