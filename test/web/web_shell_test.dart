import 'package:betrains/app.dart';
import 'package:betrains/models/connection.dart';
import 'package:betrains/screens/train_info/train_info_screen.dart';
import 'package:betrains/services/app_services.dart';
import 'package:betrains/services/favorites_service.dart';
import 'package:betrains/services/irail_api_service.dart';
import 'package:betrains/services/location_service.dart';
import 'package:betrains/services/planner_preferences.dart';
import 'package:betrains/services/station_repository.dart';
import 'package:betrains/web/journey_timeline.dart';
import 'package:betrains/web/web_shell.dart';
import 'package:betrains/screens/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../helpers.dart';

class _NoLocation implements LocationService {
  @override
  Future<LocationFix> currentPosition() async =>
      throw const LocationException(LocationProblem.serviceDisabled);
  @override
  Future<void> openAppSettings() async {}
  @override
  Future<void> openLocationSettings() async {}
}

final _fixtures = {
  '/v1/connections/': fixture('conn_vias.json'),
  '/v1/liveboard/': fixture('liveboard.json'),
  '/v1/vehicle/': fixture('vehicle.json'),
  '/v1/composition/': fixture('composition.json'),
  '/v1/disturbances/': fixture('disturbances.json'),
};

class _Web {
  _Web() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    services = AppServices(
      api: IrailApiService(
        client: MockClient((r) async {
          requests.add(r.url);
          final body = _fixtures[r.url.path];
          return body == null
              ? http.Response('{}', 404)
              : http.Response(body, 200);
        }),
      ),
      stations: StationRepository(bundle: DiskAssetBundle()),
      plannerPreferences: prefs,
      favorites: FavoritesService(),
      location: _NoLocation(),
      openUrl: (_) async => true,
    );
  }

  final requests = <Uri>[];
  final prefs = InMemoryPlannerPreferences();
  late final AppServices services;

  Widget app() =>
      BeTrainsApp(services: services, locale: const Locale('fr'), web: true);
}

