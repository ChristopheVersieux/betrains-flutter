import 'package:betrains/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('toBrusselsTime / formatClock', () {
    test('winter time is UTC+1', () {
      expect(formatClock(DateTime.utc(2026, 12, 12, 10, 47)), '11:47');
    });

    test('summer time is UTC+2', () {
      expect(formatClock(DateTime.utc(2026, 7, 1, 10, 0)), '12:00');
    });

    test('switches on the last Sunday of March and October at 01:00 UTC', () {
      // 2026: 29 March and 25 October.
      expect(formatClock(DateTime.utc(2026, 3, 29, 0, 59)), '01:59');
      expect(formatClock(DateTime.utc(2026, 3, 29, 1, 0)), '03:00');
      expect(formatClock(DateTime.utc(2026, 10, 25, 0, 59)), '02:59');
      expect(formatClock(DateTime.utc(2026, 10, 25, 1, 0)), '02:00');
    });

    test('does not depend on the device time zone', () {
      final instant = DateTime.fromMillisecondsSinceEpoch(1797072420 * 1000);
      expect(formatClock(instant), '11:47');
    });
  });

  test('formatDelay', () {
    expect(formatDelay(0), '');
    expect(formatDelay(60), '+1′');
    expect(formatDelay(330), '+5′');
  });

  test('formatDuration', () {
    expect(formatDuration(const Duration(seconds: 1680)), '28 min');
    expect(formatDuration(const Duration(seconds: 3720)), '1 h 02');
    expect(formatDuration(const Duration(hours: 2, minutes: 15)), '2 h 15');
  });

  test('train names', () {
    expect(trainId('BE.NMBS.IC2310'), 'IC2310');
    expect(formatTrainName('BE.NMBS.IC2310'), 'IC 2310');
    expect(formatTrainName('BE.NMBS.S11'), 'S 11');
    expect(formatTrainName(null), '');
  });

  test('stripHtml', () {
    expect(
      stripHtml('Service <b>réduit</b><br/>toute la journée &amp; demain'),
      'Service réduit\ntoute la journée & demain',
    );
  });
}
