import 'package:betrains/app.dart';
import 'package:betrains/models/favorite_item.dart';
import 'package:betrains/models/station.dart';
import 'package:betrains/screens/station_board/station_board_screen.dart';
import 'package:betrains/screens/train_info/train_info_screen.dart';
import 'package:betrains/services/app_services.dart';
import 'package:betrains/services/favorites_service.dart';
import 'package:betrains/services/irail_api_service.dart';
import 'package:betrains/services/location_service.dart';
import 'package:betrains/services/planner_preferences.dart';
import 'package:betrains/services/station_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../helpers.dart';

class FakeLocation implements LocationService {
  FakeLocation({this.problem});
  final LocationProblem? problem;

  @override
  Future<LocationFix> currentPosition() async {
    if (problem != null) throw LocationException(problem!);
    // Next to Bruxelles-Central.
    return const LocationFix(
      latitude: 50.8455,
      longitude: 4.3570,
      accuracyMeters: 12,
    );
  }

  @override
  Future<void> openAppSettings() async {}
  @override
  Future<void> openLocationSettings() async {}
}

/// Fixtures read once, synchronously (no real I/O inside fake async zones).
final _fixtures = {
  '/v1/connections/': fixture('conn_vias.json'),
  '/v1/liveboard/': fixture('liveboard.json'),
  '/v1/vehicle/': fixture('vehicle.json'),
  '/v1/composition/': fixture('composition.json'),
  '/v1/disturbances/': fixture('disturbances.json'),
};

class Harness {
  Harness({LocationProblem? locationProblem}) {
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
      location: FakeLocation(problem: locationProblem),
      openUrl: (uri) async {
        opened.add(uri);
        return true;
      },
    );
  }

  final requests = <Uri>[];
  final opened = <Uri>[];
  final prefs = InMemoryPlannerPreferences();
  late final AppServices services;

  Widget app({Locale locale = const Locale('fr')}) =>
      BeTrainsApp(services: services, locale: locale);
}

