// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get appName => 'BeTrains';

  @override
  String get ok => 'Ok';

  @override
  String get cancel => 'Annuleren';

  @override
  String get loading => 'Laden…';

  @override
  String get refresh => 'Herladen';

  @override
  String get search => 'Zoek';

  @override
  String get station => 'Station';

  @override
  String get train => 'Trein';

  @override
  String get trip => 'Trip';

  @override
  String get checkConnection =>
      'Gelieve uw internetverbinding te controleren...';

  @override
  String get irailIssue => 'Problem with the server';

  @override
  String get irailIssueDetail =>
      'We have issues with the server, you can wait for us to fix it, or send more informations by email.\n\nWe are sorry for the inconvenience.';

  @override
  String get apiErrorTitle => 'Error from the server';

  @override
  String get searchNoResult => 'Excuses, er werden geen resultaten gevonden.';

  @override
  String get genericError => 'Er ging iets mis. Probeert u later even opnieuw?';

  @override
  String get actionChangeDateTime => 'Datum en tijd wijzigen';

  @override
  String get actionAddToFavorites => 'Toevoegen aan favorieten';

  @override
  String get stationPickerTitleBelgium => 'België';

  @override
  String get stationPickerTitleFavorite => 'Favorieten';

  @override
  String get stationPickerSearch => 'Zoek een station';

  @override
  String get issuesEmpty => 'Geen verkeershinder';

  @override
  String get plannerFrom => 'Van';

  @override
  String get plannerTo => 'Naar';

  @override
  String get plannerSwap => 'Stations omwisselen';

  @override
  String get plannerEarlier => 'Een uur vroeger';

  @override
  String get plannerLater => 'Een uur later';

  @override
  String get plannerDirect => 'Rechtstreeks';

  @override
  String plannerPlatform(String platform) {
    return 'Spoor $platform';
  }

  @override
  String plannerTransferTime(String duration) {
    return 'Overstap · $duration';
  }

  @override
  String trainDelay(int minutes) {
    return '$minutes′ vertraging';
  }

  @override
  String get trainOnTime => 'Op tijd';

  @override
  String get navPlanner => 'Routeplanner';

  @override
  String get navIssues => 'Verkeershinder';

  @override
  String get navStarred => 'Favorieten';

  @override
  String get navChat => 'Chat';

  @override
  String get navNotifications => 'Notificaties';

  @override
  String get navClosest => 'Dichtste station';

  @override
  String get navExtras => 'Extras';

  @override
  String get navCompensation => 'Compensaties';

  @override
  String get plannerTimeMode => 'Aankomst/Vertrek tijd.';

  @override
  String get introTipATitle => 'Om te beginnen';

  @override
  String get introTipA => 'Om onmiddellijk te starten, klik op \'zoeken\'';

  @override
  String get introTipBTitle => 'Stationskeuze';

  @override
  String get introTipB => 'Klik op de naam om het station te wijzigen';

  @override
  String get introTipCTitle => 'Datum- en uurwijziging';

  @override
  String get introTipC =>
      'Klik op de datum en de tijd in het bovenste deel van het scherm om deze te wijzigen .';

  @override
  String get remove => 'Verwijderen';

  @override
  String get favoritesEmpty =>
      'Je kan je favoriete treinen, stations en verbindingen hier toevoegen.\n\n* Voeg een favoriet station toe , door er lang op te klikken in de stationslijst. \n\n* Voeg een trein toe door op steer te klikken in de treinslijst of triplijst.';

  @override
  String get favoriteAdded => 'Toegevoegd aan favorieten';

  @override
  String get trafficOfficialTitle => 'Officiële Verkeersinfo';

  @override
  String get trafficOfficialMessage =>
      'Ga naar de officiële SNCB/NMBS website voor alle verkeersinfo.';

  @override
  String get trafficOfficialButton => 'Bezoek website';

  @override
  String get trafficTypeWorks => 'Werken';

  @override
  String get trafficTypeDisruption => 'Storing';

  @override
  String get trafficOpenLink => 'Openen';

  @override
  String closestAccuracy(String meters) {
    return 'Nauwkeurigheid ±$meters m';
  }

  @override
  String closestWalk(int walkMinutes) {
    return '≈ $walkMinutes min te voet';
  }

  @override
  String get closestWaitGps => 'Wachten op GPS fix.';

  @override
  String get closestOpenGps => 'Open GPS instellingen';

  @override
  String get stationDepartures => 'Vertrek';

  @override
  String plannerChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count overstappen',
      one: '$count overstap',
    );
    return '$_temp0';
  }

  @override
  String get navTraffic => 'Verkeer';

  @override
  String get navFavorites => 'Favorieten';

  @override
  String get removeFromFavorites => 'Verwijderen uit favorieten';

  @override
  String get favoriteRemoved => 'Verwijderd uit favorieten';

  @override
  String get stationNoDepartures => 'Geen vertrekken gevonden.';

  @override
  String get trainAlerts => 'Hinder op deze trein';

  @override
  String trainComposition(int count) {
    return 'Samenstelling ($count rijtuigen)';
  }

  @override
  String get firstClassShort => '1e';

  @override
  String get closestLocationOff => 'Locatie staat uit op dit toestel.';

  @override
  String get closestPermissionDenied => 'Locatietoestemming geweigerd.';

  @override
  String get closestOpenAppSettings => 'App-instellingen openen';

  @override
  String get stationBoardFallbackTitle => 'Stationsinfo';

  @override
  String openStationBoard(String station) {
    return 'Vertrekken uit $station';
  }

  @override
  String openTrainInfo(String train) {
    return 'Trein $train';
  }

  @override
  String get plannerDeparture => 'Vertrek';

  @override
  String get plannerArrival => 'Aankomst';

  @override
  String get plannerNow => 'Nu';

  @override
  String get plannerCancelled => 'Afgeschaft';

  @override
  String get retry => 'Opnieuw';

  @override
  String get comingSoonTitle => 'Binnenkort';

  @override
  String get comingSoon =>
      'Dit onderdeel is nog niet naar de nieuwe app gemigreerd.';

  @override
  String get plannerNoConnection =>
      'Geen verbinding gevonden voor deze zoekopdracht.';

  @override
  String get plannerAlerts => 'Meldingen op deze route';

  @override
  String get plannerSameStation =>
      'Vertrek- en aankomststation zijn hetzelfde.';

  @override
  String get plannerWalk => 'Te voet';

  @override
  String plannerTowards(String direction) {
    return 'richting $direction';
  }

  @override
  String stationPickerEmpty(String query) {
    return 'Geen station gevonden voor „$query”.';
  }

  @override
  String get navAbout => 'Over';
}
