import 'package:betrains/models/common.dart';
import 'package:betrains/models/connection.dart';
import 'package:betrains/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  group('Captured /connections/ – direct trains (Mons → Tournai)', () {
    late ConnectionsResponse response;
    setUp(
      () => response = ConnectionsResponse.fromJson(
        fixtureJson('conn_direct.json'),
      ),
    );

    test('reads every connection', () {
      expect(response.version, '1.4');
      expect(response.connections, hasLength(6));
      expect(response.source, isNotNull);
    });

    test('reads the first connection', () {
      final c = response.connections.first;
      expect(c.departure.station, 'Mons');
      expect(c.arrival.station, 'Tournai');
      expect(formatClock(c.departure.time), '11:47');
      expect(formatClock(c.arrival.time), '12:30');
      expect(c.duration, const Duration(seconds: 2580));
      expect(c.departure.vehicle, 'BE.NMBS.IC3832');
      expect(c.departure.vehicleInfo?.shortName, 'IC 3832');
      expect(c.departure.stationInfo?.id, 'BE.NMBS.008881000');
      expect(c.departure.occupancy, Occupancy.low);
      expect(c.isDirect, isTrue);
      expect(c.changes, 0);
      expect(c.isCanceled, isFalse);
      expect(c.legs, hasLength(1));
    });

    test('detects a platform change (platforminfo.normal == "0")', () {
      final first = response.connections[0].departure;
      expect(first.platform, '4');
      expect(first.hasPlatform, isTrue);
      expect(first.platformChanged, isTrue);
      expect(response.connections[1].departure.platformChanged, isFalse);
    });

    test('has no shared alerts', () {
      expect(response.commonAlerts, isEmpty);
    });
  });

  group(
    'Captured /connections/ – with a transfer (Mons → Gent-Sint-Pieters)',
    () {
      late Connection c;
      setUp(
        () =>
            c = ConnectionsResponse.fromJson(fixtureJson('conn_vias.json'))
                .connections
                .first,
      );

      test('reads the via', () {
        expect(c.changes, 1);
        expect(c.isDirect, isFalse);
        final via = c.vias.single;
        expect(via.station, 'Bruxelles-Midi');
        expect(via.stationInfo?.standardName, 'Brussel-Zuid/Bruxelles-Midi');
        expect(via.arrival.vehicle, 'BE.NMBS.IC3712');
        expect(via.departure.vehicle, 'BE.NMBS.IC1534');
        expect(via.departure.direction, 'Gand-Saint-Pierre');
        expect(via.arrival.delay, 60);
      });

      test('computes the transfer time like Via.getTimeBetween()', () {
        final via = c.vias.single;
        // Scheduled: 22 min; with the 1 min arrival delay: 21 min (= iRail timebetween).
        expect(via.timeBetween, const Duration(minutes: 22));
        expect(via.realTimeBetween, const Duration(minutes: 21));
        expect(via.isAtRisk, isFalse);
      });

      test('splits the journey into legs', () {
        final legs = c.legs;
        expect(legs, hasLength(2));
        expect(legs[0].from.station, 'Mons');
        expect(legs[0].to.station, 'Bruxelles-Midi');
        expect(legs[0].vehicle, 'BE.NMBS.IC3712');
        expect(legs[1].from.station, 'Bruxelles-Midi');
        expect(legs[1].to.station, 'Gand-Saint-Pierre');
        expect(legs[1].vehicle, 'BE.NMBS.IC1534');
        final total =
            legs.fold(Duration.zero, (d, l) => d + l.duration) +
            c.vias.single.timeBetween;
        expect(total, c.duration);
      });
    },
  );

  group('Synthetic /connections/', () {
    late ConnectionsResponse response;
    setUp(
      () => response = ConnectionsResponse.fromJson(syntheticConnections()),
    );

    test('reads delays, unknown platform, occupancy and cancellation', () {
      final a = response.connections[0];
      expect(a.departure.delay, 300);
      expect(a.departure.isDelayed, isTrue);
      expect(
        a.departure.realTime,
        a.departure.time.add(const Duration(minutes: 5)),
      );
      expect(a.arrival.hasPlatform, isFalse, reason: '"?" means unknown');
      expect(a.occupancy, Occupancy.high);
      expect(a.isCanceled, isFalse);
      expect(response.connections[1].isCanceled, isTrue);
    });

    test('flags a transfer made impossible by a delay', () {
      final via = response.connections[0].vias.single;
      expect(via.timeBetween, const Duration(minutes: 3));
      expect(via.realTimeBetween, const Duration(minutes: -2));
      expect(via.isAtRisk, isTrue);
    });

    test('accepts a single alert object instead of a list', () {
      expect(response.connections[1].alerts.single.header, 'Grève');
    });

    test(
      'keeps only the alerts present on every connection (checkSingleAlert)',
      () {
        expect(response.commonAlerts.map((a) => a.header), ['Grève']);
        expect(
          response.ownAlerts(response.connections[0]).map((a) => a.header),
          ['Travaux à Ath'],
        );
        expect(response.ownAlerts(response.connections[1]), isEmpty);
      },
    );

    test('tolerates missing fields', () {
      final c = Connection.fromJson({'departure': {}, 'arrival': {}});
      expect(c.duration, Duration.zero);
      expect(c.vias, isEmpty);
      expect(c.alerts, isEmpty);
      expect(c.departure.platform, '');
      expect(c.departure.occupancy, Occupancy.unknown);
      expect(ConnectionsResponse.fromJson({}).connections, isEmpty);
    });
  });
}
