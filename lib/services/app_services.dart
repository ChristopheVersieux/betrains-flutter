import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import 'favorites_service.dart';
import 'irail_api_service.dart';
import 'irail_language.dart';
import 'location_service.dart';
import 'planner_preferences.dart';
import 'station_repository.dart';

/// Opens a URL outside the app (injectable for tests).
typedef UrlOpener = Future<bool> Function(Uri uri);

Future<bool> openExternalUrl(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// The app's long-lived services.
class AppServices {
  AppServices({
    required this.api,
    required this.stations,
    required this.plannerPreferences,
    required this.favorites,
    required this.location,
    this.openUrl = openExternalUrl,
  });

  final IrailApiService api;
  final StationRepository stations;
  final PlannerPreferences plannerPreferences;
  final FavoritesService favorites;
  final LocationService location;
  final UrlOpener openUrl;
}

/// Makes [AppServices] available to every screen, including pushed routes.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this context');
    return scope!.services;
  }

  /// iRail language matching the current app locale.
  static IrailLanguage languageOf(BuildContext context) =>
      IrailLanguage.fromLanguageCode(
        Localizations.localeOf(context).languageCode,
      );

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
