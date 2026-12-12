import 'package:flutter/material.dart';

import 'app.dart';
import 'services/app_services.dart';
import 'services/favorites_service.dart';
import 'services/irail_api_service.dart';
import 'services/location_service.dart';
import 'services/planner_preferences.dart';
import 'services/station_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    BeTrainsApp(
      services: AppServices(
        api: IrailApiService(),
        stations: StationRepository(),
        plannerPreferences: SharedPrefsPlannerPreferences(),
        favorites: FavoritesService(),
        location: const GeolocatorLocationService(),
      ),
    ),
  );
}
