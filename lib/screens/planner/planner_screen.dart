import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../../models/connection.dart';
import '../../models/station.dart';
import '../../services/irail_language.dart';
import '../../models/favorite_item.dart';
import '../../services/app_services.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/alerts_dialog.dart';
import '../../widgets/connection_card.dart';
import '../../widgets/error_view.dart';
import '../../widgets/favorite_button.dart';
import '../../widgets/segmented_tile.dart';
import '../app_shell.dart';
import '../station_board/station_board_screen.dart';
import '../station_picker/station_picker_screen.dart';
import '../train_info/train_info_screen.dart';
import 'planner_controller.dart';

/// Route planner (Android: `PlannerFragment`).
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, required this.controller});

  final PlannerController controller;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  PlannerController get _c => widget.controller;
  int? _expanded;
  ConnectionsResponse? _shownResult;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c.language = IrailLanguage.fromLanguageCode(
      Localizations.localeOf(context).languageCode,
    );
  }

  Future<void> _pickStation({required bool departure}) async {
    final l10n = AppLocalizations.of(context);
    final station = await StationPickerScreen.open(
      context,
      repository: AppScope.of(context).stations,
      language: _c.language,
      title: departure ? l10n.plannerFrom : l10n.plannerTo,
    );
    if (station == null) return;
    departure ? _c.setFrom(station) : _c.setTo(station);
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
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        if (!identical(_shownResult, _c.result)) {
          _shownResult = _c.result;
          _expanded = null;
        }
        final scheme = Theme.of(context).colorScheme;
        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 840;
            final plannerBar = _FloatingPlannerBar(
              dateTime: _c.dateTime,
              isLoading: _c.isLoading,
              onEarlier: _c.isLoading ? null : _c.earlier,
              onLater: _c.isLoading ? null : _c.later,
              onPickDateTime: _pickDateTime,
              onSearch: _c.isLoading ? null : _c.search,
              inline: isWide,
            );
            return Scaffold(
              appBar: AppBar(
                leading: AppDrawerButton.maybeOf(context),
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                title: Text(l10n.navPlanner),
                actions: [
                  FavoriteButton(item: FavoriteItem.route(_c.from, _c.to)),
                ],
              ),
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.centerFloat,
              floatingActionButton: isWide ? null : plannerBar,
              body: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 400,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 0, 8, 24),
                            children: _buildForm(
                              context,
                              controls: plannerBar,
                            ),
                          ),
                        ),
                        Expanded(
                          child: CustomScrollView(
                            slivers: [
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(8, 0, 16, 24),
                                sliver: _buildResults(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : RefreshIndicator(
                      onRefresh: _c.search,
                      child: CustomScrollView(
                        slivers: [
                          SliverToBoxAdapter(
                            child: Container(
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(28),
                                ),
                              ),
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: _RouteCard(
                                from: _c.from,
                                to: _c.to,
                                onFrom: () => _pickStation(departure: true),
                                onTo: () => _pickStation(departure: false),
                                onSwap: _c.swap,
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                            sliver: SliverList.list(
                              children: _buildStatusItems(context),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                            sliver: _buildResults(context),
                          ),
                        ],
                      ),
                    ),
            );
          },
        );
      },
    );
  }

  List<Widget> _buildForm(BuildContext context, {Widget? controls}) {
    return [
      _RouteCard(
        from: _c.from,
        to: _c.to,
        onFrom: () => _pickStation(departure: true),
        onTo: () => _pickStation(departure: false),
        onSwap: _c.swap,
      ),
      if (controls != null) ...[
        const SizedBox(height: 12),
        controls,
      ],
      ..._buildStatusItems(context),
    ];
  }

  List<Widget> _buildStatusItems(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = _c.result;
    final commonAlerts = result?.commonAlerts ?? const [];
    return [
      const SizedBox(height: 4),
      SizedBox(
        height: 4,
        child: _c.isLoading ? const LinearProgressIndicator() : null,
      ),
      const SizedBox(height: 8),
      if (_c.sameStationError)
        _MessageCard(icon: Icons.info_outline, text: l10n.plannerSameStation),
      if (_c.error != null) ErrorCard(error: _c.error!, onRetry: _c.search),
      if (commonAlerts.isNotEmpty)
        _MessageCard(
          icon: Icons.warning_amber_rounded,
          text: commonAlerts.map((a) => stripHtml(a.header)).join('\n'),
          tertiary: true,
          onTap: () => showAlertsDialog(context, commonAlerts),
        ),
    ];
  }

  Widget _buildResults(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = _c.result;
    if (result == null) {
      final tips = [
        (l10n.introTipATitle, l10n.introTipA, Icons.search),
        (l10n.introTipBTitle, l10n.introTipB, Icons.swap_vert),
        (l10n.introTipCTitle, l10n.introTipC, Icons.schedule),
      ];
      return SliverList.builder(
        itemCount: tips.length,
        itemBuilder: (context, i) => SegmentedTile(
          position: SegmentPosition.of(i, tips.length),
          child: ListTile(
            leading: Icon(tips[i].$3),
            title: Text(tips[i].$1),
            subtitle: Text(tips[i].$2),
          ),
        ),
      );
    }
    if (result.connections.isEmpty) {
      return SliverToBoxAdapter(
        child: _MessageCard(
          icon: Icons.search_off,
          text: l10n.plannerNoConnection,
        ),
      );
    }
    final connections = result.connections;
    return SliverList.builder(
      itemCount: connections.length,
      itemBuilder: (context, i) => ConnectionCard(
        key: ValueKey('connection_$i'),
        connection: connections[i],
        position: SegmentPosition.of(i, connections.length),
        expanded: _expanded == i,
        ownAlerts: result.ownAlerts(connections[i]),
        onTap: () => setState(() => _expanded = _expanded == i ? null : i),
        onOpenStation: (stop) => StationBoardScreen.open(
          context,
          stationId: stop.stationInfo?.id,
          stationName: stop.station,
          dateTime: stop.time,
        ),
        onOpenTrain: (leg) => TrainInfoScreen.open(
          context,
          vehicleId: leg.vehicle!,
          dateTime: leg.from.time,
        ),
      ),
    );
  }
}

