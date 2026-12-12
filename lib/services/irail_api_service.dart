import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/composition.dart';
import '../models/connection.dart';
import '../models/disturbance.dart';
import '../models/json_utils.dart';
import '../models/liveboard.dart';
import '../models/station.dart';
import '../models/vehicle.dart';
import '../utils/formatters.dart';
import 'connection_query.dart';
import 'irail_exception.dart';
import 'irail_language.dart';

/// Client of the iRail API (https://docs.irail.be).
///
/// Replaces `ConnectionRepository` and the Ion calls spread over the Android
/// fragments. Every method throws an [IrailException] on failure.
class IrailApiService {
  IrailApiService({
    http.Client? client,
    Uri? baseUri,
    this.userAgent = defaultUserAgent,
    this.timeout = const Duration(seconds: 10),
    DateTime Function()? clock,
  }) : _client = client ?? http.Client(),
       _baseUri = baseUri ?? Uri.parse('https://api.irail.be'),
       _clock = clock ?? DateTime.now;

  /// iRail asks clients to identify themselves.
  static const defaultUserAgent =
      'WazaBe: BeTrains 1.0.0 for Flutter (tof.cv.mpp)';

  /// Compositions are kept for one hour (Android: composition cache files).
  static const compositionCacheTtl = Duration(hours: 1);

  final http.Client _client;
  final Uri _baseUri;
  final String userAgent;
  final Duration timeout;
  final DateTime Function() _clock;
  final Map<String, ({DateTime fetchedAt, TrainComposition? value})>
  _compositionCache = {};

  // ---------------------------------------------------------------- planner

  /// `GET /v1/connections/`.
  ///
  /// Like the Android repository, a new successful search clears the composition cache.
  Future<ConnectionsResponse> searchConnections(ConnectionQuery query) async {
    final json = await _getJson('/v1/connections/', query.toQueryParameters());
    clearCompositionCache();
    return ConnectionsResponse.fromJson(json);
  }

  // ------------------------------------------------------------ train info

  /// `GET /v1/vehicle/` — stops of a train. [dateTime] selects the day for
  /// trains that do not run today.
  Future<VehicleResponse> getVehicle(
    String vehicleId, {
    IrailLanguage language = IrailLanguage.en,
    DateTime? dateTime,
  }) async {
    final json = await _getJson('/v1/vehicle/', {
      'id': vehicleId,
      'lang': language.code,
      'alerts': 'true',
      ..._dateTimeParams(dateTime),
    });
    return VehicleResponse.fromJson(json);
  }

  /// `GET /v1/composition/` — carriages of a train, or null when unknown.
  /// Results (including "unknown") are cached for [compositionCacheTtl].
  Future<TrainComposition?> getComposition(String vehicleId) async {
    final cached = _compositionCache[vehicleId];
    if (cached != null &&
        _clock().difference(cached.fetchedAt) < compositionCacheTtl) {
      return cached.value;
    }
    final json = await _getJson('/v1/composition/', {'id': vehicleId});
    final value = TrainComposition.fromResponse(json);
    _compositionCache[vehicleId] = (fetchedAt: _clock(), value: value);
    return value;
  }

  void clearCompositionCache() => _compositionCache.clear();

  // ---------------------------------------------------------- station info

  /// `GET /v1/liveboard/` by station id (preferred) or by name.
  Future<Liveboard> getLiveboard({
    String? stationId,
    String? stationName,
    IrailLanguage language = IrailLanguage.en,
    DateTime? dateTime,
  }) async {
    if ((stationId == null || stationId.isEmpty) &&
        (stationName == null || stationName.isEmpty)) {
      throw ArgumentError('stationId or stationName is required');
    }
    final json = await _getJson('/v1/liveboard/', {
      if (stationId != null && stationId.isNotEmpty)
        'id': stationId
      else
        'station': stationName!,
      'lang': language.code,
      'fast': 'true',
      'alerts': 'true',
      ..._dateTimeParams(dateTime),
    });
    return Liveboard.fromJson(json);
  }

  /// `GET /v1/stations/` — the full station list (the app ships a copy in
  /// `assets/data/`).
  Future<List<Station>> getStations({
    IrailLanguage language = IrailLanguage.en,
  }) async {
    final json = await _getJson('/v1/stations/', {'lang': language.code});
    return Station.listFromResponse(json);
  }

  // ---------------------------------------------------------------- traffic

  /// `GET /v1/disturbances/` — disruptions and planned works.
  Future<List<Disturbance>> getDisturbances({
    IrailLanguage language = IrailLanguage.en,
  }) async {
    final json = await _getJson('/v1/disturbances/', {'lang': language.code});
    return Disturbance.listFromResponse(json);
  }

  void close() => _client.close();

  // --------------------------------------------------------------- plumbing

  /// `date`/`time` parameters. A UTC [DateTime] is an instant (e.g. a
  /// departure time from iRail) and is converted to Belgian wall-clock time;
  /// a local one is a time picked by the user and is sent as is.
  Map<String, String> _dateTimeParams(DateTime? value) {
    if (value == null) return const {};
    final dateTime = value.isUtc ? toBrusselsTime(value) : value;
    String two(int v) => v.toString().padLeft(2, '0');
    return {
      'date':
          '${two(dateTime.day)}${two(dateTime.month)}${two(dateTime.year % 100)}',
      'time': '${two(dateTime.hour)}${two(dateTime.minute)}',
    };
  }

  Uri buildUri(String path, Map<String, String> params) => _baseUri.replace(
    path: path,
    queryParameters: {...params, 'format': 'json'},
  );

  Future<JsonMap> _getJson(String path, Map<String, String> params) async {
    final uri = buildUri(path, params);
    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: {'User-Agent': userAgent, 'Accept': 'application/json'},
          )
          .timeout(timeout);
    } on TimeoutException {
      throw IrailNetworkException(
        'Timeout after ${timeout.inSeconds}s',
        isTimeout: true,
      );
    } on http.ClientException catch (e) {
      throw IrailNetworkException(e.message);
    }

    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (response.statusCode != 200) {
      throw _httpError(response.statusCode, body);
    }
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return decoded.cast<String, dynamic>();
      throw const IrailFormatException('Expected a JSON object');
    } on FormatException catch (e) {
      throw IrailFormatException('Invalid JSON: ${e.message}');
    }
  }

  /// Reads iRail's error body (JSON, or an HTML page from a proxy).
  static IrailHttpException _httpError(int status, String body) {
    final truncated = body.length > 2000 ? body.substring(0, 2000) : body;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final message =
            parseString(decoded['message']) ??
            parseString(decoded['error']) ??
            'HTTP $status';
        return IrailHttpException(
          status,
          message,
          exceptionName: parseString(decoded['exception']),
          body: truncated,
        );
      }
    } on FormatException {
      // Not JSON: fall through.
    }
    final title = RegExp(
      r'<title>(.*?)</title>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(body)?.group(1)?.trim();
    return IrailHttpException(
      status,
      (title != null && title.isNotEmpty) ? title : 'HTTP $status',
      body: truncated,
    );
  }
}
