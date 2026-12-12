import 'dart:math' as math;

/// Haversine distance in metres.
double distanceMeters(double lat1, double lon1, double lat2, double lon2) {
  const earthRadius = 6371000.0;
  double rad(double deg) => deg * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLon / 2), 2);
  return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

/// Average walking speed, metres per minute (5 km/h), as in the Android
/// `StationLocationAdapter`.
const walkMetersPerMinute = 83.3;

/// Walking estimate in minutes (at least 1), or null beyond 5 km.
int? walkingMinutes(double meters) =>
    meters >= 5000 ? null : math.max(1, (meters / walkMetersPerMinute).round());

/// 850 → "850 m"; 1830 → "1.8 km".
String formatDistance(double meters) => meters < 1000
    ? '${meters.round()} m'
    : '${(meters / 1000).toStringAsFixed(1)} km';
