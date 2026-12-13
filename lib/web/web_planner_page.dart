import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../models/connection.dart';
import '../models/favorite_item.dart';
import '../screens/planner/planner_controller.dart';
import '../screens/station_board/station_board_screen.dart';
import '../screens/train_info/train_info_screen.dart';
import '../services/connection_query.dart';
import '../services/irail_language.dart';
import '../widgets/alerts_dialog.dart';
import '../widgets/error_view.dart';
import '../widgets/favorite_button.dart';
import 'journey_detail.dart';
import 'journey_timeline.dart';
import 'nested_frame.dart';
import 'station_field.dart';
import 'web_theme.dart';

/// Route planner for wide browser windows: the route itself is the header,
/// journeys are compared on one time axis, the chosen one is detailed on the
/// right. Same [PlannerController] as the mobile planner.
class WebPlannerPage extends StatefulWidget {
  const WebPlannerPage({super.key, required this.controller, this.clock});

  final PlannerController controller;
  final DateTime Function()? clock;

  @override
  State<WebPlannerPage> createState() => _WebPlannerPageState();
}

class _WebPlannerPageState extends State<WebPlannerPage> {
  PlannerController get _c => widget.controller;
  ConnectionsResponse? _shown;
  int? _selected;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c.language = IrailLanguage.fromLanguageCode(
      Localizations.localeOf(context).languageCode,
    );
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  /// First journey that has not left yet, else the first one.
  int _defaultSelection(List<Connection> list) {
    final now = _now().toUtc();
    final i = list.indexWhere((c) => c.departure.realTime.isAfter(now));
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final result = _c.result;
        if (!identical(result, _shown)) {
          _shown = result;
          _selected = (result == null || result.connections.isEmpty)
              ? null
              : _defaultSelection(result.connections);
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final gutter = constraints.maxWidth >= 1400 ? 56.0 : 32.0;
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 28, gutter, 0),
                  sliver: SliverToBoxAdapter(child: _hero(context)),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(gutter, 28, gutter, 48),
                  sliver: SliverToBoxAdapter(child: _results(context)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  static const _timeStepMinutes = 15;

  /// Applies a change of the search and, on the web, searches right away.
  void _apply(VoidCallback change) {
    change();
    _c.search();
  }

  void _shiftDays(int delta) {
    final now = _now();
    final minDate = DateTime(now.year, now.month, now.day - 30);
    final maxDate = DateTime(now.year, now.month, now.day + 365, 23, 59);
    final current = _c.dateTime;
    final next = DateTime(
      current.year,
      current.month,
      current.day + delta,
      current.hour,
      current.minute,
    );
    if (next.isBefore(minDate) || next.isAfter(maxDate)) return;
    _apply(() => _c.setDateTime(next));
  }

  void _shiftMinutes(int delta) {
    final now = _now();
    final minDate = DateTime(now.year, now.month, now.day - 30);
    final maxDate = DateTime(now.year, now.month, now.day + 365, 23, 59);
    final next = _c.dateTime.add(Duration(minutes: delta));
    if (next.isBefore(minDate) || next.isAfter(maxDate)) return;
    _apply(() => _c.setDateTime(next));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final current = _c.dateTime;
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    _apply(
      () => _c.setDateTime(
        DateTime(date.year, date.month, date.day, current.hour, current.minute),
      ),
    );
  }

  Future<void> _pickTime() async {
    final current = _c.dateTime;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;
    _apply(
      () => _c.setDateTime(
        DateTime(
          current.year,
          current.month,
          current.day,
          time.hour,
          time.minute,
        ),
      ),
    );
  }

  /// One search line: from ⇄ to, departure/arrival, date, time, now,
  /// search. Narrower windows put the stations on their own line.
  Widget _hero(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final day = DateFormat('EEE d MMM', locale).format(_c.dateTime);
    final dayLabel = day[0].toUpperCase() + day.substring(1);
    final timeLabel = DateFormat('HH:mm').format(_c.dateTime);

    final route = Row(
      children: [
        Expanded(
          child: StationField(
            key: const Key('webFrom'),
            label: l10n.plannerFrom,
            value: _c.from,
            onSelected: (s) => _apply(() => _c.setFrom(s)),
          ),
        ),
        SizedBox(
          width: 60,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(height: 4, color: c.signal),
              IconButton.outlined(
                key: const Key('webSwap'),
                tooltip: l10n.plannerSwap,
                onPressed: () => _apply(_c.swap),
                style: IconButton.styleFrom(
                  backgroundColor: c.platform,
                  side: BorderSide(color: c.ink, width: 2),
                ),
                icon: const Icon(Icons.swap_horiz),
              ),
            ],
          ),
        ),
        Expanded(
          child: StationField(
            key: const Key('webTo'),
            label: l10n.plannerTo,
            value: _c.to,
            onSelected: (s) => _apply(() => _c.setTo(s)),
          ),
        ),
      ],
    );

    final when = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ModeToggle(
          value: _c.timeSelection,
          onChanged: (v) => _apply(() => _c.setTimeSelection(v)),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 214,
          child: _StepField(
            fieldKey: const Key('webDate'),
            prevKey: const Key('webDatePrev'),
            nextKey: const Key('webDateNext'),
            caption: l10n.webDate,
            value: dayLabel,
            prevTooltip: l10n.webDatePrev,
            nextTooltip: l10n.webDateNext,
            onTap: _pickDate,
            onPrev: () => _shiftDays(-1),
            onNext: () => _shiftDays(1),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 150,
          child: _StepField(
            fieldKey: const Key('webTime'),
            prevKey: const Key('webTimePrev'),
            nextKey: const Key('webTimeNext'),
            caption: l10n.webTime,
            value: timeLabel,
            prevTooltip: l10n.webTimePrev,
            nextTooltip: l10n.webTimeNext,
            onTap: _pickTime,
            onPrev: () => _shiftMinutes(-_timeStepMinutes),
            onNext: () => _shiftMinutes(_timeStepMinutes),
          ),
        ),
        const SizedBox(width: 4),
        TextButton(
          key: const Key('webNow'),
          onPressed: () => _apply(_c.resetToNow),
          child: Text(l10n.plannerNow),
        ),
        const SizedBox(width: 4),
        SizedBox(
          height: webFieldHeight,
          child: FilledButton.icon(
            key: const Key('webSearch'),
            onPressed: _c.isLoading ? null : _c.search,
            icon: const Icon(Icons.search),
            label: Text(l10n.search),
          ),
        ),
        const SizedBox(width: 4),
        FavoriteButton(item: FavoriteItem.route(_c.from, _c.to)),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1240) {
          return Row(
            children: [
              Expanded(child: route),
              const SizedBox(width: 16),
              when,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            route,
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerLeft, child: when),
          ],
        );
      },
    );
  }

  Widget _results(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    final result = _c.result;
    final notices = <Widget>[
      if (_c.isLoading)
        const Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: LinearProgressIndicator(minHeight: 3),
        ),
      if (_c.sameStationError) _Notice(text: l10n.plannerSameStation),
      if (_c.error != null) ErrorCard(error: _c.error!, onRetry: _c.search),
    ];

    if (result == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...notices,
          Text(l10n.introTipA, style: TextStyle(fontSize: 18, color: c.steel)),
        ],
      );
    }
    if (result.connections.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...notices,
          _Notice(text: l10n.plannerNoConnection),
        ],
      );
    }

    final list = result.connections;
    final selected = _selected ?? 0;
    final common = result.commonAlerts;

    final timeline = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...notices,
        if (common.isNotEmpty)
          _Notice(
            text: common.map((a) => a.header).join('\n'),
            warning: true,
            onTap: () => showAlertsDialog(context, common),
          ),
        Row(
          children: [
            TextButton.icon(
              key: const Key('webEarlier'),
              onPressed: _c.isLoading ? null : _c.earlier,
              icon: const Icon(Icons.chevron_left),
              label: Text(l10n.plannerEarlier),
            ),
            const Spacer(),
            TextButton.icon(
              key: const Key('webLater'),
              onPressed: _c.isLoading ? null : _c.later,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.chevron_right),
              label: Text(l10n.plannerLater),
            ),
          ],
        ),
        JourneyTimeline(
          connections: list,
          selected: selected,
          now: _now().toUtc(),
          onSelect: (i) => setState(() => _selected = i),
        ),
      ],
    );

    final detail = Container(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
      decoration: BoxDecoration(
        color: c.platform,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.rail),
      ),
      child: JourneyDetail(
        key: ValueKey('detail_$selected'),
        connection: list[selected],
        alerts: result.ownAlerts(list[selected]),
        onShowAlerts: () =>
            showAlertsDialog(context, result.ownAlerts(list[selected])),
        onOpenStation: (stop) => showSidePanel(
          context,
          StationBoardScreen(
            stationId: stop.stationInfo?.id,
            stationName: stop.station,
            dateTime: stop.time,
          ),
        ),
        onOpenTrain: (leg) => showSidePanel(
          context,
          TrainInfoScreen(vehicleId: leg.vehicle!, dateTime: leg.from.time),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 1100) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [timeline, const SizedBox(height: 24), detail],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: timeline),
            const SizedBox(width: 32),
            SizedBox(width: 440, child: detail),
          ],
        );
      },
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.warning = false, this.onTap});

  final String text;
  final bool warning;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: warning ? c.signalSoft : c.platform,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  warning ? Icons.warning_amber_rounded : Icons.info_outline,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                if (onTap != null) const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Departure / arrival, stacked in a box as tall as the search line.
