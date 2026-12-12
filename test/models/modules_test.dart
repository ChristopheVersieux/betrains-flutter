// Assertions of BeTrains-Flutter-Modules/test/irail_modules_test.dart, ported
// to the merged models and service.
import 'dart:convert';

import 'package:betrains/models/composition.dart';
import 'package:betrains/models/disturbance.dart';
import 'package:betrains/models/liveboard.dart';
import 'package:betrains/models/vehicle.dart';
import 'package:betrains/services/irail_api_service.dart';
import 'package:betrains/services/irail_language.dart';
import 'package:betrains/utils/formatters.dart';
import 'package:betrains/utils/geo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('Liveboard parses departures, delays, platform changes and photo', () {
    final board = Liveboard.fromJson({
      'station': 'Bruxelles-Central',
      'timestamp': '1700000000',
      'stationinfo': {
        'id': 'BE.NMBS.008813003',
        'name': 'Bruxelles-Central',
        'locationX': '4.356801',
        'locationY': '50.845658',
      },
      'departures': {
        'departure': [
          {
            'station': 'Gand-Saint-Pierre',
            'time': '1700000600',
            'delay': '300',
            'platform': '4',
            'platforminfo': {'name': '4', 'normal': '0'},
            'vehicle': 'BE.NMBS.IC532',
            'canceled': '0',
          },
          {
            'station': 'Anvers-Central',
            'time': '1700001200',
            'delay': '0',
            'platform': '1',
            'vehicle': 'BE.NMBS.IC2032',
            'canceled': '1',
          },
        ],
      },
    });

    expect(board.station, 'Bruxelles-Central');
    expect(
      board.stationInfo!.photoUrl,
      'https://res.cloudinary.com/dywgd02hq/image/upload/008813003.jpg',
    );
    expect(board.departures, hasLength(2));
    expect(board.departures[0].delay ~/ 60, 5);
    expect(board.departures[0].platformInfo!.normal, isFalse);
    expect(trainId(board.departures[0].vehicle), 'IC532');
    expect(board.departures[1].canceled, isTrue);
  });

  test('Vehicle and composition parse stops and cars', () {
    final vehicle = VehicleResponse.fromJson({
      'vehicle': 'BE.NMBS.IC532',
      'vehicleinfo': {'name': 'BE.NMBS.IC532'},
      'alerts': {
        'alert': [
          {'id': '1', 'header': 'Retard signalé', 'description': 'Travaux'},
        ],
      },
      'stops': {
        'stop': [
          {
            'station': 'Bruxelles-Midi',
            'time': '1700000000',
            'delay': '120',
            'left': '1',
            'canceled': '0',
            'platform': '12',
          },
          {
            'station': 'Bruxelles-Central',
            'time': '1700000300',
            'delay': '0',
            'left': '0',
            'canceled': '0',
            'platform': '3',
          },
        ],
      },
    });
    expect(formatTrainName(vehicle.id), 'IC 532');
    expect(vehicle.alerts, hasLength(1));
    expect(vehicle.stops[0].left, isTrue);
    expect(vehicle.stops[0].delayMinutes, 2);
    expect(vehicle.stops[1].left, isFalse);
    expect(vehicle.currentMaxDelayMinutes, 0);

    final composition = TrainComposition.fromResponse({
      'composition': {
        'segments': {
          'segment': [
            {
              'composition': {
                'units': {
                  'unit': [
                    {
                      'seatsFirstClass': '48',
                      'seatsSecondClass': '120',
                      'hasToilets': '1',
                      'hasBikeSection': '1',
                      'materialType': {'parent_type': 'M6', 'sub_type': 'BDx'},
                    },
                  ],
                },
              },
            },
          ],
        },
      },
    })!;
    final unit = composition.units.single;
    expect(unit.materialType.parentType, 'M6');
    expect(unit.materialType.subType, 'BDx');
    expect(unit.seatsFirstClass, 48);
    expect(unit.hasBikeSection, isTrue);
  });

  test('Disturbance distinguishes planned works', () {
    final list = Disturbance.listFromResponse({
      'disturbance': [
        {
          'id': '10',
          'title': 'Travaux week-end',
          'description': 'Bus',
          'link': 'https://www.belgiantrain.be',
          'timestamp': '1700000000',
          'type': 'planned',
        },
      ],
    });
    expect(list.single.type, DisturbanceType.works);
  });

  test('Haversine distance and walking time', () {
    // Bruxelles-Midi ↔ Bruxelles-Central ≈ 1.8 km.
    final meters = distanceMeters(50.845658, 4.356801, 50.835707, 4.336531);
    expect(meters, inInclusiveRange(1500, 2200));
    expect(formatDistance(meters), matches(RegExp(r'^1\.\d km$')));
    expect(formatDistance(850), '850 m');
    expect(walkingMinutes(meters), inInclusiveRange(18, 27));
    expect(walkingMinutes(10), 1);
    expect(walkingMinutes(6000), isNull);
  });

  test('getLiveboard sends the expected query and User-Agent', () async {
    late http.Request captured;
    final api = IrailApiService(
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'station': 'Namur',
            'departures': {'departure': []},
          }),
          200,
        );
      }),
    );
    final board = await api.getLiveboard(
      stationId: 'BE.NMBS.008863008',
      language: IrailLanguage.fr,
    );
    expect(board.station, 'Namur');
    expect(captured.url.path, '/v1/liveboard/');
    expect(captured.url.queryParameters['id'], 'BE.NMBS.008863008');
    expect(captured.url.queryParameters['alerts'], 'true');
    expect(captured.headers['User-Agent'], contains('BeTrains'));
  });

  test('UTC instants are sent in Belgian time', () async {
    late Uri captured;
    final api = IrailApiService(
      client: MockClient((r) async {
        captured = r.url;
        return http.Response('{"vehicle":"x","stops":{"stop":[]}}', 200);
      }),
    );
    // 23:30 UTC on 31 Dec = 00:30 on 1 Jan in Brussels.
    await api.getVehicle('IC1', dateTime: DateTime.utc(2026, 12, 31, 23, 30));
    expect(captured.queryParameters['date'], '010127');
    expect(captured.queryParameters['time'], '0030');
  });
}