Future<void> _openDrawerIfPresent(WidgetTester tester) async {
  final menu = find.byIcon(Icons.menu);
  if (menu.evaluate().isNotEmpty) {
    await tester.tap(menu.first);
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('planner: tips, search, results and expanded details', (
    tester,
  ) async {
    final h = Harness();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();

    expect(find.text('Itinéraire'), findsWidgets);
    expect(find.text('Mons'), findsOneWidget);
    expect(find.text('Tournai'), findsOneWidget);
    expect(
      find.text('Débuter avec BeTrains'),
      findsOneWidget,
      reason: 'tips first',
    );

    await tester.tap(find.byKey(const Key('searchFab')));
    await tester.pumpAndSettle();
    expect(h.requests.single.path, '/v1/connections/');
    expect(find.byKey(const ValueKey('connection_0')), findsOneWidget);
    expect(find.text('1 correspondance'), findsWidgets);
    expect(find.text('12:20'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('connection_0')));
    await tester.pumpAndSettle();
    expect(find.text('IC 3712'), findsWidgets);
    expect(find.textContaining('Correspondance · 21 min'), findsOneWidget);
  });

  testWidgets('planner: swap, then pick a station with the search field', (
    tester,
  ) async {
    final h = Harness();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('swapButton')));
    await tester.pumpAndSettle();
    expect(h.prefs.from.name, 'Tournai');

    await tester.tap(find.byKey(const Key('toRow')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('stationSearchField')),
      'gent sint',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gand-Saint-Pierre'));
    await tester.pumpAndSettle();
    expect(
      h.prefs.to,
      const StationRef('Gand-Saint-Pierre', id: 'BE.NMBS.008892007'),
    );
    expect(find.text('Gand-Saint-Pierre'), findsOneWidget);
  });

  testWidgets('planner → station board → train info', (tester) async {
    final h = Harness();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('searchFab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('connection_0')));
    await tester.pumpAndSettle();

    // Tap the train of the first leg.
    await tester.tap(find.byKey(const ValueKey('train_BE.NMBS.IC3712')));
    await tester.pumpAndSettle();
    expect(find.byType(TrainInfoScreen), findsOneWidget);
    expect(
      h.requests.any(
        (u) =>
            u.path == '/v1/vehicle/' &&
            u.queryParameters['id'] == 'BE.NMBS.IC3712',
      ),
      isTrue,
    );
    expect(find.text('Liers'), findsOneWidget);
    expect(find.text('Composition (6 voitures)'), findsOneWidget);
    expect(find.byType(SegmentedButton<int>), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);

    // Tap a stop → its station board.
    await tester.tap(find.text('Liers'));
    await tester.pumpAndSettle();
    expect(find.byType(StationBoardScreen), findsOneWidget);
    expect(find.text('Mouscron'), findsWidgets);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.byType(SegmentedButton<int>), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
  });

  testWidgets('station board: star adds a favourite', (tester) async {
    final h = Harness();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => const StationBoardScreen(
          stationId: 'BE.NMBS.008881000',
          stationName: 'Mons',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('favoriteButton')));
    await tester.pumpAndSettle();
    final favs = await h.services.favorites.loadAll();
    expect(favs.single.type, FavoriteType.station);
    expect(favs.single.secondary, 'BE.NMBS.008881000');
    expect(find.text('Ajoutée aux favoris'), findsOneWidget);
  });

  testWidgets('traffic tab lists disturbances and opens the official site', (
    tester,
  ) async {
    final h = Harness();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    expect(
      h.requests.where((u) => u.path == '/v1/disturbances/'),
      isEmpty,
      reason: 'not loaded before the tab is opened',
    );

    await _openDrawerIfPresent(tester);
    await tester.tap(find.text('Trafic'));
    await tester.pumpAndSettle();
    expect(find.text('Bruxelles-Midi - Nivelles'), findsOneWidget);
    expect(find.textContaining('Travaux ·'), findsWidgets);

    await tester.tap(find.text('Visiter le site'));
    await tester.pump();
    expect(h.opened.single.toString(), contains('belgiantrain.be/fr/'));
  });

  testWidgets('favourite trip opens the planner and searches it', (
    tester,
  ) async {
    final h = Harness();
    await h.services.favorites.add(
      FavoriteItem.route(
        const StationRef('Namur', id: 'BE.NMBS.008863008'),
        const StationRef('Liège-Guillemins', id: 'BE.NMBS.008841004'),
      ),
    );
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();

    await _openDrawerIfPresent(tester);
    await tester.tap(find.text('Favoris').last);
    await tester.pumpAndSettle();
    expect(find.text('Namur → Liège-Guillemins'), findsOneWidget);

    await tester.tap(find.text('Namur → Liège-Guillemins'));
    await tester.pumpAndSettle();
    final search = h.requests.lastWhere((u) => u.path == '/v1/connections/');
    expect(search.queryParameters['from'], 'BE.NMBS.008863008');
    expect(search.queryParameters['to'], 'BE.NMBS.008841004');
    expect(find.byKey(const ValueKey('connection_0')), findsOneWidget);
  });

  testWidgets('closest stations sorted by distance', (tester) async {
    final h = Harness();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    await _openDrawerIfPresent(tester);
    await tester.tap(find.text('A proximité'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('locateButton')));
    await tester.pumpAndSettle();
    expect(find.text('Précision ±12 m'), findsOneWidget);
    final first = tester.widget<ListTile>(find.byType(ListTile).first);
    expect((first.title! as Text).data, 'Bruxelles-Central');
  });

  testWidgets('closest stations explain a refused permission', (tester) async {
    final h = Harness(locationProblem: LocationProblem.permissionDeniedForever);
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();
    await _openDrawerIfPresent(tester);
    await tester.tap(find.text('A proximité'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('locateButton')));
    await tester.pumpAndSettle();
    expect(find.text('Permission de localisation refusée.'), findsOneWidget);
    expect(find.text("Ouvrir les réglages de l'app"), findsOneWidget);
  });

  testWidgets('navigation rail on wide screens, English and Dutch labels', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = Harness();
    await tester.pumpWidget(h.app(locale: const Locale('en')));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Route Planner'), findsWidgets);

    await tester.pumpWidget(h.app(locale: const Locale('nl')));
    await tester.pumpAndSettle();
    expect(find.text('Routeplanner'), findsWidgets);
    expect(
      find.text('Bergen'),
      findsNothing,
      reason: 'stored names are kept as chosen',
    );
  });

  testWidgets('hamburger drawer on phone screens opens Traffic tab', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final h = Harness();
    await tester.pumpWidget(h.app());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trafic'));
    await tester.pumpAndSettle();

    expect(find.text('Bruxelles-Midi - Nivelles'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('À propos'));
    await tester.pumpAndSettle();

    expect(find.text('Christophe Versieux'), findsOneWidget);
    expect(find.text('Sph1re'), findsOneWidget);
    expect(find.text('Cookicons'), findsOneWidget);
  });
}
