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
import '../../widgets/glass_surface.dart';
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final board = _board;
    final name = (board?.station.isNotEmpty ?? false)
        ? board!.station
        : (widget.stationName ?? l10n.stationBoardFallbackTitle);
    final stationId = board?.stationInfo?.id ?? widget.stationId;
    final locale = Localizations.localeOf(context).toLanguageTag();

    final boardTab = RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (board?.stationInfo?.photoUrl != null)
            _StationPhoto(
              url: board!.stationInfo!.photoUrl!,
              stationName: name,
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _dateTime == null
                        ? l10n.stationDepartures
                        : '${l10n.stationDepartures} · ${DateFormat('EEE d MMM HH:mm', locale).format(_dateTime!)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (_loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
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
                  position: SegmentPosition.of(i, board.departures.length),
                ),
              ),
        ],
      ),
    );

    final chatTab = (stationId != null && stationId.isNotEmpty)
        ? ChatScreen(
            embedded: true,
            roomId: 'station:${stationId.replaceFirst('BE.NMBS.', '')}',
            roomTitle: name,
            onMessageCountChanged: (count) {
              if (mounted && _chatCount != count) {
                setState(() => _chatCount = count);
              }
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
      appBar: AppBar(
        title: Text(name),
        actions: [
          FavoriteButton(
            item: FavoriteItem.station(StationRef(name, id: stationId)),
          ),
          if (_tabIndex == 0)
            IconButton(
              tooltip: l10n.actionChangeDateTime,
              icon: const Icon(Icons.schedule),
              onPressed: _pickDateTime,
            ),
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

class _StationPhoto extends StatelessWidget {
  const _StationPhoto({required this.url, required this.stationName});

  final String url;
  final String stationName;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Image.network(
            url,
            height: 168,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          Positioned(
            left: 12,
            bottom: 12,
            child: GlassSurface(
              borderRadius: BorderRadius.circular(14),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_city, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    stationName,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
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
