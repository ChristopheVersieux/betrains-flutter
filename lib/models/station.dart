import 'json_utils.dart';

/// A station of the local list (`assets/data/stations*.json`, same shape as
/// iRail `/stations/`; Android: `bo.StationLocation`).
class Station {
  const Station({
    required this.id,
    required this.name,
    required this.standardName,
    required this.latitude,
    required this.longitude,
  });

  /// e.g. `BE.NMBS.008892007`. Accepted by iRail in `from`/`to`.
  final String id;

  /// Name in the language of the file (e.g. `Gand-Saint-Pierre`).
  final String name;

  /// Official name (e.g. `Gent-Sint-Pieters`). The Android app shows it
  /// when the language is English.
  final String standardName;
  final double latitude;
  final double longitude;

  factory Station.fromJson(JsonMap json) => Station(
    id: parseString(json['id']) ?? '',
    name: parseString(json['name']) ?? parseString(json['standardname']) ?? '',
    standardName:
        parseString(json['standardname']) ?? parseString(json['name']) ?? '',
    latitude: parseDouble(json['locationY']),
    longitude: parseDouble(json['locationX']),
  );

  /// Reads `{"station": [...]}`.
  static List<Station> listFromResponse(JsonMap json) =>
      asList(json['station']).map(Station.fromJson).toList();

  @override
  bool operator ==(Object other) => other is Station && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Station($id, $name)';
}

/// A station chosen in the planner: a display name, plus the iRail id when it
/// came from the station list (ids are more robust than names in queries).
class StationRef {
  const StationRef(this.name, {this.id});

  final String name;
  final String? id;

  factory StationRef.fromStation(Station s, String displayName) =>
      StationRef(displayName, id: s.id);

  /// Value sent to iRail in `from` / `to`.
  String get queryValue => (id != null && id!.isNotEmpty) ? id! : name;

  bool sameAs(StationRef other) =>
      (id != null && id == other.id) ||
      name.toLowerCase() == other.name.toLowerCase();

  @override
  bool operator ==(Object other) =>
      other is StationRef && other.name == name && other.id == id;

  @override
  int get hashCode => Object.hash(name, id);

  @override
  String toString() => 'StationRef($name, $id)';
}
