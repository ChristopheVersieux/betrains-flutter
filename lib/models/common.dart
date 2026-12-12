import 'json_utils.dart';

/// `stationinfo` block (Android: `Station.StationInfo`).
class StationInfo {
  const StationInfo({
    required this.id,
    required this.name,
    required this.standardName,
    required this.longitude,
    required this.latitude,
    this.uri,
  });

  /// e.g. `BE.NMBS.008881000`.
  final String id;

  /// Localised name (depends on the `lang` of the request).
  final String name;

  /// Official name, e.g. `Brussel-Zuid/Bruxelles-Midi`.
  final String standardName;

  /// iRail `locationX`.
  final double longitude;

  /// iRail `locationY`.
  final double latitude;
  final String? uri;

  factory StationInfo.fromJson(JsonMap json) => StationInfo(
    id: parseString(json['id']) ?? '',
    name: parseString(json['name']) ?? '',
    standardName:
        parseString(json['standardname']) ?? parseString(json['name']) ?? '',
    longitude: parseDouble(json['locationX']),
    latitude: parseDouble(json['locationY']),
    uri: parseString(json['@id']),
  );

  static StationInfo? maybe(Object? json) {
    final map = asMap(json);
    return map == null ? null : StationInfo.fromJson(map);
  }

  /// `BE.NMBS.008813003` → `008813003`.
  String get shortId => id.replaceFirst('BE.NMBS.', '');

  /// Station photo used by the Android station screen
  /// (`InfoStationFragment`), or null without an id.
  String? get photoUrl => shortId.isEmpty
      ? null
      : 'https://res.cloudinary.com/dywgd02hq/image/upload/$shortId.jpg';
}

/// `platforminfo` block. `normal == false` means the platform changed.
class PlatformInfo {
  const PlatformInfo({required this.name, required this.normal});

  final String name;
  final bool normal;

  factory PlatformInfo.fromJson(JsonMap json) => PlatformInfo(
    name: parseString(json['name']) ?? '',
    // Missing → assume normal (Android: only `normal == 0` is a change).
    normal: json['normal'] == null || parseBool(json['normal']),
  );

  static PlatformInfo? maybe(Object? json) {
    final map = asMap(json);
    return map == null ? null : PlatformInfo.fromJson(map);
  }
}

/// `vehicleinfo` block.
class VehicleInfo {
  const VehicleInfo({
    required this.name,
    this.shortName,
    this.number,
    this.type,
    this.longitude = 0,
    this.latitude = 0,
  });

  /// e.g. `BE.NMBS.IC3832`.
  final String name;

  /// e.g. `IC 3832`.
  final String? shortName;
  final String? number;

  /// e.g. `IC`, `S`, `L`, `P`, `EXP`…
  final String? type;
  final double longitude;
  final double latitude;

  bool get hasPosition => longitude != 0 || latitude != 0;

  factory VehicleInfo.fromJson(JsonMap json) => VehicleInfo(
    name: parseString(json['name']) ?? '',
    shortName: parseString(json['shortname']),
    number: parseString(json['number']),
    type: parseString(json['type']),
    longitude: parseDouble(json['locationX']),
    latitude: parseDouble(json['locationY']),
  );

  static VehicleInfo? maybe(Object? json) {
    final map = asMap(json);
    return map == null ? null : VehicleInfo.fromJson(map);
  }
}

/// Train occupancy (Android: `Occupancy`).
enum Occupancy {
  unknown,
  low,
  medium,
  high;

  static Occupancy parse(Object? json) {
    final name = parseString(asMap(json)?['name'])?.toLowerCase();
    return switch (name) {
      'low' => Occupancy.low,
      'medium' => Occupancy.medium,
      'high' => Occupancy.high,
      _ => Occupancy.unknown,
    };
  }
}

/// An alert attached to a connection, a departure or a vehicle.
class Alert {
  const Alert({
    required this.header,
    required this.description,
    this.lead,
    this.link,
    this.startTime,
    this.endTime,
  });

  final String header;

  /// May contain HTML (the Android app renders it with `Html.fromHtml`).
  final String description;
  final String? lead;
  final String? link;
  final DateTime? startTime;
  final DateTime? endTime;

  factory Alert.fromJson(JsonMap json) => Alert(
    header: parseString(json['header']) ?? '',
    description: parseString(json['description']) ?? '',
    lead: parseString(json['lead']),
    link: parseString(json['link']),
    startTime: json['startTime'] == null
        ? null
        : epochToDateTime(json['startTime']),
    endTime: json['endTime'] == null ? null : epochToDateTime(json['endTime']),
  );

  /// Reads `{"number": "1", "alert": [...]}`.
  static List<Alert> listFrom(Object? wrapper) =>
      wrappedList(wrapper, 'alert').map(Alert.fromJson).toList();

  @override
  bool operator ==(Object other) =>
      other is Alert &&
      other.header == header &&
      other.description == description;

  @override
  int get hashCode => Object.hash(header, description);
}