class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.value, required this.onChanged});

  final TimeSelection value;
  final ValueChanged<TimeSelection> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget option(TimeSelection v, String text) {
      final on = v == value;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: InkWell(
            key: Key('webMode_${v.name}'),
            onTap: on ? null : () => onChanged(v),
            child: Container(
              color: on ? c.ink : null,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  color: on
                      ? (dark ? WebPalette.concourseDark : Colors.white)
                      : c.steel,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: c.platform,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: c.rail),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 112,
        height: webFieldHeight,
        child: Column(
          children: [
            option(TimeSelection.departure, l10n.plannerDeparture),
            Divider(height: 1, color: c.rail),
            option(TimeSelection.arrival, l10n.plannerArrival),
          ],
        ),
      ),
    );
  }
}

/// Date or time box with left/right stepper buttons for quick increments.
class _StepField extends StatefulWidget {
  const _StepField({
    required this.fieldKey,
    required this.prevKey,
    required this.nextKey,
    required this.caption,
    required this.value,
    required this.prevTooltip,
    required this.nextTooltip,
    required this.onTap,
    required this.onPrev,
    required this.onNext,
  });

  final Key fieldKey;
  final Key prevKey;
  final Key nextKey;
  final String caption;
  final String value;
  final String prevTooltip;
  final String nextTooltip;
  final VoidCallback onTap;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  State<_StepField> createState() => _StepFieldState();
}

