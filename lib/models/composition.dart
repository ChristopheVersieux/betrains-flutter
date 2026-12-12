import 'json_utils.dart';

/// Rolling-stock type of a unit (Android: `bo.MaterialType`).
class MaterialType {
  const MaterialType({
    required this.parentType,
    required this.subType,
    required this.orientation,
  });

  /// e.g. `AM96M`, `I11`, `M6`.
  final String parentType;
  final String subType;

  /// `LEFT` or `RIGHT`.
  final String orientation;

  factory MaterialType.fromJson(JsonMap json) => MaterialType(
    parentType: parseString(json['parent_type']) ?? '',
    subType: parseString(json['sub_type']) ?? '',
    orientation: parseString(json['orientation']) ?? '',
  );
}

/// One carriage or locomotive of a train.
class CompositionUnit {
  const CompositionUnit({
    required this.materialType,
    this.seatsFirstClass = 0,
    this.seatsCoupeFirstClass = 0,
    this.standingPlacesFirstClass = 0,
    this.seatsSecondClass = 0,
    this.seatsCoupeSecondClass = 0,
    this.standingPlacesSecondClass = 0,
    this.hasToilets = false,
    this.hasFirstClassOutlets = false,
    this.hasSecondClassOutlets = false,
    this.hasHeating = false,
    this.hasAirco = false,
    this.hasSemiAutomaticInteriorDoors = false,
    this.canPassToNextUnit = false,
    this.hasBikeSection = false,
    this.hasPrmSection = false,
    this.hasPriorityPlaces = false,
    this.lengthInMeter = 0,
    this.materialNumber = '',
    this.materialSubTypeName = '',
    this.tractionType = '',
  });

  final MaterialType materialType;
  final int seatsFirstClass;
  final int seatsCoupeFirstClass;
  final int standingPlacesFirstClass;
  final int seatsSecondClass;
  final int seatsCoupeSecondClass;
  final int standingPlacesSecondClass;
  final bool hasToilets;
  final bool hasFirstClassOutlets;
  final bool hasSecondClassOutlets;
  final bool hasHeating;
  final bool hasAirco;
  final bool hasSemiAutomaticInteriorDoors;
  final bool canPassToNextUnit;
  final bool hasBikeSection;

  /// Section for people with reduced mobility.
  final bool hasPrmSection;
  final bool hasPriorityPlaces;
  final int lengthInMeter;
  final String materialNumber;
  final String materialSubTypeName;
  final String tractionType;

  bool get hasFirstClass => seatsFirstClass > 0;
  bool get hasOutlets => hasFirstClassOutlets || hasSecondClassOutlets;

  factory CompositionUnit.fromJson(JsonMap json) => CompositionUnit(
    materialType: MaterialType.fromJson(
      asMap(json['materialType']) ?? const {},
    ),
    seatsFirstClass: parseInt(json['seatsFirstClass']),
    seatsCoupeFirstClass: parseInt(json['seatsCoupeFirstClass']),
    standingPlacesFirstClass: parseInt(json['standingPlacesFirstClass']),
    seatsSecondClass: parseInt(json['seatsSecondClass']),
    seatsCoupeSecondClass: parseInt(json['seatsCoupeSecondClass']),
    standingPlacesSecondClass: parseInt(json['standingPlacesSecondClass']),
    hasToilets: parseBool(json['hasToilets']),
    hasFirstClassOutlets: parseBool(json['hasFirstClassOutlets']),
    hasSecondClassOutlets: parseBool(json['hasSecondClassOutlets']),
    hasHeating: parseBool(json['hasHeating']),
    hasAirco: parseBool(json['hasAirco']),
    hasSemiAutomaticInteriorDoors: parseBool(
      json['hasSemiAutomaticInteriorDoors'],
    ),
    canPassToNextUnit: parseBool(json['canPassToNextUnit']),
    hasBikeSection: parseBool(json['hasBikeSection']),
    hasPrmSection: parseBool(json['hasPrmSection']),
    hasPriorityPlaces: parseBool(json['hasPriorityPlaces']),
    lengthInMeter: parseInt(json['lengthInMeter']),
    materialNumber: parseString(json['materialNumber']) ?? '',
    materialSubTypeName: parseString(json['materialSubTypeName']) ?? '',
    tractionType: parseString(json['tractionType']) ?? '',
  );
}

/// Composition of a train (Android: `TrainComposition`). Like the Android
/// repository, only the first segment is kept.
class TrainComposition {
  const TrainComposition({required this.units});

  final List<CompositionUnit> units;

  int get firstClassUnits => units.where((u) => u.hasFirstClass).length;

  /// Returns null when the API has no composition for this train.
  static TrainComposition? fromResponse(JsonMap json) {
    final segments = wrappedList(
      asMap(json['composition'])?['segments'],
      'segment',
    );
    if (segments.isEmpty) return null;
    final composition = asMap(segments.first['composition']);
    if (composition == null) return null;
    final units = wrappedList(
      composition['units'],
      'unit',
    ).map(CompositionUnit.fromJson).toList();
    return units.isEmpty ? null : TrainComposition(units: units);
  }
}
