import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/station.dart';
import '../../services/app_services.dart';
import '../../services/location_service.dart';
import '../../services/station_repository.dart';
import '../../utils/geo.dart';
import '../../widgets/error_view.dart';
import '../../widgets/segmented_tile.dart';
import '../app_shell.dart';
import '../station_board/station_board_screen.dart';

/// A station with its distance from the user.
typedef NearbyStation = ({Station station, double meters});

/// Sorts [stations] by distance from ([lat], [lon]) and keeps [limit].
List<NearbyStation> nearestStations(
  List<Station> stations,
  double lat,
  double lon, {
  int limit = 30,
}) {
  final list = [
    for (final s in stations)
      if (s.latitude != 0 || s.longitude != 0)
        (station: s, meters: distanceMeters(lat, lon, s.latitude, s.longitude)),
  ]..sort((a, b) => a.meters.compareTo(b.meters));
  return list.take(limit).toList();
}

/// Closest stations (Android: `ClosestFragment`; module
/// `ClosestStationsScreen`). Uses the bundled station list, so it works
/// offline once the position is known.
class ClosestStationsScreen extends StatefulWidget {
  const ClosestStationsScreen({super.key});

  @override
  State<ClosestStationsScreen> createState() => _ClosestStationsScreenState();
}

class _ClosestStationsScreenState extends State<ClosestStationsScreen> {
  List<NearbyStation>? _stations;
  double? _accuracy;
  Object? _error;
  bool _loading = false;

  Future<void> _load() async {
    final services = AppScope.of(context);
    final language = AppScope.languageOf(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fix = await services.location.currentPosition();
      final all = await services.stations.load(language);
      if (!mounted) return;
      setState(() {
        _accuracy = fix.accuracyMeters;
        _stations = nearestStations(all, fix.latitude, fix.longitude);
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stations = _stations;
    final language = AppScope.languageOf(context);
    return Scaffold(
      appBar: AppBar(
        leading: AppDrawerButton.maybeOf(context),
        title: Text(l10n.navClosest),
        actions: [
          IconButton(
            tooltip: l10n.refresh,
            icon: const Icon(Icons.my_location),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            if (_loading)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  children: [
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    Text(l10n.closestWaitGps),
                  ],
                ),
              ),
            if (_error != null) _LocationError(error: _error!, onRetry: _load),
            if (stations == null && !_loading && _error == null)
              EmptyState(
                icon: Icons.near_me_outlined,
                message: l10n.navClosest,
                action: FilledButton.icon(
                  key: const Key('locateButton'),
                  onPressed: _load,
                  icon: const Icon(Icons.my_location),
                  label: Text(l10n.search),
                ),
              ),
            if (_accuracy != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8, left: 4),
                child: Text(
                  l10n.closestAccuracy(_accuracy!.round().toString()),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (stations != null)
              for (var i = 0; i < stations.length; i++)
                _NearbyTile(
                  name: StationRepository.displayName(
                    stations[i].station,
                    language,
                  ),
                  meters: stations[i].meters,
                  position: SegmentPosition.of(i, stations.length),
                  onTap: () => StationBoardScreen.open(
                    context,
                    stationId: stations[i].station.id,
                    stationName: StationRepository.displayName(
                      stations[i].station,
                      language,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _LocationError extends StatelessWidget {
  const _LocationError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final location = AppScope.of(context).location;
    final error = this.error;
    if (error is! LocationException) {
      return ErrorCard(error: error, onRetry: onRetry);
    }
    final problem = error.problem;
    final (message, actionLabel, action) = switch (problem) {
      LocationProblem.serviceDisabled => (
        l10n.closestLocationOff,
        l10n.closestOpenGps,
        location.openLocationSettings,
      ),
      LocationProblem.permissionDeniedForever => (
        l10n.closestPermissionDenied,
        l10n.closestOpenAppSettings,
        location.openAppSettings,
      ),
      LocationProblem.permissionDenied => (
        l10n.closestPermissionDenied,
        l10n.retry,
        () async => onRetry(),
      ),
    };
    return EmptyState(
      icon: Icons.location_off_outlined,
      message: message,
      action: FilledButton.tonal(onPressed: action, child: Text(actionLabel)),
    );
  }
}

class _NearbyTile extends StatelessWidget {
  const _NearbyTile({
    required this.name,
    required this.meters,
    required this.position,
    required this.onTap,
  });

  final String name;
  final double meters;
  final SegmentPosition position;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final walk = walkingMinutes(meters);
    return SegmentedTile(
      position: position,
      onTap: onTap,
      child: ListTile(
        leading: Icon(Icons.train, color: scheme.primary),
        title: Text(name),
        subtitle: walk == null ? null : Text(l10n.closestWalk(walk)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            formatDistance(meters),
            style: TextStyle(
              color: scheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