Future<void> _wide(
  WidgetTester tester, [
  Size size = const Size(1440, 900),
]) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('TimelineWindow', () {
    test('collapses empty hours into a break', () {
      final list = ConnectionsResponse.fromJson(fixtureJson('conn_vias.json'))
          .connections;
      final w = TimelineWindow.of(list);
      for (final g in w.gaps) {
        for (final c in list) {
          // No journey runs inside a break.
          expect(
            c.departure.time.isAfter(g.from) && c.departure.time.isBefore(g.to),
            isFalse,
          );
        }
        expect(
          w.ticks().any((t) => t.isAfter(g.from) && t.isBefore(g.to)),
          isFalse,
        );
      }
    });

    final list = ConnectionsResponse.fromJson(fixtureJson('conn_vias.json'))
        .connections;

    test('covers every journey, on whole hours', () {
      final w = TimelineWindow.of(list);
      expect(w.start.minute, 0);
      expect(w.end.minute, 0);
      for (final c in list) {
        expect(c.departure.time.isBefore(w.start), isFalse);
        expect(c.arrival.realTime.isAfter(w.end), isFalse);
      }
      expect(w.fraction(w.start), 0);
      expect(w.fraction(w.end), 1);
      expect(w.ticks().first, w.start);
    });
  });

  testWidgets(
    'wide browser window uses the web layout, narrow the mobile one',
    (tester) async {
      await _wide(tester);
      final h = _Web();
      await tester.pumpWidget(h.app());
      await tester.pumpAndSettle();
      expect(find.byType(WebShell), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);

      await _wide(tester, const Size(800, 900));
      await tester.pumpAndSettle();
      expect(find.byType(AppShell), findsOneWidget);
    },
  );

  testWidgets(
    'web planner: search, compare on the timeline, detail, train panel',
    (tester) async {
      await _wide(tester);
      final h = _Web();
      await tester.pumpWidget(h.app());
      await tester.pumpAndSettle();

      // The route is the header.
      expect(find.text('Mons'), findsOneWidget);
      expect(find.text('Tournai'), findsOneWidget);

      await tester.tap(find.byKey(const Key('webSearch')));
      await tester.pumpAndSettle();
      expect(h.requests.single.path, '/v1/connections/');
      expect(find.byType(JourneyTimeline), findsOneWidget);
      for (var i = 0; i < 6; i++) {
        expect(find.byKey(ValueKey('journey_$i')), findsOneWidget);
      }
      // Detail of a journey: transfer at Bruxelles-Midi.
      expect(find.textContaining('Correspondance · 2'), findsOneWidget);
      expect(find.text('Bruxelles-Midi'), findsWidgets);

      // Pick another journey on the timeline.
      await tester.tap(find.byKey(const ValueKey('journey_3')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('detail_3')), findsOneWidget);

      // A train opens in the side panel; closing it returns to the planner.
      await tester.tap(
        find
            .byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith('detailTrain_'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(TrainInfoScreen), findsOneWidget);
      expect(h.requests.any((u) => u.path == '/v1/vehicle/'), isTrue);
      await tester.tap(find.byKey(const Key('closePanel')));
      await tester.pumpAndSettle();
      expect(find.byType(TrainInfoScreen), findsNothing);
    },
  );

  testWidgets('web planner: station popup, swap, later', (tester) async {
    await _wide(tester);
    final h = _Web();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('webTo')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('webStationSearch')),
      'gent sint',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gand-Saint-Pierre').last);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(h.prefs.to.id, 'BE.NMBS.008892007');

    await tester.tap(find.byKey(const Key('webSwap')));
    await tester.pumpAndSettle();
    expect(h.prefs.from.id, 'BE.NMBS.008892007');
    expect(h.prefs.to.name, 'Mons');

    await tester.tap(find.byKey(const Key('webSearch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('webLater')));
    await tester.pumpAndSettle();
    // Choosing a station and swapping search right away.
    expect(h.requests.where((u) => u.path == '/v1/connections/'), hasLength(4));
    expect(h.requests.last.queryParameters['from'], 'BE.NMBS.008892007');
  });

  testWidgets('web sections reuse the mobile screens in a reading column', (
    tester,
  ) async {
    await _wide(tester);
    final h = _Web();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('webNav_${WebShell.traffic}')));
    await tester.pumpAndSettle();
    // Traffic issues: cards in a grid, filterable.
    expect(find.text('Bruxelles-Midi - Nivelles'), findsOneWidget);
    await tester.tap(find.byKey(const Key('webTrafficWorks')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('webTrafficAll')));
    await tester.pumpAndSettle();
    expect(find.text('Bruxelles-Midi - Nivelles'), findsOneWidget);
  });

  testWidgets('web planner: departure/arrival and time search at once', (
    tester,
  ) async {
    await _wide(tester);
    final h = _Web();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('webMode_arrival')));
    await tester.pumpAndSettle();
    expect(h.requests.last.queryParameters['timeSel'], 'arrive');
    expect(find.byKey(const Key('webDate')), findsOneWidget);
    expect(find.byKey(const Key('webTime')), findsOneWidget);

    // Date and time steppers (+1 day / -1 day, +15 min / -15 min).
    final initialDate = h.requests.last.queryParameters['date']!;
    final initialTime = h.requests.last.queryParameters['time']!;

    await tester.tap(find.byKey(const Key('webDateNext')));
    await tester.pumpAndSettle();
    final nextDate = h.requests.last.queryParameters['date']!;
    expect(nextDate, isNot(initialDate));

    await tester.tap(find.byKey(const Key('webDatePrev')));
    await tester.pumpAndSettle();
    expect(h.requests.last.queryParameters['date'], initialDate);

    await tester.tap(find.byKey(const Key('webTimeNext')));
    await tester.pumpAndSettle();
    final nextTime = h.requests.last.queryParameters['time']!;
    expect(nextTime, isNot(initialTime));

    await tester.tap(find.byKey(const Key('webTimePrev')));
    await tester.pumpAndSettle();
    expect(h.requests.last.queryParameters['time'], initialTime);
  });

  testWidgets('web top bar language pill switches and persists locale', (
    tester,
  ) async {
    await _wide(tester);
    final h = _Web();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('webLang_fr')), findsOneWidget);
    expect(find.byKey(const Key('webLang_en')), findsOneWidget);
    expect(find.byKey(const Key('webLang_nl')), findsOneWidget);

    await tester.tap(find.byKey(const Key('webLang_nl')));
    await tester.pumpAndSettle();
    expect(find.text('Zoek'), findsOneWidget);
    expect(await SharedPreferencesAsync().getString('app_locale'), 'nl');
  });
}
