import 'package:betrains/models/composition.dart';
import 'package:betrains/models/disturbance.dart';
import 'package:betrains/models/json_utils.dart';
import 'package:betrains/models/liveboard.dart';
import 'package:betrains/models/station.dart';
import 'package:betrains/models/vehicle.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  group('json_utils', () {
    test('parses iRail string scalars', () {
      expect(parseInt('300'), 300);
      expect(parseInt(12), 12);
      expect(parseInt(null), 0);
      expect(parseInt('abc', fallback: -1), -1);
      expect(parseDouble('50.45'), 50.45);
      expect(parseBool('1'), isTrue);
      expect(parseBool('0'), isFalse);
      expect(parseBool(true), isTrue);
      expect(parseBool(null), isFalse);
    });

    test('accepts a list or a single object', () {
      expect(
        asList([
          {'a': 1},
          {'a': 2},
        ]),
        hasLength(2),
      );
      expect(asList({'a': 1}), hasLength(1));
      expect(asList(null), isEmpty);
      expect(
        wrappedList({
          'number': '1',
          'x': {'a': 1},
        }, 'x'),
        hasLength(1),
      );
    });

    test('converts epoch seconds to UTC', () {
      expect(epochToDateTime('0'), DateTime.utc(1970));
      expect(epochToDateTime('1797072420').isUtc, isTrue);
    });
  });

  test('Vehicle (/vehicle/)', () {
    final v = VehicleResponse.fromJson(fixtureJson('vehicle.json'));
    expect(v.id, 'BE.NMBS.IC3832');
    expect(v.vehicleInfo?.shortName, 'IC 3832');
    expect(v.vehicleInfo?.hasPosition, isTrue);
    expect(v.stops, hasLength(25));
    expect(v.stops.first.station, 'Liers');
    expect(v.stops.last.station, 'Mouscron');
    expect(v.stops[10].delay, 300);
    expect(v.stops[10].delayMinutes, 5);
    expect(v.stops.first.left, isTrue);
    expect(v.stops.last.left, isFalse);
    expect(v.hasArrived, isFalse);
    // Only stops not yet left count, and those are all on time.
    expect(v.currentMaxDelayMinutes, 0);
  });

  test('VehicleStop unescapes HTML entities in names', () {
    final stop = VehicleStop.fromJson({
      'station': 'Ath &amp; Mons',
      'time': '0',
    });
    expect(stop.station, 'Ath & Mons');
  });

  test('Liveboard (/liveboard/)', () {
    final l = Liveboard.fromJson(fixtureJson('liveboard.json'));
    expect(l.station, 'Mons');
    expect(l.stationInfo?.id, 'BE.NMBS.008881000');
    expect(l.departures, hasLength(7));
    final d = l.departures.first;
    expect(d.station, 'Mouscron');
    expect(d.vehicle, 'BE.NMBS.IC3832');
    expect(d.platformInfo?.normal, isFalse);
  });

  test('Disturbances (/disturbances/)', () {
    final list = Disturbance.listFromResponse(fixtureJson('disturbances.json'));
    expect(list, hasLength(17));
    expect(list.first.title, 'Bruxelles-Midi - Nivelles');
    expect(list.first.type, DisturbanceType.works);
    expect(list.first.link, startsWith('https://'));
    expect(
      Disturbance.fromJson({'title': 'x'}).type,
      DisturbanceType.disruption,
    );
  });

  test('Composition (/composition/)', () {
    final c = TrainComposition.fromResponse(fixtureJson('composition.json'))!;
    expect(c.units, hasLength(6));
    expect(c.units.first.materialType.parentType, 'AM96M');
    expect(c.units.first.materialType.orientation, 'LEFT');
    expect(c.firstClassUnits, 2);
    expect(c.units.first.seatsSecondClass, 79);
    expect(c.units.first.hasToilets, isTrue);
    expect(TrainComposition.fromResponse({}), isNull);
  });

  group('Station (local list)', () {
    test('reads the bundled JSON', () {
      final fr = Station.listFromResponse(
        fixtureJsonFromAsset('stationsfr.json'),
      );
      final nl = Station.listFromResponse(
        fixtureJsonFromAsset('stationsnl.json'),
      );
      expect(fr, hasLength(nl.length));
      final gentFr = fr.firstWhere((s) => s.id == 'BE.NMBS.008892007');
      final gentNl = nl.firstWhere((s) => s.id == 'BE.NMBS.008892007');
      expect(gentFr.name, 'Gand-Saint-Pierre');
      expect(gentNl.name, 'Gent-Sint-Pieters');
      expect(gentFr.standardName, 'Gent-Sint-Pieters');
      expect(gentFr.latitude, closeTo(51.0359, 0.001));
    });

    test('StationRef prefers the id in queries', () {
      expect(
        const StationRef('Mons', id: 'BE.NMBS.008881000').queryValue,
        'BE.NMBS.008881000',
      );
      expect(const StationRef('Mons').queryValue, 'Mons');
      expect(
        const StationRef(
          'Bergen',
          id: 'X',
        ).sameAs(const StationRef('Mons', id: 'X')),
        isTrue,
      );
      expect(const StationRef('mons').sameAs(const StationRef('Mons')), isTrue);
    });
  });
}

JsonMap fixtureJsonFromAsset(String name) {
  // Assets are in assets/data/, not in test/fixtures/.
  return fixtureJson('../../assets/data/$name');
}
