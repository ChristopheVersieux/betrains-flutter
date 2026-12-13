import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/connection.dart';
import '../utils/formatters.dart';
import 'web_theme.dart';

/// A stretch of the window with no train at all (typically the night),
/// drawn as a short break instead of to scale.
class TimelineGap {
  const TimelineGap(this.from, this.to);
  final DateTime from;
  final DateTime to;
}

/// Time window shown by the [JourneyTimeline]: from the first departure to
/// the last arrival (delays included), rounded out to whole hours. Whole
/// hours without any journey (at least [minGap]) are collapsed into
/// [gaps], so a list that runs through the night keeps readable bars.
class TimelineWindow {
  TimelineWindow(this.start, this.end, [this.gaps = const []]);

  /// Shortest empty stretch worth collapsing.
  static const minGap = Duration(hours: 2);

  /// Width of a collapsed stretch, expressed in minutes of the scale.
  static const gapMinutes = 48;

  factory TimelineWindow.of(List<Connection> connections) {
    const hour = 60 * 60 * 1000;
    int floorH(DateTime t) => t.millisecondsSinceEpoch ~/ hour * hour;
    int ceilH(DateTime t) =>
        (t.millisecondsSinceEpoch + hour - 1) ~/ hour * hour;
    DateTime at(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

    // Busy intervals, merged.
    final spans = [
      for (final c in connections) (c.departure.time, c.arrival.realTime),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final merged = <(DateTime, DateTime)>[];
    for (final s in spans) {
      if (merged.isNotEmpty && !s.$1.isAfter(merged.last.$2)) {
        if (s.$2.isAfter(merged.last.$2)) {
          merged[merged.length - 1] = (merged.last.$1, s.$2);
        }
      } else {
        merged.add(s);
      }
    }
    // Whole hours: Belgium is a whole number of hours from UTC.
    final s = floorH(merged.first.$1);
    final e = math.max(ceilH(merged.last.$2), s + hour);
    final gaps = <TimelineGap>[];
    for (var i = 0; i + 1 < merged.length; i++) {
      // Keep the hour after the last arrival and before the next departure.
      final from = ceilH(merged[i].$2);
      final to = floorH(merged[i + 1].$1);
      if (to - from >= minGap.inMilliseconds) {
        gaps.add(TimelineGap(at(from), at(to)));
      }
    }
    return TimelineWindow(at(s), at(e), gaps);
  }

  final DateTime start;
  final DateTime end;
  final List<TimelineGap> gaps;

  Duration get span => end.difference(start);

  /// Length of the scale in minutes, collapsed stretches counted short.
  double get _scaleMinutes => _scaleAt(end);

  double _scaleAt(DateTime t) {
    var minutes = t.difference(start).inSeconds / 60;
    for (final g in gaps) {
      if (!t.isAfter(g.from)) break;
      final real = g.to.difference(g.from).inSeconds / 60;
      if (t.isBefore(g.to)) {
        // Inside a break: proportionally within its short width.
        final into = t.difference(g.from).inSeconds / 60;
        return minutes - into + into / real * gapMinutes;
      }
      minutes -= real - gapMinutes;
    }
    return minutes;
  }

  /// Position of [t] between 0 (start) and 1 (end).
  double fraction(DateTime t) => (_scaleAt(t) / _scaleMinutes).clamp(0.0, 1.0);

  /// Whole hours (and half hours when the window is short) for gridlines,
  /// none inside a collapsed stretch. Assumes [start] is on a whole hour.
  List<DateTime> ticks() {
    final step = _scaleMinutes <= 180 ? 30 : 60;
    final out = <DateTime>[];
    var t = start;
    while (!t.isAfter(end)) {
      final hidden = gaps.any((g) => t.isAfter(g.from) && t.isBefore(g.to));
      if (!hidden) out.add(t);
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
        double xOf(DateTime t) => labelWidth + window.fraction(t) * trackWidth;
        // Hour labels, skipping one that would touch its neighbour (both
        // sides of a night break).
        final labelled = <DateTime>[];
        for (final t in ticks) {
          if (labelled.isEmpty || xOf(t) - xOf(labelled.last) >= 46) {
            labelled.add(t);
          }
        }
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
                  for (final t in labelled)
                    Positioned(
                      left: xOf(t) - 20,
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
                      xs: [for (final t in ticks) xOf(t)],
                      gaps: [
                        for (final g in window.gaps) (xOf(g.from), xOf(g.to)),
                      ],
                      nowX: nowFraction == null
                          ? null
                          : labelWidth + nowFraction * trackWidth,
                      line: c.rail,
                      hatch: c.rail.withValues(alpha: 0.55),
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
    required this.gaps,
    required this.nowX,
    required this.line,
    required this.hatch,
    required this.nowColor,
  });

  final List<double> xs;
  final List<(double, double)> gaps;
  final double? nowX;
  final Color line;
  final Color hatch;
  final Color nowColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Collapsed stretches (no train): a hatched break.
    final h = Paint()
      ..color = hatch
      ..strokeWidth = 1;
    for (final (x0, x1) in gaps) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(x0, 0, x1, size.height));
      for (var d = -size.height; d < x1 - x0; d += 8) {
        canvas.drawLine(
          Offset(x0 + d, size.height),
          Offset(x0 + d + size.height, 0),
          h,
        );
      }
      canvas.restore();
    }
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
      old.xs.toString() != xs.toString() ||
      old.gaps.toString() != gaps.toString() ||
      old.nowX != nowX ||
      old.line != line;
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

  static const _labelStyle = TextStyle(
    fontFamily: WebType.body,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );

  static double _textWidth(String text) => (TextPainter(
    text: TextSpan(text: text, style: _labelStyle),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout()).width;

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final legs = connection.legs;
    final canceled = connection.isCanceled;
    final children = <Widget>[];
    double startOf(int i) => window.fraction(legs[i].from.time) * width;
    for (var i = 0; i < legs.length; i++) {
      final leg = legs[i];
      final x0 = startOf(i);
      final x1 = window.fraction(leg.to.time) * width;
      final w = math.max(x1 - x0, 6.0);
      final xd = leg.to.delay > 0 && !canceled
          ? window.fraction(leg.to.realTime) * width
          : x1;
      final fill = canceled
          ? c.delay.withValues(alpha: 0.25)
          : leg.walking
          ? c.rail
          : (selected ? c.signal : c.ink);
      final full = leg.walking
          ? ''
          : (leg.vehicleInfo?.shortName ?? formatTrainName(leg.vehicle));
      // "IC 1534" → "1534" when space is short.
      final number = full.replaceFirst(RegExp(r'^[A-Za-z]+\s*'), '');
      final room =
          (i + 1 < legs.length ? startOf(i + 1) : width) - math.max(x1, xd);
      // Every train keeps a visible name: inside the bar, else just after
      // it, the full name first, then the number alone.
      String name = '';
      var inside = false;
      var outside = false;
      for (final candidate in {full, number}) {
        if (candidate.isEmpty) continue;
        final tw = _textWidth(candidate);
        if (w >= tw + 10) {
          name = candidate;
          inside = true;
          break;
        }
        if (room >= tw + 10) {
          name = candidate;
          outside = true;
          break;
        }
      }
      final insideColor = selected || canceled
          ? WebPalette.ink
          : (dark ? WebPalette.concourseDark : Colors.white);

      children.add(
        Positioned(
          left: x0,
          top: 22,
          width: w,
          height: 20,
          child: Tooltip(
            message: [
              if (full.isNotEmpty) full,
              '${formatClock(leg.from.time)} → ${formatClock(leg.to.time)}',
            ].join(' · '),
            child: Container(
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(3),
                border: selected && !canceled
                    ? Border.all(color: WebPalette.ink, width: 1.5)
                    : null,
              ),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: inside
                  ? Text(
                      name,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                      style: _labelStyle.copyWith(color: insideColor),
                    )
                  : null,
            ),
          ),
        ),
      );
      if (outside) {
        children.add(
          Positioned(
            left: math.max(x1, xd) + 6,
            top: 22,
            height: 20,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                name,
                maxLines: 1,
                softWrap: false,
                style: _labelStyle.copyWith(color: c.steel),
              ),
            ),
          ),
        );
      }
      // Arrival delay: a red extension after the scheduled end.
      if (xd > x1) {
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
