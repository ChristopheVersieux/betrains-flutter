import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/connection.dart';
import '../models/station.dart';
import 'connection_query.dart';

/// Persistent planner state (Android: SharedPreferences keys `pStart`,
/// `pStop`, `cached` and `Plannerdapref`).
abstract class PlannerPreferences {
  static const defaultFrom = StationRef('Mons', id: 'BE.NMBS.008881000');
  static const defaultTo = StationRef('Tournai', id: 'BE.NMBS.008885001');

  Future<StationRef> readFrom();
  Future<StationRef> readTo();
  Future<void> writeStations(StationRef from, StationRef to);

  Future<TimeSelection> readTimeSelection();
  Future<void> writeTimeSelection(TimeSelection value);

  /// Last successful search, shown at start-up.
  Future<ConnectionsResponse?> readCachedConnections();
  Future<void> writeCachedConnections(ConnectionsResponse response);
}

class SharedPrefsPlannerPreferences implements PlannerPreferences {
  SharedPrefsPlannerPreferences([SharedPreferencesAsync? prefs])
    : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static const _kStart = 'pStart';
  static const _kStartId = 'pStartId';
  static const _kStop = 'pStop';
  static const _kStopId = 'pStopId';
  static const _kTimeSel = 'timeSel';
  static const _kCached = 'cached';

  Future<StationRef> _read(
    String nameKey,
    String idKey,
    StationRef fallback,
  ) async {
    final name = await _prefs.getString(nameKey);
    if (name == null || name.isEmpty) return fallback;
    return StationRef(name, id: await _prefs.getString(idKey));
  }

  @override
  Future<StationRef> readFrom() =>
      _read(_kStart, _kStartId, PlannerPreferences.defaultFrom);

  @override
  Future<StationRef> readTo() =>
      _read(_kStop, _kStopId, PlannerPreferences.defaultTo);

  @override
  Future<void> writeStations(StationRef from, StationRef to) async {
    await _prefs.setString(_kStart, from.name);
    await _prefs.setString(_kStop, to.name);
    from.id == null
        ? await _prefs.remove(_kStartId)
        : await _prefs.setString(_kStartId, from.id!);
    to.id == null
        ? await _prefs.remove(_kStopId)
        : await _prefs.setString(_kStopId, to.id!);
  }

  @override
  Future<TimeSelection> readTimeSelection() async =>
      TimeSelection.fromApiValue(await _prefs.getString(_kTimeSel));

  @override
  Future<void> writeTimeSelection(TimeSelection value) =>
      _prefs.setString(_kTimeSel, value.apiValue);

  @override
  Future<ConnectionsResponse?> readCachedConnections() async {
    final raw = await _prefs.getString(_kCached);
    if (raw == null || raw.isEmpty) return null;
    try {
      return ConnectionsResponse.fromJson(
        (jsonDecode(raw) as Map).cast<String, dynamic>(),
      );
    } catch (_) {
      return null; // Corrupt or old format: ignore, like the Android app.
    }
  }

  @override
  Future<void> writeCachedConnections(ConnectionsResponse response) async {
    final source = response.source;
    if (source != null) await _prefs.setString(_kCached, jsonEncode(source));
  }
}

/// In-memory implementation, for tests and previews.
class InMemoryPlannerPreferences implements PlannerPreferences {
  StationRef from = PlannerPreferences.defaultFrom;
  StationRef to = PlannerPreferences.defaultTo;
  TimeSelection timeSelection = TimeSelection.departure;
  ConnectionsResponse? cached;

  @override
  Future<StationRef> readFrom() async => from;
  @override
  Future<StationRef> readTo() async => to;
  @override
  Future<void> writeStations(StationRef from, StationRef to) async {
    this.from = from;
    this.to = to;
  }

  @override
  Future<TimeSelection> readTimeSelection() async => timeSelection;
  @override
  Future<void> writeTimeSelection(TimeSelection value) async =>
      timeSelection = value;
  @override
  Future<ConnectionsResponse?> readCachedConnections() async => cached;
  @override
  Future<void> writeCachedConnections(ConnectionsResponse response) async =>
      cached = response;
}
