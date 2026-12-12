import 'common.dart';
import 'json_utils.dart';

/// A departure on a station board (Android: `Station.StationDeparture`).
class LiveboardDeparture {
  const LiveboardDeparture({
    required this.station,
    required this.time,
    required this.vehicle,
    this.stationInfo,
    this.vehicleInfo,
    this.delay = 0,
    this.platform = '',
    this.platformInfo,
    this.canceled = false,
    this.left = false,
    this.occupancy = Occupancy.unknown,
    this.alerts = const [],
  });

  /// Destination of the train.
  final String station;
  final StationInfo? stationInfo;
  final DateTime time;

  /// e.g. `BE.NMBS.IC3832`.
  final String vehicle;
  final VehicleInfo? vehicleInfo;

  /// Delay in seconds.
  final int delay;
  final String platform;
  final PlatformInfo? platformInfo;
  final bool canceled;
  final bool left;
  final Occupancy occupancy;
  final List<Alert> alerts;

  factory LiveboardDeparture.fromJson(JsonMap json) => LiveboardDeparture(
    station: parseString(json['station']) ?? '',
    stationInfo: StationInfo.maybe(json['stationinfo']),
    time: epochToDateTime(json['time']),
    vehicle: parseString(json['vehicle']) ?? '',
    vehicleInfo: VehicleInfo.maybe(json['vehicleinfo']),
    delay: parseInt(json['delay']),
    platform: parseString(json['platform']) ?? '',
    platformInfo: PlatformInfo.maybe(json['platforminfo']),
    canceled: parseBool(json['canceled']),
    left: parseBool(json['left']),
    occupancy: Occupancy.parse(json['occupancy']),
    alerts: Alert.listFrom(json['alerts']),
  );
}

/// Result of `/liveboard/` (Android: `ConnectionMaker.Liveboard`).
class Liveboard {
  const Liveboard({
    required this.station,
    required this.departures,
    this.stationInfo,
    this.timestamp,
  });

  final String station;
  final StationInfo? stationInfo;
  final List<LiveboardDeparture> departures;
  final DateTime? timestamp;

  factory Liveboard.fromJson(JsonMap json) => Liveboard(
    station: parseString(json['station']) ?? '',
    stationInfo: StationInfo.maybe(json['stationinfo']),
    departures: wrappedList(
      json['departures'],
      'departure',
    ).map(LiveboardDeparture.fromJson).toList(),
    timestamp: json['timestamp'] == null
        ? null
        : epochToDateTime(json['timestamp']),
  );
}