/// From / To card with the swap button (Android: `appbar_ext` route card).
class _RouteCard extends StatefulWidget {
  const _RouteCard({
    required this.from,
    required this.to,
    required this.onFrom,
    required this.onTo,
    required this.onSwap,
  });

  final StationRef from;
  final StationRef to;
  final VoidCallback onFrom;
  final VoidCallback onTo;
  final VoidCallback onSwap;

  @override
  State<_RouteCard> createState() => _RouteCardState();
}

class _RouteCardState extends State<_RouteCard> {
  double _turns = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.surfaceContainerLowest,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _StationRow(
                    key: const Key('fromRow'),
                    label: l10n.plannerFrom,
                    station: widget.from,
                    icon: Icons.trip_origin,
                    onTap: widget.onFrom,
                  ),
                  Divider(height: 1, indent: 56, color: scheme.outlineVariant),
                  _StationRow(
                    key: const Key('toRow'),
                    label: l10n.plannerTo,
                    station: widget.to,
                    icon: Icons.place,
                    onTap: widget.onTo,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: AnimatedRotation(
                turns: _turns,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                child: IconButton.filledTonal(
                  key: const Key('swapButton'),
                  tooltip: l10n.plannerSwap,
                  icon: const Icon(Icons.swap_vert),
                  onPressed: () {
                    setState(() => _turns += 0.5);
                    widget.onSwap();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StationRow extends StatelessWidget {
  const _StationRow({
    super.key,
    required this.label,
    required this.station,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final StationRef station;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.groupRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      station.name,
                      key: ValueKey(station.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Android M3 Expressive floating pill bar (earlier / date-time / later) + Search FAB.
class _FloatingPlannerBar extends StatelessWidget {
  const _FloatingPlannerBar({
    required this.dateTime,
    required this.isLoading,
    required this.onEarlier,
    required this.onLater,
    required this.onPickDateTime,
    required this.onSearch,
    this.inline = false,
  });

  final DateTime dateTime;
  final bool isLoading;
  final VoidCallback? onEarlier;
  final VoidCallback? onLater;
  final VoidCallback onPickDateTime;
  final VoidCallback? onSearch;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final label = DateFormat('EEE d · HH:mm', locale).format(dateTime);
    final capitalised = label.isEmpty
        ? label
        : label[0].toUpperCase() + label.substring(1);

    final pill = Material(
      color: scheme.primaryContainer,
      elevation: inline ? 0 : 3,
      shadowColor: scheme.shadow.withValues(alpha: 0.25),
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: inline ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment:
              inline ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
          children: [
                    IconButton(
                      key: const Key('earlierButton'),
                      tooltip: l10n.plannerEarlier,
                      color: scheme.onPrimaryContainer,
                      constraints: const BoxConstraints.tightFor(
                        width: 44,
                        height: 48,
                      ),
                      padding: EdgeInsets.zero,
                      iconSize: 24,
                      icon: const Icon(Icons.chevron_left),
                      onPressed: onEarlier,
                    ),
                    Flexible(
                      child: InkWell(
                        key: const Key('dateTimeButton'),
                        onTap: onPickDateTime,
                        borderRadius: BorderRadius.circular(24),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule,
                                size: 20,
                                color: scheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  capitalised,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: scheme.onPrimaryContainer,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('laterButton'),
                      tooltip: l10n.plannerLater,
                      color: scheme.onPrimaryContainer,
                      constraints: const BoxConstraints.tightFor(
                        width: 44,
                        height: 48,
                      ),
                      padding: EdgeInsets.zero,
                      iconSize: 24,
                      icon: const Icon(Icons.chevron_right),
                      onPressed: onLater,
                    ),
                  ],
                ),
              ),
            );

    return Padding(
      padding: inline
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisSize: inline ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (inline) Expanded(child: pill) else Flexible(child: pill),
          const SizedBox(width: 8),
          FloatingActionButton(
            key: const Key('searchFab'),
            elevation: inline ? 0 : null,
            tooltip: l10n.search,
            onPressed: onSearch,
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            child: const Icon(Icons.search),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.text,
    this.tertiary = false,
    this.onTap,
  });

  final IconData icon;
  final String text;
  final bool tertiary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = tertiary
        ? scheme.tertiaryContainer
        : scheme.surfaceContainerHigh;
    final fg = tertiary ? scheme.onTertiaryContainer : scheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.groupRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icon, color: fg),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(text, style: TextStyle(color: fg)),
                ),
                if (onTap != null) Icon(Icons.chevron_right, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
