import 'package:betrains/models/connection.dart';
import 'package:betrains/models/favorite_item.dart';
import 'package:betrains/models/station.dart';
import 'package:betrains/services/connection_query.dart';
import 'package:betrains/services/favorites_service.dart';
import 'package:betrains/services/planner_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../helpers.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('FavoritesService (module test, ported)', () {
    test('adds, deduplicates and removes favourites', () async {
      final service = FavoritesService();
      var notifications = 0;
      service.addListener(() => notifications++);

      final station = FavoriteItem.station(
        const StationRef('Namur', id: 'BE.NMBS.008863008'),
      );
      const route = FavoriteItem(
        name: 'Namur',
        secondary: 'Bruxelles-Central',
        type: FavoriteType.route,
      );

      await service.add(station);
      await service.add(station);
      await service.add(route);
      expect(await service.loadAll(), hasLength(2));
      expect(notifications, 2);

      await service.remove(station);
      final items = await service.loadAll();
      expect(items.single.type, FavoriteType.route);
      expect(service.items, items);
    });

    test('toggle adds then removes', () async {
      final service = FavoritesService();
      final train = FavoriteItem.train('BE.NMBS.IC532');
      expect(await service.toggle(train), isTrue);
      expect(await service.contains(train), isTrue);
      expect(await service.toggle(train), isFalse);
      expect(await service.contains(train), isFalse);
    });

    test(
      'route favourites keep station ids and read the module format',
      () async {
        final route = FavoriteItem.route(
          const StationRef('Mons', id: 'BE.NMBS.008881000'),
          const StationRef('Tournai', id: 'BE.NMBS.008885001'),
        );
        final back = FavoriteItem.fromJson(route.toJson());
        expect(back.routeFrom.queryValue, 'BE.NMBS.008881000');
        expect(back.routeTo.name, 'Tournai');
        // Module JSON (no ids, type as string) still reads.
        final legacy = FavoriteItem.fromJson({
          'name': 'A',
          'secondary': 'B',
          'type': '3',
        });
        expect(legacy.type, FavoriteType.route);
        expect(legacy.routeFrom.id, isNull);
      },
    );

    test('ignores corrupt storage', () async {
      await SharedPreferencesAsync().setString(
        FavoritesService.storageKey,
        '{oops',
      );
      expect(await FavoritesService().loadAll(), isEmpty);
    });
  });

  group('SharedPrefsPlannerPreferences', () {
    test('defaults to Mons → Tournai, departure', () async {
      final prefs = SharedPrefsPlannerPreferences();
      expect(await prefs.readFrom(), PlannerPreferences.defaultFrom);
      expect(await prefs.readTo(), PlannerPreferences.defaultTo);
      expect(await prefs.readTimeSelection(), TimeSelection.departure);
      expect(await prefs.readCachedConnections(), isNull);
    });

    test('round-trips stations, time mode and cached results', () async {
      final prefs = SharedPrefsPlannerPreferences();
      await prefs.writeStations(
        const StationRef('Namur', id: 'BE.NMBS.008863008'),
        const StationRef('Liège'),
      );
      await prefs.writeTimeSelection(TimeSelection.arrival);
      await prefs.writeCachedConnections(
        ConnectionsResponse.fromJson(fixtureJson('conn_vias.json')),
      );

      final again = SharedPrefsPlannerPreferences();
      expect(
        await again.readFrom(),
        const StationRef('Namur', id: 'BE.NMBS.008863008'),
      );
      expect(await again.readTo(), const StationRef('Liège'));
      expect(await again.readTimeSelection(), TimeSelection.arrival);
      final cached = await again.readCachedConnections();
      expect(cached!.connections, hasLength(6));
      expect(cached.connections.first.vias.single.station, 'Bruxelles-Midi');
    });
  });
}
