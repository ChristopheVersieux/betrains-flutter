/// Display helpers (Android: `Utils.formatDate`, `ConnectionAdapter.format*`).
library;

/// Converts an instant to Belgian wall-clock time (Europe/Brussels),
/// independently of the device time zone, like the Android app's
/// `TimeZone.getTimeZone("Europe/Brussels")`.
///
/// The returned value is a UTC [DateTime] whose fields read as Brussels
/// local time. EU rule: summer time from the last Sunday of March 01:00 UTC
/// to the last Sunday of October 01:00 UTC.
DateTime toBrusselsTime(DateTime instant) {
  final utc = instant.toUtc();
  final dstStart = DateTime.utc(utc.year, 3, _lastSunday(utc.year, 3), 1);
  final dstEnd = DateTime.utc(utc.year, 10, _lastSunday(utc.year, 10), 1);
  final summer = !utc.isBefore(dstStart) && utc.isBefore(dstEnd);
  return utc.add(Duration(hours: summer ? 2 : 1));
}

int _lastSunday(int year, int month) {
  final lastDay = DateTime.utc(year, month + 1, 0);
  return lastDay.day - (lastDay.weekday % 7);
}

String _two(int v) => v.toString().padLeft(2, '0');

/// Instant → "HH:mm" in Brussels time.
String formatClock(DateTime instant) {
  final b = toBrusselsTime(instant);
  return '${_two(b.hour)}:${_two(b.minute)}';
}

/// Delay in seconds → "" (on time) or "+5′".
String formatDelay(int delaySeconds) =>
    delaySeconds == 0 ? '' : '+${(delaySeconds ~/ 60).abs()}′';

/// 1680 s → "28 min"; 3720 s → "1 h 02".
String formatDuration(Duration duration) {
  final minutes = duration.inMinutes.abs();
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return h == 0 ? '$m min' : '$h h ${_two(m)}';
}

/// "BE.NMBS.IC2310" → "IC2310" (Android: `Utils.getTrainId`).
String trainId(String vehicle) {
  final parts = vehicle.split('.');
  return parts.last;
}

/// "BE.NMBS.IC2310" → "IC 2310".
String formatTrainName(String? vehicle) {
  if (vehicle == null || vehicle.isEmpty) return '';
  return trainId(
    vehicle,
  ).replaceFirstMapped(RegExp(r'^([A-Za-z]+)(\d)'), (m) => '${m[1]} ${m[2]}');
}

/// Minimal HTML → text for iRail alerts (`<br>`, `<p>`, tags, entities).
String stripHtml(String html) => html
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'</p>|</h\d>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'<[^>]+>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#039;', "'")
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();
