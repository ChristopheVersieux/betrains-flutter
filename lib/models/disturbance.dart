import 'json_utils.dart';

enum DisturbanceType {
  /// Unplanned disruption (iRail "disturbance").
  disruption,

  /// Planned works (iRail "planned").
  works,
}

/// A traffic issue (Android: `Perturbations.Perturbation`).
class Disturbance {
  const Disturbance({
    required this.title,
    required this.description,
    required this.type,
    this.link,
    this.timestamp,
  });

  final String title;
  final String description;
  final DisturbanceType type;
  final String? link;
  final DateTime? timestamp;

  factory Disturbance.fromJson(JsonMap json) => Disturbance(
    title: parseString(json['title']) ?? '',
    description: parseString(json['description']) ?? '',
    // Old payloads have no type: treat them as disruptions.
    type: parseString(json['type']) == 'planned'
        ? DisturbanceType.works
        : DisturbanceType.disruption,
    link: parseString(json['link']),
    timestamp: json['timestamp'] == null
        ? null
        : epochToDateTime(json['timestamp']),
  );

  /// Reads the `/disturbances/` response (Android: `bo.Perturbations`).
  static List<Disturbance> listFromResponse(JsonMap json) =>
      asList(json['disturbance']).map(Disturbance.fromJson).toList();
}
