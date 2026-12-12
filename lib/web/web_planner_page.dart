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

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _c.dateTime,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_c.dateTime),
    );
    if (time == null) return;
    _c.setDateTime(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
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

  Widget _hero(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = WebColors.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final when = DateFormat('EEEE d MMMM, HH:mm', locale).format(_c.dateTime);
    final whenLabel = when[0].toUpperCase() + when.substring(1);

    Widget caption(String text) => Text(
      text,
      style: TextStyle(
        fontSize: 15,
        color: c.steel,
        fontWeight: FontWeight.w500,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The route: two big station names joined by the line.
        LayoutBuilder(
          builder: (context, constraints) {
            final maxField = (constraints.maxWidth - 140) / 2;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    caption(l10n.plannerFrom),
                    StationField(
                      key: const Key('webFrom'),
                      label: l10n.plannerFrom,
                      value: _c.from,
                      onSelected: _c.setFrom,
                      maxWidth: maxField,
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
                    child: Row(
                      children: [
                        Expanded(child: Container(height: 6, color: c.signal)),
                        IconButton.outlined(
                          key: const Key('webSwap'),
                          tooltip: l10n.plannerSwap,
                          onPressed: _c.swap,
                          style: IconButton.styleFrom(
                            backgroundColor: c.platform,
                            side: BorderSide(color: c.ink, width: 2),
                          ),
                          icon: const Icon(Icons.swap_horiz),
                        ),
                        Expanded(child: Container(height: 6, color: c.signal)),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 18,
                          color: c.signal,
                        ),
                      ],
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    caption(l10n.plannerTo),
                    StationField(
                      key: const Key('webTo'),
                      label: l10n.plannerTo,
                      value: _c.to,
                      onSelected: _c.setTo,
                      maxWidth: maxField,
                      alignEnd: true,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Divider(color: c.rail),
        const SizedBox(height: 16),
        // When, and go.
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<TimeSelection>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: TimeSelection.departure,
                  label: Text(l10n.plannerDeparture),
                ),
                ButtonSegment(
                  value: TimeSelection.arrival,
                  label: Text(l10n.plannerArrival),
                ),
              ],
              selected: {_c.timeSelection},
              onSelectionChanged: (s) => _c.setTimeSelection(s.first),
            ),
            OutlinedButton.icon(
              key: const Key('webDateTime'),
              onPressed: _pickDateTime,
              icon: const Icon(Icons.schedule, size: 20),
              label: Text(whenLabel),
            ),
            TextButton(onPressed: _c.resetToNow, child: Text(l10n.plannerNow)),
            FilledButton(
              key: const Key('webSearch'),
              onPressed: _c.isLoading ? null : _c.search,
              child: Text(l10n.search),
            ),
            FavoriteButton(item: FavoriteItem.route(_c.from, _c.to)),
          ],
        ),
      ],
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
