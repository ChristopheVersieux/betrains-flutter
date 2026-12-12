import 'dart:ui';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'services/app_services.dart';
import 'services/favorites_service.dart';
import 'services/irail_api_service.dart';
import 'services/location_service.dart';
import 'services/planner_preferences.dart';
import 'services/station_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    try {
      await Firebase.initializeApp();
      await FirebaseCrashlytics.instance
          .setCrashlyticsCollectionEnabled(!kDebugMode);
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      await FirebaseAnalytics.instance.logAppOpen();
    } catch (_) {}
  }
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
