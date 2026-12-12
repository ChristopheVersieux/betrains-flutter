import 'common.dart';
import 'json_utils.dart';

/// One end of a connection or of a via (Android: `bo.Station` as used by
/// `Connection` and `Via`).
class ConnectionStop {
  const ConnectionStop({
    required this.station,
    required this.time,
    this.stationInfo,
    this.delay = 0,
    this.platform = '',
    this.platformInfo,
    this.vehicle,
    this.vehicleInfo,
    this.direction,
    this.canceled = false,
    this.left = false,
    this.arrived = false,
    this.walking = false,
    this.occupancy = Occupancy.unknown,
  });

  final String station;
  final StationInfo? stationInfo;

  /// Scheduled time (UTC).
  final DateTime time;

  /// Delay in seconds.
  final int delay;
  final String platform;
  final PlatformInfo? platformInfo;

  /// e.g. `BE.NMBS.IC3832`.
  final String? vehicle;
  final VehicleInfo? vehicleInfo;

  /// Terminus of the train ("direction").
  final String? direction;
  final bool canceled;
  final bool left;
  final bool arrived;

  /// A walking leg rather than a train.
  final bool walking;
  final Occupancy occupancy;

  /// Expected time = scheduled time + delay.
  DateTime get realTime => time.add(Duration(seconds: delay));

  bool get isDelayed => delay > 0;

  /// The platform is known (iRail uses "?" for unknown).
  bool get hasPlatform => platform.isNotEmpty && platform != '?';

  /// Android `ConnectionAdapter.bindPlatform`: `platforminfo.normal == 0`.
  bool get platformChanged => platformInfo != null && !platformInfo!.normal;

  factory ConnectionStop.fromJson(JsonMap json) => ConnectionStop(
    station: parseString(json['station']) ?? '',
    stationInfo: StationInfo.maybe(json['stationinfo']),
    time: epochToDateTime(json['time']),
    delay: parseInt(json['delay']),
    platform: parseString(json['platform']) ?? '',
    platformInfo: PlatformInfo.maybe(json['platforminfo']),
    vehicle: parseString(json['vehicle']),
    vehicleInfo: VehicleInfo.maybe(json['vehicleinfo']),
    direction: parseString(asMap(json['direction'])?['name']),
    canceled: parseBool(json['canceled']),
    left: parseBool(json['left']),
    arrived: parseBool(json['arrived']),
    walking: parseBool(json['walking']),
    occupancy: Occupancy.parse(json['occupancy']),
  );
}

/// A transfer between two trains (Android: `bo.Via`).
class Via {
  const Via({
    required this.station,
    required this.arrival,
    required this.departure,
    this.stationInfo,
    this.vehicle,
  });

  final String station;
  final StationInfo? stationInfo;

  /// Arrival of the incoming train at the transfer station.
  final ConnectionStop arrival;

  /// Departure of the outgoing train from the transfer station.
  final ConnectionStop departure;

  /// Outgoing vehicle.
  final String? vehicle;

  /// Scheduled transfer time. Computed from both times, like
  /// `Via.getTimeBetween()` in the Android app (iRail's `timebetween` is
  /// not used there).
  Duration get timeBetween => Duration(
    seconds: (departure.time.difference(arrival.time).inSeconds).abs(),
  );

  /// Transfer time once both delays are applied (may be negative:
  /// the connection is probably missed).
  Duration get realTimeBetween =>
      departure.realTime.difference(arrival.realTime);

  bool get isAtRisk => realTimeBetween.inMinutes < 2;

  factory Via.fromJson(JsonMap json) => Via(
    station: parseString(json['station']) ?? '',
    stationInfo: StationInfo.maybe(json['stationinfo']),
    arrival: ConnectionStop.fromJson(asMap(json['arrival']) ?? const {}),
    departure: ConnectionStop.fromJson(asMap(json['departure']) ?? const {}),
    vehicle: parseString(json['vehicle']),
  );
}

/// One leg of a journey on a single vehicle (derived, not in the API).
class Leg {
  const Leg({required this.from, required this.to});

  final ConnectionStop from;
  final ConnectionStop to;

  String? get vehicle => from.vehicle ?? to.vehicle;
  VehicleInfo? get vehicleInfo => from.vehicleInfo ?? to.vehicleInfo;
  Duration get duration => to.time.difference(from.time);
  bool get walking => from.walking || to.walking;
  bool get canceled => from.canceled || to.canceled;
}

/// A journey proposal (Android: `bo.Connection`).
class Connection {
  const Connection({
    required this.departure,
    required this.arrival,
    required this.duration,
    this.id,
    this.vias = const [],
    this.alerts = const [],
  });

  final String? id;
  final ConnectionStop departure;
  final ConnectionStop arrival;

  /// Scheduled duration (iRail `duration`, seconds).
  final Duration duration;
  final List<Via> vias;
  final List<Alert> alerts;

  bool get isDirect => vias.isEmpty;
  int get changes => vias.length;

  /// Android: `departure.isCancelled() || arrival.isCancelled()`, extended to
  /// the transfers.
  bool get isCanceled =>
      departure.canceled ||
      arrival.canceled ||
      vias.any((v) => v.arrival.canceled || v.departure.canceled);

  Occupancy get occupancy => departure.occupancy;

  /// The successive rides: departure → via 1 → … → arrival.
  List<Leg> get legs {
    final result = <Leg>[];
    var from = departure;
    for (final via in vias) {
      result.add(Leg(from: from, to: via.arrival));
      from = via.departure;
    }
    result.add(Leg(from: from, to: arrival));
    return result;
  }

  factory Connection.fromJson(JsonMap json) => Connection(
    id: parseString(json['id']),
    departure: ConnectionStop.fromJson(asMap(json['departure']) ?? const {}),
    arrival: ConnectionStop.fromJson(asMap(json['arrival']) ?? const {}),
    duration: Duration(seconds: parseInt(json['duration'])),
    vias: wrappedList(json['vias'], 'via').map(Via.fromJson).toList(),
    alerts: Alert.listFrom(json['alerts']),
  );
}

/// Result of `/connections/` (Android: `bo.Connections`).
class ConnectionsResponse {
  const ConnectionsResponse({
    required this.connections,
    this.version,
    this.timestamp,
    this.source,
  });

  final String? version;

  /// The decoded JSON this response was read from (cached by the planner,
  /// like `PREF_CACHED` in the Android app).
  final JsonMap? source;
  final DateTime? timestamp;
  final List<Connection> connections;

  factory ConnectionsResponse.fromJson(JsonMap json) => ConnectionsResponse(
    version: parseString(json['version']),
    timestamp: json['timestamp'] == null
        ? null
        : epochToDateTime(json['timestamp']),
    connections: asList(json['connection']).map(Connection.fromJson).toList(),
    source: json,
  );

  /// Alerts present on *every* connection, shown once above the list
  /// (Android: `PlannerFragment.checkSingleAlert`). Matched on the header.
  List<Alert> get commonAlerts {
    if (connections.isEmpty) return const [];
    var common = connections.first.alerts;
    for (final c in connections.skip(1)) {
      final headers = c.alerts.map((a) => a.header).toSet();
      common = common.where((a) => headers.contains(a.header)).toList();
      if (common.isEmpty) break;
    }
    return common;
  }

  /// Alerts of [connection] that are not already in [commonAlerts].
  List<Alert> ownAlerts(Connection connection) {
    final shared = commonAlerts.map((a) => a.header).toSet();
    return connection.alerts.where((a) => !shared.contains(a.header)).toList();
  }
}