class _StepFieldState extends State<_StepField> {
  bool _hover = false;

  Widget _stepButton({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required WebColors colors,
  }) {
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          key: key,
          onTap: onTap,
          child: SizedBox(
            width: 28,
            height: webFieldHeight,
            child: Icon(icon, size: 18, color: colors.steel),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: c.platform,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(
            color: _hover ? c.ink : c.rail,
            width: _hover ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: webFieldHeight,
          child: Row(
            children: [
              _stepButton(
                key: widget.prevKey,
                icon: Icons.chevron_left,
                tooltip: widget.prevTooltip,
                onTap: widget.onPrev,
                colors: c,
              ),
              VerticalDivider(width: 1, thickness: 1, color: c.rail),
              Expanded(
                child: Semantics(
                  button: true,
                  label: '${widget.caption}: ${widget.value}',
                  excludeSemantics: true,
                  child: InkWell(
                    key: widget.fieldKey,
                    onTap: widget.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.caption,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: c.steel,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              widget.value,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: WebType.condensed,
                                fontSize: 30,
                                fontWeight: FontWeight.w600,
                                height: 1.05,
                                color: c.ink,
                                fontFeatures: WebType.tabular,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              VerticalDivider(width: 1, thickness: 1, color: c.rail),
              _stepButton(
                key: widget.nextKey,
                icon: Icons.chevron_right,
                tooltip: widget.nextTooltip,
                onTap: widget.onNext,
                colors: c,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
