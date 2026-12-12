/// Lenient readers for iRail JSON.
///
/// iRail sends almost every scalar as a string ("0", "1797072420", "3.94"),
/// sometimes as a number, and omits fields freely. Gson coerced these
/// silently in the Android app; these helpers do the same explicitly.
library;

typedef JsonMap = Map<String, dynamic>;

int parseInt(Object? value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim()) ?? fallback;
}

double parseDouble(Object? value, {double fallback = 0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim()) ?? fallback;
}

/// iRail booleans are "0"/"1" (also accepts true/false and numbers).
bool parseBool(Object? value) {
  if (value == null) return false;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final s = value.toString().trim().toLowerCase();
  return s == '1' || s == 'true';
}

String? parseString(Object? value) {
  if (value == null) return null;
  final s = value.toString();
  return s;
}

JsonMap? asMap(Object? value) =>
    value is Map ? value.cast<String, dynamic>() : null;

/// Reads an iRail list wrapper such as `{"number": "2", "via": [...]}`.
///
/// iRail occasionally sends a single object instead of a one-item list,
/// so both shapes are accepted.
List<JsonMap> asList(Object? value) {
  if (value is List) {
    return value
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }
  if (value is Map) return [value.cast<String, dynamic>()];
  return const [];
}

/// `{"number": .., "<key>": [...]}` → the list under [key].
List<JsonMap> wrappedList(Object? wrapper, String key) =>
    asList(asMap(wrapper)?[key]);

/// Unix seconds (as sent by iRail) → UTC [DateTime].
DateTime epochToDateTime(Object? seconds) =>
    DateTime.fromMillisecondsSinceEpoch(parseInt(seconds) * 1000, isUtc: true);
