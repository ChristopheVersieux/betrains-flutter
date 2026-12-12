import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../../models/favorite_item.dart';
import '../../models/liveboard.dart';
import '../../models/station.dart';
import '../../services/app_services.dart';
import '../../utils/formatters.dart';
import '../../widgets/error_view.dart';
import '../../widgets/favorite_button.dart';
import '../../widgets/platform_chip.dart';
import '../../widgets/segmented_tile.dart';
import '../../widgets/staggered_entrance.dart';
import '../chat/chat_screen.dart';
import '../train_info/train_info_screen.dart';

/// Departures of a station (Android: `InfoStationActivity` /
/// `InfoStationFragment`; module `StationBoardScreen`).
class StationBoardScreen extends StatefulWidget {
  const StationBoardScreen({
    super.key,
    this.stationId,
    this.stationName,
    this.dateTime,
  }) : assert(stationId != null || stationName != null);

  final String? stationId;
  final String? stationName;

  /// Board at this time instead of now.
  final DateTime? dateTime;

  static Future<void> open(
    BuildContext context, {
    String? stationId,
    String? stationName,
    DateTime? dateTime,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => StationBoardScreen(
        stationId: stationId,
        stationName: stationName,
        dateTime: dateTime,
      ),
    ),
  );

  @override
  State<StationBoardScreen> createState() => _StationBoardScreenState();
}

class _StationBoardScreenState extends State<StationBoardScreen> {
  final _chatKey = GlobalKey<ChatScreenState>();
  Liveboard? _board;
  Object? _error;
  bool _loading = true;
  late DateTime? _dateTime = widget.dateTime;
  bool _started = false;
  int _tabIndex = 0;
  int _chatCount = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    final services = AppScope.of(context);
    final language = AppScope.languageOf(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final board = await services.api.getLiveboard(
        stationId: widget.stationId,
        stationName: widget.stationName,
        language: language,
        dateTime: _dateTime,
      );
      if (!mounted) return;
      setState(() => _board = board);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDateTime() async {
    final initial = _dateTime ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    _dateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    await _load();
  }

  Future<void> _shiftHours(int hours) async {
    final base = _dateTime ?? DateTime.now();
    _dateTime = base.add(Duration(hours: hours));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final board = _board;
    final name = (board?.station.isNotEmpty ?? false)
        ? board!.station
        : (widget.stationName ?? l10n.stationBoardFallbackTitle);
    final stationId = board?.stationInfo?.id ?? widget.stationId;
    final locale = Localizations.localeOf(context).toLanguageTag();

    final photoUrl = board?.stationInfo?.photoUrl;
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
    final appBarActions = [
      FavoriteButton(
        item: FavoriteItem.station(StationRef(name, id: stationId)),
      ),
      if (_tabIndex == 0)
        IconButton(
          tooltip: l10n.actionChangeDateTime,
          icon: const Icon(Icons.schedule),
          onPressed: _pickDateTime,
        ),
    ];

    final boardTab = RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: hasPhoto ? 240 : null,
            actions: appBarActions,
            foregroundColor: hasPhoto ? Colors.white : null,
            flexibleSpace: hasPhoto
                ? FlexibleSpaceBar(
                    title: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          photoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x99000000),
                                Color(0x22000000),
                                Color(0xCC000000),
                              ],
                              stops: [0.0, 0.45, 1.0],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : null,
            title: hasPhoto ? null : Text(name),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            sliver: SliverList.list(
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _StationTimeBar(
                    dateTime: _dateTime ?? DateTime.now(),
                    locale: locale,
                    loading: _loading,
                    onEarlier: _loading ? null : () => _shiftHours(-1),
                    onLater: _loading ? null : () => _shiftHours(1),
                    onPick: _loading ? null : _pickDateTime,
                  ),
                ),
                if (_error != null) ErrorCard(error: _error!, onRetry: _load),
                if (board != null && board.departures.isEmpty)
                  EmptyState(
                    icon: Icons.departure_board,
                    message: l10n.stationNoDepartures,
                  ),
                if (board != null)
                  for (var i = 0; i < board.departures.length; i++)
                    StaggeredEntrance(
                      index: i,
                      child: _DepartureTile(
                        departure: board.departures[i],
                        position: SegmentPosition.of(
                          i,
                          board.departures.length,
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );

    final chatTab = (stationId != null && stationId.isNotEmpty)
        ? ChatScreen(
            key: _chatKey,
            embedded: true,
            showEmbeddedHeader: false,
            roomId: 'station:${stationId.replaceFirst('BE.NMBS.', '')}',
            roomTitle: name,
            onMessageCountChanged: (count) {
              if (mounted && _chatCount != count) {
                setState(() => _chatCount = count);
              }
            },
            onProfileChanged: (_) {
              if (mounted) setState(() {});
            },
          )
        : _loading
        ? const Center(child: CircularProgressIndicator())
        : const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Identifiant de gare indisponible pour le chat.'),
            ),
          );

    return Scaffold(
      appBar: _tabIndex == 0
          ? null
          : AppBar(
              actions: [
                if (_chatKey.currentState != null)
                  _chatKey.currentState!.buildProfileButton(),
                ...appBarActions,
              ],
            ),
      body: IndexedStack(index: _tabIndex, children: [boardTab, chatTab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.departure_board_outlined),
            selectedIcon: const Icon(Icons.departure_board),
            label: l10n.stationDepartures,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _chatCount > 0,
              label: Text('$_chatCount'),
              child: const Icon(Icons.chat_bubble_outline),
            ),
            selectedIcon: Badge(
              isLabelVisible: _chatCount > 0,
              label: Text('$_chatCount'),
              child: const Icon(Icons.chat_bubble),
            ),
            label: 'Messages',
          ),
        ],
      ),
    );
  }
}

