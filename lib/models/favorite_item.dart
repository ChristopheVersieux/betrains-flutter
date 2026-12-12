import 'station.dart';

/// Kind of favourite. Codes match the Android database
/// (`Utils.addAsStarred`: 1 = station, 2 = vehicle, 3 = trip).
enum FavoriteType {
  station(1),
  train(2),
  route(3);

  const FavoriteType(this.code);
  final int code;

  static FavoriteType fromCode(int code) => FavoriteType.values.firstWhere(
    (e) => e.code == code,
    orElse: () => FavoriteType.station,
  );
}

/// A favourite station, train or trip (Android: `DbAdapterConnection` fav rows).
///
/// Same two-column layout as the Android table:
/// - station: [name] = station name, [secondary] = station id;
/// - train: [name] = vehicle id (`BE.NMBS.IC532`), [secondary] = '';
/// - route: [name] = departure, [secondary] = arrival, plus optional ids.
class FavoriteItem {
  const FavoriteItem({
    required this.name,
    required this.secondary,
    required this.type,
    this.fromId,
    this.toId,
  });

  factory FavoriteItem.station(StationRef station) => FavoriteItem(
    name: station.name,
    secondary: station.id ?? '',
    type: FavoriteType.station,
  );

  factory FavoriteItem.train(String vehicleId) =>
      FavoriteItem(name: vehicleId, secondary: '', type: FavoriteType.train);

  factory FavoriteItem.route(StationRef from, StationRef to) => FavoriteItem(
    name: from.name,
    secondary: to.name,
    type: FavoriteType.route,
    fromId: from.id,
    toId: to.id,
  );

  final String name;
  final String secondary;
  final FavoriteType type;

  /// Route only: iRail ids of both ends (not in the Android table).
  final String? fromId;
  final String? toId;

  String get uniqueKey => '${type.code}|$name|$secondary';

  /// Station favourites as a planner station.
  StationRef get asStation =>
      StationRef(name, id: secondary.isEmpty ? null : secondary);

  StationRef get routeFrom => StationRef(name, id: fromId);
  StationRef get routeTo => StationRef(secondary, id: toId);

  factory FavoriteItem.fromJson(Map<String, dynamic> json) => FavoriteItem(
    name: (json['name'] ?? '').toString(),
    secondary: (json['secondary'] ?? '').toString(),
    type: FavoriteType.fromCode(
      json['type'] is int
          ? json['type'] as int
          : int.tryParse((json['type'] ?? '1').toString()) ?? 1,
    ),
    fromId: json['fromId']?.toString(),
    toId: json['toId']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'secondary': secondary,
    'type': type.code,
    if (fromId != null) 'fromId': fromId,
    if (toId != null) 'toId': toId,
  };

  @override
  bool operator ==(Object other) =>
      other is FavoriteItem && other.uniqueKey == uniqueKey;

  @override
  int get hashCode => uniqueKey.hashCode;
}
