import 'dart:async';
import 'dart:convert';

import 'package:betrains/models/station.dart';
import 'package:betrains/services/connection_query.dart';
import 'package:betrains/services/irail_api_service.dart';
import 'package:betrains/services/irail_exception.dart';
import 'package:betrains/services/irail_language.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers.dart';

void main() {
  final query = ConnectionQuery(
    from: const StationRef('Mons', id: 'BE.NMBS.008881000'),
    to: const StationRef('Tournai'),
    dateTime: DateTime(2026, 1, 5, 9, 7),
    timeSelection: TimeSelection.arrival,
    language: IrailLanguage.fr,
  );

  group('ConnectionQuery', () {
    test('formats date and time like PlannerFragment.buildSearchUrl', () {
      expect(query.dateParam, '050126');
      expect(query.timeParam, '0907');
    });

    test('builds every parameter', () {
      expect(query.toQueryParameters(), {
        'from': 'BE.NMBS.008881000',
        'to': 'Tournai',
        'date': '050126',
        'time': '0907',
        'timeSel': 'arrive',
        'lang': 'fr',
        'typeOfTransport': 'train',
        'fast': 'true',
        'alerts': 'true',
      });
    });

    test('TimeSelection round-trips its API value', () {
      expect(TimeSelection.fromApiValue('arrive'), TimeSelection.arrival);
      expect(TimeSelection.fromApiValue(null), TimeSelection.departure);
    });
  });

  group('IrailApiService', () {
    late List<http.Request> requests;

    IrailApiService serviceReturning(
      FutureOr<http.Response> Function(http.Request) handler, {
      DateTime Function()? clock,
    }) {
      requests = [];
      return IrailApiService(
        client: MockClient((r) async {
          requests.add(r);
          return handler(r);
        }),
        clock: clock,
      );
    }

    http.Response jsonResponse(String body, [int status = 200]) =>
        http.Response(
          body,
          status,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );

    test('searchConnections sends the query and parses the answer', () async {
      final api = serviceReturning(
        (_) => jsonResponse(fixture('conn_direct.json')),
      );
      final result = await api.searchConnections(query);

      expect(result.connections, hasLength(6));
      final uri = requests.single.url;
      expect(uri.host, 'api.irail.be');
      expect(uri.path, '/v1/connections/');
      expect(uri.queryParameters['format'], 'json');
      expect(uri.queryParameters['from'], 'BE.NMBS.008881000');
      expect(uri.queryParameters['timeSel'], 'arrive');
      expect(requests.single.headers['User-Agent'], contains('BeTrains'));
    });

    test('decodes UTF-8 bodies even without a charset header', () async {
      final api = serviceReturning(
        (_) => http.Response.bytes(
          utf8.encode(
            '{"station":"Liège-Guillemins","departures":{"number":"0","departure":[]}}',
          ),
          200,
        ),
      );
      final board = await api.getLiveboard(stationName: 'Liège-Guillemins');
      expect(board.station, 'Liège-Guillemins');
      expect(
        requests.single.url.queryParameters['station'],
        'Liège-Guillemins',
      );
    });

    test('getLiveboard prefers the station id', () async {
      final api = serviceReturning(
        (_) => jsonResponse(fixture('liveboard.json')),
      );
      await api.getLiveboard(
        stationId: 'BE.NMBS.008881000',
        stationName: 'Mons',
        dateTime: DateTime(2026, 12, 24, 18, 30),
      );
      final p = requests.single.url.queryParameters;
      expect(p['id'], 'BE.NMBS.008881000');
      expect(p.containsKey('station'), isFalse);
      expect(p['date'], '241226');
      expect(p['time'], '1830');
      expect(() => api.getLiveboard(), throwsArgumentError);
    });

    test(
      'getVehicle, getDisturbances and getStations hit the right endpoints',
      () async {
        final api = serviceReturning(
          (r) => jsonResponse(switch (r.url.path) {
            '/v1/vehicle/' => fixture('vehicle.json'),
            '/v1/disturbances/' => fixture('disturbances.json'),
            _ =>
              '{"station":[{"id":"BE.NMBS.1","name":"A","standardname":"A"}]}',
          }),
        );
        final v = await api.getVehicle(
          'BE.NMBS.IC3832',
          language: IrailLanguage.nl,
        );
        expect(v.stops, hasLength(25));
        expect(requests.last.url.queryParameters['id'], 'BE.NMBS.IC3832');
        expect(requests.last.url.queryParameters['lang'], 'nl');
        expect(await api.getDisturbances(), hasLength(17));
        expect(await api.getStations(), hasLength(1));
      },
    );

    test('maps an iRail JSON error to IrailHttpException', () async {
      final api = serviceReturning(
        (_) => jsonResponse(fixture('conn_error.json'), 404),
      );
      await expectLater(
        api.searchConnections(query),
        throwsA(
          isA<IrailHttpException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having(
                (e) => e.exceptionName,
                'exceptionName',
                'RequestedStopNotFoundException',
              )
              .having((e) => e.isStationNotFound, 'isStationNotFound', isTrue)
              .having((e) => e.message, 'message', contains('Nowhereville')),
        ),
      );
    });

    test(
      'maps an HTML error page to IrailHttpException with its title',
      () async {
        final api = serviceReturning(
          (_) => http.Response(
            '<html><head><title>502 Bad Gateway</title></head><body></body></html>',
            502,
          ),
        );
        await expectLater(
          api.searchConnections(query),
          throwsA(
            isA<IrailHttpException>()
                .having((e) => e.message, 'message', '502 Bad Gateway')
                .having((e) => e.isServerError, 'isServerError', isTrue),
          ),
        );
      },
    );

    test('maps invalid JSON to IrailFormatException', () async {
      final api = serviceReturning((_) => http.Response('not json', 200));
      await expectLater(
        api.searchConnections(query),
        throwsA(isA<IrailFormatException>()),
      );
      final api2 = serviceReturning((_) => http.Response('[1,2]', 200));
      await expectLater(
        api2.searchConnections(query),
        throwsA(isA<IrailFormatException>()),
      );
    });

    test('maps network failures to IrailNetworkException', () async {
      final api = serviceReturning(
        (_) => throw http.ClientException('Failed host lookup'),
      );
      await expectLater(
        api.searchConnections(query),
        throwsA(
          isA<IrailNetworkException>().having(
            (e) => e.isTimeout,
            'isTimeout',
            isFalse,
          ),
        ),
      );
    });

    test('maps a timeout to IrailNetworkException(isTimeout)', () async {
      final api = IrailApiService(
        client: MockClient((_) => Completer<http.Response>().future),
        timeout: const Duration(milliseconds: 10),
      );
      await expectLater(
        api.searchConnections(query),
        throwsA(
          isA<IrailNetworkException>().having(
            (e) => e.isTimeout,
            'isTimeout',
            isTrue,
          ),
        ),
      );
    });

    test(
      'caches compositions for one hour and clears them on a new search',
      () async {
        var now = DateTime(2026, 12, 12, 10);
        final api = serviceReturning(
          (r) => jsonResponse(
            r.url.path == '/v1/composition/'
                ? fixture('composition.json')
                : fixture('conn_direct.json'),
          ),
          clock: () => now,
        );
        final first = await api.getComposition('IC3832');
        expect(first!.units, hasLength(6));
        await api.getComposition('IC3832');
        expect(requests, hasLength(1), reason: 'served from the cache');

        now = now.add(const Duration(minutes: 61));
        await api.getComposition('IC3832');
        expect(requests, hasLength(2), reason: 'expired after one hour');

        await api.searchConnections(query);
        await api.getComposition('IC3832');
        expect(requests, hasLength(4), reason: 'a new search clears the cache');
      },
    );
  });
}
