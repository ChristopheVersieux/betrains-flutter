import 'json_utils.dart';

enum DisturbanceType {
  /// Unplanned disruption (iRail "disturbance").
  disruption,

  /// Planned works (iRail "planned").
  works,
}

/// A link embedded in a [Disturbance.description] (iRail `descriptionLinks`).
class DisturbanceLink {
  const DisturbanceLink({required this.text, required this.url});

  final String text;
  final String url;
}

/// A traffic issue (Android: `Perturbations.Perturbation`).
class Disturbance {
  const Disturbance({
    required this.title,
    required this.description,
    required this.type,
    this.link,
    this.timestamp,
    this.links = const [],
  });

  final String title;
  final String description;
  final DisturbanceType type;
  final String? link;
  final DateTime? timestamp;
  final List<DisturbanceLink> links;

  factory Disturbance.fromJson(JsonMap json) {
    final rawLinks = json['descriptionLinks'];
    final parsedLinks = <DisturbanceLink>[
      if (rawLinks is Map<String, dynamic>)
        for (final entry in asList(rawLinks['descriptionLink']))
          if ((parseString(entry['link']) ?? '').isNotEmpty &&
              (parseString(entry['text']) ?? '').isNotEmpty)
            DisturbanceLink(
              text: parseString(entry['text'])!,
              url: parseString(entry['link'])!,
            ),
    ];
    return Disturbance(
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
      links: parsedLinks,
    );
  }

  /// Reads the `/disturbances/` response (Android: `bo.Perturbations`).
  static List<Disturbance> listFromResponse(JsonMap json) =>
      asList(json['disturbance']).map(Disturbance.fromJson).toList();
}
