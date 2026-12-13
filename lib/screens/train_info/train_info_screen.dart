import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../l10n/app_localizations.dart';
import '../../models/common.dart';
import '../../models/composition.dart';
import '../../models/favorite_item.dart';
import '../../models/vehicle.dart';
import '../../services/app_services.dart';
import '../../services/train_watch_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/alerts_dialog.dart';
import '../../widgets/error_view.dart';
import '../../widgets/favorite_button.dart';
import '../../widgets/platform_chip.dart';
import '../../widgets/segmented_tile.dart';
import '../../widgets/train_unit_image.dart';
import '../chat/chat_screen.dart';
import '../station_board/station_board_screen.dart';

/// Stops, delays, alerts and composition of a train (Android:
/// `InfoTrainActivity` / `InfoTrainFragment`; module `TrainInfoScreen`).
class TrainInfoScreen extends StatefulWidget {
  const TrainInfoScreen({super.key, required this.vehicleId, this.dateTime});

  /// e.g. `BE.NMBS.IC532` or `IC532`.
  final String vehicleId;

  /// Day of the run (needed for trains that do not run today).
  final DateTime? dateTime;

  static Future<void> open(
    BuildContext context, {
    required String vehicleId,
    DateTime? dateTime,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TrainInfoScreen(vehicleId: vehicleId, dateTime: dateTime),
    ),
  );

  @override
  State<TrainInfoScreen> createState() => _TrainInfoScreenState();
}