class _StationTimeBar extends StatelessWidget {
  const _StationTimeBar({
    required this.dateTime,
    required this.locale,
    required this.loading,
    required this.onEarlier,
    required this.onLater,
    required this.onPick,
  });

  final DateTime dateTime;
  final String locale;
  final bool loading;
  final VoidCallback? onEarlier;
  final VoidCallback? onLater;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final label = DateFormat('d MMM · HH:mm', locale).format(dateTime);

    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: scheme.surfaceContainerHigh,
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(24),
              right: Radius.circular(6),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onEarlier,
              child: Tooltip(
                message: l10n.plannerEarlier,
                child: SizedBox(
                  width: 52,
                  height: 44,
                  child: Icon(Icons.chevron_left, color: scheme.onSurface),
                ),
              ),
            ),
          ),
          const SizedBox(width: 3),
          Material(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(6),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPick,
              child: SizedBox(
                height: 44,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (loading)
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.onPrimaryContainer,
                          ),
                        )
                      else
                        Icon(
                          Icons.schedule,
                          size: 18,
                          color: scheme.onPrimaryContainer,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 3),
          Material(
            color: scheme.surfaceContainerHigh,
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(6),
              right: Radius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onLater,
              child: Tooltip(
                message: l10n.plannerLater,
                child: SizedBox(
                  width: 52,
                  height: 44,
                  child: Icon(Icons.chevron_right, color: scheme.onSurface),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DepartureTile extends StatelessWidget {
  const _DepartureTile({required this.departure, required this.position});

  final LiveboardDeparture departure;
  final SegmentPosition position;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final d = departure;
    final train = d.vehicleInfo?.shortName ?? formatTrainName(d.vehicle);
    return SegmentedTile(
      position: position,
      onTap: () =>
          TrainInfoScreen.open(context, vehicleId: d.vehicle, dateTime: d.time),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 60,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatClock(d.time),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      decoration: d.canceled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (d.canceled)
                    Container(
                      margin: const EdgeInsets.only(top: 3),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        l10n.plannerCancelled,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  else if (d.delay > 0)
                    Container(
                      margin: const EdgeInsets.only(top: 3),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        formatDelay(d.delay),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.station,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    train,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            PlatformChip(
              platform: d.platform,
              changed: d.platformInfo != null && !d.platformInfo!.normal,
            ),
          ],
        ),
      ),
    );
  }
}
