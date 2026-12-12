import 'package:flutter/foundation.dart';

import '../../models/connection.dart';
import '../../models/station.dart';
import '../../services/connection_query.dart';
import '../../services/irail_api_service.dart';
import '../../services/irail_exception.dart';
import '../../services/irail_language.dart';
import '../../services/planner_preferences.dart';

/// Planner state and logic (Android: `PlannerViewModel` + the non-UI parts
/// of `PlannerFragment`).
class PlannerController extends ChangeNotifier {
  PlannerController({
    required this._api,
    required PlannerPreferences preferences,
    DateTime Function()? clock,
  }) : _prefs = preferences,
       _clock = clock ?? DateTime.now {
    _dateTime = _clock();
  }

  final IrailApiService _api;
  final PlannerPreferences _prefs;
  final DateTime Function() _clock;

  StationRef _from = PlannerPreferences.defaultFrom;
  StationRef _to = PlannerPreferences.defaultTo;
  late DateTime _dateTime;
  TimeSelection _timeSelection = TimeSelection.departure;
  IrailLanguage language = IrailLanguage.en;

  ConnectionsResponse? _result;
  IrailException? _error;
  bool _loading = false;
  bool _sameStationError = false;
  bool _initialized = false;
  int _requestId = 0;

  StationRef get from => _from;
  StationRef get to => _to;
  DateTime get dateTime => _dateTime;
  TimeSelection get timeSelection => _timeSelection;

  /// Last results (possibly restored from the cache at start-up).
  ConnectionsResponse? get result => _result;

  /// Error of the last search, if it failed.
  IrailException? get error => _error;
  bool get isLoading => _loading;

  /// The last search was refused because both stations are the same.
  bool get sameStationError => _sameStationError;
  bool get initialized => _initialized;

  /// Restores the stations, the time mode and the last results.
  Future<void> init() async {
    _from = await _prefs.readFrom();
    _to = await _prefs.readTo();
    _timeSelection = await _prefs.readTimeSelection();
    _result = await _prefs.readCachedConnections();
    _initialized = true;
    notifyListeners();
  }

  void setFrom(StationRef station) {
    _from = station;
    _sameStationError = false;
    _prefs.writeStations(_from, _to);
    notifyListeners();
  }

  void setTo(StationRef station) {
    _to = station;
    _sameStationError = false;
    _prefs.writeStations(_from, _to);
    notifyListeners();
  }

  /// Swaps departure and arrival (Android: `mybuttonInvert`).
  void swap() {
    final tmp = _from;
    _from = _to;
    _to = tmp;
    _prefs.writeStations(_from, _to);
    notifyListeners();
  }

  /// Loads a trip (e.g. a favourite) and searches it from now.
  Future<void> openRoute(StationRef from, StationRef to) {
    _from = from;
    _to = to;
    _dateTime = _clock();
    _prefs.writeStations(_from, _to);
    return search();
  }

  void setDateTime(DateTime value) {
    _dateTime = value;
    notifyListeners();
  }

  void resetToNow() => setDateTime(_clock());

  void setTimeSelection(TimeSelection value) {
    if (value == _timeSelection) return;
    _timeSelection = value;
    _prefs.writeTimeSelection(value);
    notifyListeners();
  }

  /// One hour earlier, then search (Android: `appbarPrev`).
  Future<void> earlier() {
    _dateTime = _dateTime.subtract(const Duration(hours: 1));
    return search();
  }

  /// One hour later, then search (Android: `appbarNext`).
  Future<void> later() {
    _dateTime = _dateTime.add(const Duration(hours: 1));
    return search();
  }

  ConnectionQuery get query => ConnectionQuery(
    from: _from,
    to: _to,
    dateTime: _dateTime,
    timeSelection: _timeSelection,
    language: language,
  );

  /// Runs the search. Only the latest request updates the state.
  Future<void> search() async {
    if (_from.sameAs(_to)) {
      _sameStationError = true;
      notifyListeners();
      return;
    }
    _sameStationError = false;
    final id = ++_requestId;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _api.searchConnections(query);
      if (id != _requestId) return;
      _result = response;
      await _prefs.writeCachedConnections(response);
    } on IrailException catch (e) {
      if (id != _requestId) return;
      _error = e;
    } finally {
      if (id == _requestId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