class _TrainInfoScreenState extends State<TrainInfoScreen> {
  final _chatKey = GlobalKey<ChatScreenState>();
  VehicleResponse? _vehicle;
  TrainComposition? _composition;
  Object? _error;
  bool _loading = true;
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
    final api = AppScope.of(context).api;
    final language = AppScope.languageOf(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    // The composition is optional: its failure must not hide the stops.
    final composition = api
        .getComposition(widget.vehicleId)
        .then<TrainComposition?>((c) => c, onError: (_) => null);
    try {
      final vehicle = await api.getVehicle(
        widget.vehicleId,
        language: language,
        dateTime: widget.dateTime,
      );
      final comp = await composition;
      if (!mounted) return;
      setState(() {
        _vehicle = vehicle;
        _composition = comp;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final vehicle = _vehicle;
    final title =
        vehicle?.vehicleInfo?.shortName ?? formatTrainName(widget.vehicleId);
    final favoriteId = vehicle?.id.isNotEmpty == true
        ? vehicle!.id
        : widget.vehicleId;

    final hasMap = vehicle != null && _hasMapPoints(vehicle.stops);
    final canPop = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    final trainTab = RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (_loading && vehicle == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error != null) ErrorCard(error: _error!, onRetry: _load),
          if (vehicle != null) ...[
            if (vehicle.alerts.isNotEmpty) ...[
              _AlertsCard(alerts: vehicle.alerts),
              const SizedBox(height: 12),
            ],
            if (_composition != null) ...[
              _CompositionStrip(composition: _composition!),
              const SizedBox(height: 12),
            ],
            for (var i = 0; i < vehicle.stops.length; i++)
              _StopTimelineTile(
                stop: vehicle.stops[i],
                position: SegmentPosition.of(i, vehicle.stops.length),
                isFirst: i == 0,
                isLast: i == vehicle.stops.length - 1,
                onTap: () => StationBoardScreen.open(
                  context,
                  stationId: vehicle.stops[i].stationInfo?.id,
                  stationName: vehicle.stops[i].station,
                  dateTime: vehicle.stops[i].time,
                ),
              ),
          ],
        ],
      ),
    );

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final Widget header = hasMap
        ? SizedBox(
            height: 200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _RouteMapCard(stops: vehicle.stops, hero: true),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x99000000),
                          Color(0x11000000),
                          Color(0xCC000000),
                        ],
                        stops: [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            if (canPop)
                              const BackButton(color: Colors.white),
                            const Spacer(),
                            if (_tabIndex == 1 && _chatKey.currentState != null)
                              Theme(
                                data: theme.copyWith(
                                  iconTheme: const IconThemeData(
                                    color: Colors.white,
                                  ),
                                ),
                                child: _chatKey.currentState!
                                    .buildProfileButton(),
                              ),
                            IconTheme(
                              data: const IconThemeData(color: Colors.white),
                              child: FavoriteButton(
                                item: FavoriteItem.train(favoriteId),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          )
        : AppBar(
            title: Text(title),
            actions: [
              if (_tabIndex == 1 && _chatKey.currentState != null)
                _chatKey.currentState!.buildProfileButton(),
              FavoriteButton(item: FavoriteItem.train(favoriteId)),
            ],
          );

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: ListenableBuilder(
              listenable: TrainWatchService.instance,
              builder: (context, _) {
                final watching = TrainWatchService.instance.isWatching(
                  favoriteId,
                );
                return SegmentedButton<int>(
                  showSelectedIcon: false,
                  selected: {_tabIndex},
                  onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.comfortable,
                    selectedBackgroundColor: scheme.primaryContainer,
                    selectedForegroundColor: scheme.onPrimaryContainer,
                  ),
                  segments: [
                    ButtonSegment<int>(
                      value: 0,
                      icon: const Icon(Icons.train_outlined, size: 18),
                      label: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      icon: Badge(
                        isLabelVisible: _chatCount > 0,
                        label: Text('$_chatCount'),
                        child: const Icon(Icons.chat_bubble_outline, size: 18),
                      ),
                      label: Text(
                        l10n.navMessages,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<int>(
                      value: 2,
                      icon: Badge(
                        isLabelVisible: watching,
                        child: Icon(
                          watching
                              ? Icons.notifications_active
                              : Icons.notifications_none,
                          size: 18,
                        ),
                      ),
                      label: Text(
                        l10n.navNotifications,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tabIndex,
              children: [
                trainTab,
                ChatScreen(
                  key: _chatKey,
                  embedded: true,
                  showEmbeddedHeader: false,
                  roomId: favoriteId.replaceFirst('BE.NMBS.', ''),
                  roomTitle: title,
                  onMessageCountChanged: (count) {
                    if (mounted && _chatCount != count) {
                      setState(() => _chatCount = count);
                    }
                  },
                  onProfileChanged: (_) {
                    if (mounted) setState(() {});
                  },
                ),
                _TrainNotifTab(
                  vehicleId: favoriteId,
                  title: title,
                  vehicle: vehicle,
                  loading: _loading,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainNotifTab extends StatelessWidget {
  const _TrainNotifTab({
    required this.vehicleId,
    required this.title,
    required this.vehicle,
    required this.loading,
  });

  final String vehicleId;
  final String title;
  final VehicleResponse? vehicle;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final v = vehicle;

    return ListenableBuilder(
      listenable: TrainWatchService.instance,
      builder: (context, _) {
        final watching = TrainWatchService.instance.isWatching(vehicleId);
        final upcoming = v == null
            ? const <VehicleStop>[]
            : v.stops.where((s) => !s.left).take(5).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              elevation: 0,
              color: watching
                  ? scheme.primaryContainer
                  : scheme.surfaceContainerHigh,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          watching
                              ? Icons.notifications_active
                              : Icons.notifications_none,
                          size: 28,
                          color: watching
                              ? scheme.onPrimaryContainer
                              : scheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            watching
                                ? l10n.trainNotifActiveTitle(title)
                                : l10n.trainNotifTitle(title),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: watching
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      watching
                          ? l10n.trainNotifActiveDesc
                          : l10n.trainNotifInactiveDesc,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: watching
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: v == null
                            ? null
                            : () async {
                                final active = await TrainWatchService.instance
                                    .toggleWatch(
                                      vehicle: v,
                                      api: AppScope.of(context).api,
                                      language: AppScope.languageOf(context),
                                    );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      active
                                          ? l10n.trainNotifStarted(title)
                                          : l10n.trainNotifStopped,
                                    ),
                                  ),
                                );
                              },
                        icon: Icon(
                          watching
                              ? Icons.notifications_off_outlined
                              : Icons.notifications_active_outlined,
                        ),
                        label: Text(
                          v == null && loading
                              ? l10n.trainLoading
                              : watching
                              ? l10n.trainNotifStop
                              : l10n.trainNotifStart,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (v != null) ...[
              const SizedBox(height: 16),
              Text(
                v.hasArrived
                    ? l10n.trainArrived
                    : l10n.trainUpcomingStops,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              for (final s in upcoming)
                Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  color: scheme.surfaceContainerLow,
                  child: ListTile(
                    leading: Text(
                      formatClock(s.time),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    title: Text(s.station),
                    subtitle: s.delayMinutes > 0
                        ? Text(
                            "+${s.delayMinutes}'",
                            style: TextStyle(color: scheme.error),
                          )
                        : null,
                    trailing: s.platform.isNotEmpty
                        ? PlatformChip(platform: s.platform)
                        : null,
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _AlertsCard extends StatelessWidget {
  const _AlertsCard({required this.alerts});

  final List<Alert> alerts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.errorContainer,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showAlertsDialog(context, alerts),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: scheme.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.trainAlerts,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final a in alerts)
                Text(
                  stripHtml(a.header.isNotEmpty ? a.header : a.description),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onErrorContainer,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompositionStrip extends StatelessWidget {
  const _CompositionStrip({required this.composition});

  final TrainComposition composition;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final units = composition.units;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.trainComposition(units.length),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: units.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final u = units[i];
                  final label = [
                    u.materialType.parentType,
                    u.materialType.subType,
                  ].where((s) => s.isNotEmpty).join(' ');
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _showUnitDialog(context, units, i),
                    child: Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: u.hasFirstClass
                                ? scheme.primaryContainer
                                : scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 44,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: TrainUnitImage(
                                    unit: u,
                                    scale: 1.8,
                                    errorWidget: const Icon(
                                      Icons.train,
                                      size: 24,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                label,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SizedBox(
                                height: 16,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (u.hasBikeSection)
                                      const Icon(Icons.pedal_bike, size: 14),
                                    if (u.hasPrmSection)
                                      const Icon(Icons.accessible, size: 14),
                                    if (u.hasToilets)
                                      const Icon(Icons.wc, size: 14),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (u.hasFirstClass)
                          Positioned(
                            top: 5,
                            right: 6,
                            child: Container(
                              width: 18,
                              height: 18,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '1',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StopTimelineTile extends StatelessWidget {
  const _StopTimelineTile({
    required this.stop,
    required this.position,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final VehicleStop stop;
  final SegmentPosition position;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final passed = stop.left;
    return SegmentedTile(
      position: position,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatClock(stop.time),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      decoration: stop.canceled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (stop.canceled)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        AppLocalizations.of(context).plannerCancelled,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  else if (stop.delay > 0)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        formatDelay(stop.delay),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              children: [
                Container(
                  width: 2,
                  height: 16,
                  color: isFirst ? Colors.transparent : scheme.outlineVariant,
                ),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: passed ? scheme.outline : scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 2,
                  height: 16,
                  color: isLast ? Colors.transparent : scheme.outlineVariant,
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                stop.station,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: passed ? FontWeight.w400 : FontWeight.w600,
                  color: passed ? scheme.onSurfaceVariant : scheme.onSurface,
                ),
              ),
            ),
            PlatformChip(
              platform: stop.platform,
              changed: stop.platformInfo != null && !stop.platformInfo!.normal,
            ),
          ],
        ),
      ),
    );
  }
}

bool _hasMapPoints(List<VehicleStop> stops) {
  var count = 0;
  for (final s in stops) {
    final info = s.stationInfo;
    if (info != null && info.latitude != 0 && info.longitude != 0) {
      count++;
      if (count >= 2) return true;
    }
  }
  return false;
}

class _RouteMapCard extends StatefulWidget {
  const _RouteMapCard({required this.stops, this.hero = false});

  final List<VehicleStop> stops;
  final bool hero;

  @override
  State<_RouteMapCard> createState() => _RouteMapCardState();
}

class _RouteMapCardState extends State<_RouteMapCard> {
  bool _ready = false;

  static const _minimalLightStyle = '''[
    {"featureType": "poi", "stylers": [{"visibility": "off"}]},
    {"featureType": "landscape.natural", "elementType": "geometry", "stylers": [{"color": "#f2f3f5"}]},
    {"featureType": "road", "elementType": "labels", "stylers": [{"visibility": "off"}]},
    {"featureType": "road.local", "stylers": [{"visibility": "off"}]},
    {"featureType": "road.highway", "elementType": "geometry", "stylers": [{"color": "#d6dbe3"}]},
    {"featureType": "road.arterial", "elementType": "geometry", "stylers": [{"color": "#e3e7ed"}]},
    {"featureType": "transit", "stylers": [{"visibility": "off"}]},
    {"featureType": "administrative.country", "elementType": "labels", "stylers": [{"visibility": "off"}]},
    {"featureType": "administrative.locality", "elementType": "labels.text.fill", "stylers": [{"color": "#43474e"}]}
  ]''';

  static const _minimalDarkStyle = '''[
    {"elementType": "geometry", "stylers": [{"color": "#191c20"}]},
    {"elementType": "labels.text.fill", "stylers": [{"color": "#d0d4de"}]},
    {"elementType": "labels.text.stroke", "stylers": [{"color": "#111418"}]},
    {"featureType": "poi", "stylers": [{"visibility": "off"}]},
    {"featureType": "road", "elementType": "labels", "stylers": [{"visibility": "off"}]},
    {"featureType": "road.local", "elementType": "geometry", "stylers": [{"color": "#2b3038"}]},
    {"featureType": "road.arterial", "elementType": "geometry", "stylers": [{"color": "#4c5360"}]},
    {"featureType": "road.highway", "elementType": "geometry", "stylers": [{"color": "#6b7485"}]},
    {"featureType": "road.highway.controlled_access", "elementType": "geometry", "stylers": [{"color": "#7b8599"}]},
    {"featureType": "transit", "stylers": [{"visibility": "off"}]},
    {"featureType": "administrative.country", "elementType": "labels", "stylers": [{"visibility": "off"}]},
    {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#0e1115"}]}
  ]''';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mapped = <(VehicleStop, LatLng)>[
      for (final s in widget.stops)
        if (s.stationInfo != null &&
            s.stationInfo!.latitude != 0 &&
            s.stationInfo!.longitude != 0)
          (s, LatLng(s.stationInfo!.latitude, s.stationInfo!.longitude)),
    ];
    final points = [for (final e in mapped) e.$2];

    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLon = points.first.longitude;
    var maxLon = points.first.longitude;
    for (final p in points) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLon = math.min(minLon, p.longitude);
      maxLon = math.max(maxLon, p.longitude);
    }
    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLon),
      northeast: LatLng(maxLat, maxLon),
    );
    final center = LatLng((minLat + maxLat) / 2, (minLon + maxLon) / 2);

    final passedPoints = <LatLng>[];
    final upcomingPoints = <LatLng>[];
    for (final (stop, pt) in mapped) {
      if (stop.left) {
        passedPoints.add(pt);
      } else {
        if (upcomingPoints.isEmpty && passedPoints.isNotEmpty) {
          upcomingPoints.add(passedPoints.last);
        }
        upcomingPoints.add(pt);
      }
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final lastLeftIndex = mapped.lastIndexWhere((e) => e.$1.left);
    final trainPosition = lastLeftIndex >= 0
        ? mapped[lastLeftIndex].$2
        : (mapped.isNotEmpty ? mapped.first.$2 : null);

    final bgColor = isDark ? const Color(0xFF191C20) : const Color(0xFFF2F3F5);
    final Widget map = Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: GoogleMap(
            initialCameraPosition: CameraPosition(target: center, zoom: 9),
            style: isDark ? _minimalDarkStyle : _minimalLightStyle,
            scrollGesturesEnabled: false,
            zoomGesturesEnabled: false,
            tiltGesturesEnabled: false,
            rotateGesturesEnabled: false,
            zoomControlsEnabled: false,
            myLocationButtonEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
            onMapCreated: (controller) async {
              if (points.length >= 2) {
                await Future<void>.delayed(const Duration(milliseconds: 120));
                try {
                  await controller.moveCamera(
                    CameraUpdate.newLatLngBounds(bounds, 36),
                  );
                } catch (_) {}
              }
              await Future<void>.delayed(const Duration(milliseconds: 80));
              if (mounted) setState(() => _ready = true);
            },
            polylines: {
              if (passedPoints.length >= 2)
                Polyline(
                  polylineId: const PolylineId('passed'),
                  points: passedPoints,
                  width: 4,
                  color: scheme.outline.withValues(alpha: 0.7),
                ),
              if (upcomingPoints.length >= 2)
                Polyline(
                  polylineId: const PolylineId('upcoming'),
                  points: upcomingPoints,
                  width: 5,
                  color: scheme.primary,
                ),
            },
            circles: {
              for (var i = 0; i < mapped.length; i++)
                Circle(
                  circleId: CircleId('stop_$i'),
                  center: mapped[i].$2,
                  radius: (i == 0 || i == mapped.length - 1) ? 1100 : 550,
                  fillColor: mapped[i].$1.left ? scheme.outline : scheme.primary,
                  strokeColor: Colors.white,
                  strokeWidth: (i == 0 || i == mapped.length - 1) ? 3 : 2,
                ),
            },
            markers: {
              if (trainPosition != null)
                Marker(
                  markerId: const MarkerId('train_position'),
                  position: trainPosition,
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure,
                  ),
                ),
            },
          ),
        ),
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: _ready ? 0 : 1,
            duration: const Duration(milliseconds: 220),
            child: ColoredBox(color: bgColor),
          ),
        ),
      ],
    );

    if (widget.hero) return map;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(height: 185, child: map),
    );
  }
}

void _showUnitDialog(
  BuildContext context,
  List<CompositionUnit> units,
  int initialIndex,
) {
  showDialog<void>(
    context: context,
    builder: (ctx) => _UnitDialog(units: units, initialIndex: initialIndex),
  );
}

class _UnitDialog extends StatefulWidget {
  const _UnitDialog({required this.units, required this.initialIndex});

  final List<CompositionUnit> units;
  final int initialIndex;

  @override
  State<_UnitDialog> createState() => _UnitDialogState();
}

class _UnitDialogState extends State<_UnitDialog> {
  late int _index = widget.initialIndex.clamp(0, widget.units.length - 1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final unit = widget.units[_index];
    final label = [
      unit.materialType.parentType,
      unit.materialType.subType,
    ].where((s) => s.isNotEmpty).join(' ');

    final capacityChips = <Widget>[
      if (unit.seatsFirstClass > 0)
        _UnitFeatureChip(
          icon: Icons.airline_seat_recline_extra,
          label: l10n.unitFirstClassSeats(unit.seatsFirstClass),
          highlighted: true,
        ),
      if (unit.seatsCoupeFirstClass > 0)
        _UnitFeatureChip(
          icon: Icons.airline_seat_recline_extra,
          label: l10n.unitFirstClassCoupe(unit.seatsCoupeFirstClass),
          highlighted: true,
        ),
      if (unit.standingPlacesFirstClass > 0)
        _UnitFeatureChip(
          icon: Icons.accessibility_new,
          label: l10n.unitFirstClassStanding(unit.standingPlacesFirstClass),
          highlighted: true,
        ),
      if (unit.seatsSecondClass > 0)
        _UnitFeatureChip(
          icon: Icons.event_seat,
          label: l10n.unitSecondClassSeats(unit.seatsSecondClass),
        ),
      if (unit.seatsCoupeSecondClass > 0)
        _UnitFeatureChip(
          icon: Icons.event_seat,
          label: l10n.unitSecondClassCoupe(unit.seatsCoupeSecondClass),
        ),
      if (unit.standingPlacesSecondClass > 0)
        _UnitFeatureChip(
          icon: Icons.accessibility_new,
          label: l10n.unitSecondClassStanding(unit.standingPlacesSecondClass),
        ),
    ];

    final amenityChips = <Widget>[
      if (unit.hasFirstClassOutlets)
        _UnitFeatureChip(icon: Icons.power, label: l10n.unitFirstClassOutlets),
      if (unit.hasSecondClassOutlets)
        _UnitFeatureChip(icon: Icons.power, label: l10n.unitSecondClassOutlets),
      if (unit.hasToilets)
        _UnitFeatureChip(icon: Icons.wc, label: l10n.unitToilets),
      if (unit.hasBikeSection)
        _UnitFeatureChip(icon: Icons.pedal_bike, label: l10n.unitBikeArea),
      if (unit.hasPrmSection)
        _UnitFeatureChip(icon: Icons.accessible, label: l10n.unitPrmAccess),
      if (unit.hasPriorityPlaces)
        _UnitFeatureChip(icon: Icons.elderly, label: l10n.unitPrioritySeats),
      if (unit.hasAirco)
        _UnitFeatureChip(icon: Icons.ac_unit, label: l10n.unitAirConditioning),
      if (unit.hasHeating)
        _UnitFeatureChip(icon: Icons.thermostat, label: l10n.unitHeating),
      if (unit.hasSemiAutomaticInteriorDoors)
        _UnitFeatureChip(icon: Icons.sensor_door, label: l10n.unitSemiAutoDoors),
      if (unit.canPassToNextUnit)
        _UnitFeatureChip(icon: Icons.compare_arrows, label: l10n.unitWalkThrough),
    ];

    final specs = <String>[
      if (unit.lengthInMeter > 0) '${unit.lengthInMeter} m',
      if (unit.materialNumber.isNotEmpty) 'N° ${unit.materialNumber}',
      if (unit.tractionType.isNotEmpty) unit.tractionType,
      if (unit.materialType.orientation.isNotEmpty)
        unit.materialType.orientation,
    ];

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (widget.units.length > 1) ...[
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _index > 0
                          ? () => setState(() => _index--)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _index < widget.units.length - 1
                          ? () => setState(() => _index++)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      l10n.unitCarTitle(_index + 1, widget.units.length),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (label.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 96,
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              left: 20,
                              right: 20,
                              bottom: 16,
                              child: Container(
                                height: 2,
                                color: scheme.outlineVariant.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                            ),
                            TrainUnitImage(
                              unit: unit,
                              scale: 0.78,
                              errorWidget: const Icon(Icons.train, size: 42),
                            ),
                          ],
                        ),
                      ),
                      if (capacityChips.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Wrap(spacing: 8, runSpacing: 8, children: capacityChips),
                      ],
                      if (amenityChips.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(spacing: 8, runSpacing: 8, children: amenityChips),
                      ],
                      if (specs.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Divider(
                          height: 1,
                          color: scheme.outlineVariant.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          specs.join(' · '),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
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

class _UnitFeatureChip extends StatelessWidget {
  const _UnitFeatureChip({
    required this.icon,
    required this.label,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted
            ? scheme.primaryContainer
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: highlighted ? scheme.onPrimaryContainer : scheme.onSurface,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: highlighted ? scheme.onPrimaryContainer : scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
