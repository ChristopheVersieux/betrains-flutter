import 'dart:async';

import 'package:betrains/models/station.dart';
import 'package:betrains/screens/planner/planner_controller.dart';
import 'package:betrains/services/connection_query.dart';
import 'package:betrains/services/irail_api_service.dart';
import 'package:betrains/services/irail_exception.dart';
import 'package:betrains/services/irail_language.dart';
import 'package:betrains/services/planner_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers.dart';

void main() {
  late List<Uri> requests;
  late InMemoryPlannerPreferences prefs;
  late FutureOr<http.Response> Function(http.Request) handler;
  final now = DateTime(2026, 12, 12, 11, 30);

  PlannerController build() => PlannerController(
    api: IrailApiService(
      client: MockClient((r) async {
        requests.add(r.url);
        return handler(r);
      }),
    ),
    preferences: prefs,
    clock: () => now,
  )..language = IrailLanguage.fr;

  setUp(() {
    requests = [];
    prefs = InMemoryPlannerPreferences();
    handler = (_) => http.Response(fixture('conn_direct.json'), 200);
  });

  test('init restores stations, time mode and cached results', () async {
    prefs
      ..from = const StationRef('Namur')
      ..timeSelection = TimeSelection.arrival;
    final c = build();
    await c.init();
    expect(c.initialized, isTrue);
    expect(c.from.name, 'Namur');
    expect(c.to, PlannerPreferences.defaultTo);
    expect(c.timeSelection, TimeSelection.arrival);
    expect(c.result, isNull);
    expect(c.dateTime, now);
  });

  test('search loads results, caches them and sends the right query', () async {
    final c = build();
    await c.init();
    var notified = 0;
    c.addListener(() => notified++);
    final future = c.search();
    expect(c.isLoading, isTrue);
    await future;
    expect(c.isLoading, isFalse);
    expect(c.error, isNull);
    expect(c.result!.connections, hasLength(6));
    expect(prefs.cached, same(c.result));
    expect(notified, greaterThanOrEqualTo(2));
    final p = requests.single.queryParameters;
    expect(p['from'], 'BE.NMBS.008881000');
    expect(p['to'], 'BE.NMBS.008885001');
    expect(p['date'], '121226');
    expect(p['time'], '1130');
    expect(p['lang'], 'fr');
    expect(p['timeSel'], 'depart');
  });

  test('swap exchanges and persists the stations', () async {
    final c = build();
    await c.init();
    c.swap();
    expect(c.from, PlannerPreferences.defaultTo);
    expect(c.to, PlannerPreferences.defaultFrom);
    expect(prefs.from, PlannerPreferences.defaultTo);
  });

  test('earlier / later move one hour and search', () async {
    final c = build();
    await c.init();
    await c.later();
    expect(c.dateTime, now.add(const Duration(hours: 1)));
    expect(requests.last.queryParameters['time'], '1230');
    await c.earlier();
    await c.earlier();
    expect(requests.last.queryParameters['time'], '1030');
    expect(requests, hasLength(3));
  });

  test('refuses identical stations without calling the API', () async {
    final c = build();
    await c.init();
    c.setTo(const StationRef('MONS'));
    await c.search();
    expect(c.sameStationError, isTrue);
    expect(requests, isEmpty);
    c.setTo(const StationRef('Tournai'));
    expect(c.sameStationError, isFalse);
  });

  test('keeps previous results and exposes the error on failure', () async {
    final c = build();
    await c.init();
    await c.search();
    final previous = c.result;
    handler = (_) => http.Response(fixture('conn_error.json'), 404);
    await c.search();
    expect(c.result, same(previous));
    expect(c.error, isA<IrailHttpException>());
    c.clearError();
    expect(c.error, isNull);
  });

  test('openRoute sets both stations, resets the time and searches', () async {
    final c = build();
    await c.init();
    c.setDateTime(DateTime(2027, 1, 1, 8));
    await c.openRoute(
      const StationRef('Namur', id: 'BE.NMBS.008863008'),
      const StationRef('Liège'),
    );
    expect(c.from.name, 'Namur');
    expect(c.dateTime, now);
    expect(requests.single.queryParameters['from'], 'BE.NMBS.008863008');
    expect(requests.single.queryParameters['to'], 'Liège');
  });

  test('only the latest of overlapping searches wins', () async {
    final slow = Completer<http.Response>();
    var call = 0;
    handler = (_) => ++call == 1
        ? slow.future
        : http.Response(fixture('conn_vias.json'), 200);
    final c = build();
    await c.init();
    final first = c.search();
    await c.search();
    expect(c.result!.connections.first.vias, isNotEmpty);
    slow.complete(http.Response(fixture('conn_direct.json'), 200));
    await first;
    expect(
      c.result!.connections.first.vias,
      isNotEmpty,
      reason: 'stale answer ignored',
    );
    expect(c.isLoading, isFalse);
  });
}
