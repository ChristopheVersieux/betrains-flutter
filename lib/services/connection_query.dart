import '../models/station.dart';
import 'irail_language.dart';

/// Whether [ConnectionQuery.dateTime] is a departure or an arrival time
/// (Android preference `Plannerdapref`: "1" = depart, "2" = arrive).
enum TimeSelection {
  departure('depart'),
  arrival('arrive');

  const TimeSelection(this.apiValue);
  final String apiValue;

  static TimeSelection fromApiValue(String? value) =>
      value == 'arrive' ? TimeSelection.arrival : TimeSelection.departure;
}

/// Parameters of a `/connections/` search
/// (Android: `PlannerFragment.buildSearchUrl`).
class ConnectionQuery {
  const ConnectionQuery({
    required this.from,
    required this.to,
    required this.dateTime,
    this.timeSelection = TimeSelection.departure,
    this.language = IrailLanguage.en,
  });

  final StationRef from;
  final StationRef to;

  /// Wall-clock time chosen by the user (device local time, as in the
  /// Android app).
  final DateTime dateTime;
  final TimeSelection timeSelection;
  final IrailLanguage language;

  /// `ddMMyy`, e.g. `121226`.
  String get dateParam =>
      '${_two(dateTime.day)}${_two(dateTime.month)}${_two(dateTime.year % 100)}';

  /// `HHmm`, e.g. `0905`.
  String get timeParam => '${_two(dateTime.hour)}${_two(dateTime.minute)}';

  Map<String, String> toQueryParameters() => {
    'from': from.queryValue,
    'to': to.queryValue,
    'date': dateParam,
    'time': timeParam,
    'timeSel': timeSelection.apiValue,
    'lang': language.code,
    'typeOfTransport': 'train',
    'fast': 'true',
    'alerts': 'true',
  };

  ConnectionQuery copyWith({
    StationRef? from,
    StationRef? to,
    DateTime? dateTime,
    TimeSelection? timeSelection,
    IrailLanguage? language,
  }) => ConnectionQuery(
    from: from ?? this.from,
    to: to ?? this.to,
    dateTime: dateTime ?? this.dateTime,
    timeSelection: timeSelection ?? this.timeSelection,
    language: language ?? this.language,
  );

  static String _two(int v) => v.toString().padLeft(2, '0');
}
