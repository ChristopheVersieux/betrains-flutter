import 'common.dart';
import 'json_utils.dart';

/// A stop of a train (Android: `Vehicle.VehicleStop`).
class VehicleStop {
  const VehicleStop({
    required this.station,
    required this.time,
    this.stationInfo,
    this.delay = 0,
    this.platform = '',
    this.platformInfo,
    this.canceled = false,
    this.left = false,
    this.arrived = false,
    this.isExtraStop = false,
    this.occupancy = Occupancy.unknown,
  });

  /// The Android app strips HTML entities with `Html.fromHtml`.
  final String station;
  final StationInfo? stationInfo;
  final DateTime time;

  /// Delay in seconds.
  final int delay;
  final String platform;
  final PlatformInfo? platformInfo;
  final bool canceled;
  final bool left;
  final bool arrived;
  final bool isExtraStop;
  final Occupancy occupancy;

  int get delayMinutes => delay ~/ 60;

  factory VehicleStop.fromJson(JsonMap json) => VehicleStop(
    station: _unescape(parseString(json['station']) ?? ''),
    stationInfo: StationInfo.maybe(json['stationinfo']),
    time: epochToDateTime(json['time']),
    delay: parseInt(json['delay']),
    platform: parseString(json['platform']) ?? '',
    platformInfo: PlatformInfo.maybe(json['platforminfo']),
    canceled: parseBool(json['canceled']),
    left: parseBool(json['left']),
    arrived: parseBool(json['arrived']),
    isExtraStop: parseBool(json['isExtraStop']),
    occupancy: Occupancy.parse(json['occupancy']),
  );

  static String _unescape(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&#039;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&quot;', '"');
}

/// Result of `/vehicle/` (Android: `bo.Vehicle`).
class VehicleResponse {
  const VehicleResponse({
    required this.id,
    required this.stops,
    this.vehicleInfo,
    this.alerts = const [],
    this.timestamp,
  });

  /// e.g. `BE.NMBS.IC3832`.
  final String id;
  final VehicleInfo? vehicleInfo;
  final List<VehicleStop> stops;
  final List<Alert> alerts;
  final DateTime? timestamp;

  /// Largest delay among the stops not yet left, in minutes
  /// (Android: `Utils.createNotif`).
  int get currentMaxDelayMinutes => stops
      .where((s) => !s.left)
      .fold(0, (max, s) => s.delayMinutes > max ? s.delayMinutes : max);

  bool get hasArrived =>
      stops.isNotEmpty && (stops.last.left || stops.last.arrived);

  factory VehicleResponse.fromJson(JsonMap json) => VehicleResponse(
    id: parseString(json['vehicle']) ?? '',
    vehicleInfo: VehicleInfo.maybe(json['vehicleinfo']),
    stops: wrappedList(
      json['stops'],
      'stop',
    ).map(VehicleStop.fromJson).toList(),
    alerts: Alert.listFrom(json['alerts']),
    timestamp: json['timestamp'] == null
        ? null
        : epochToDateTime(json['timestamp']),
  );
}
