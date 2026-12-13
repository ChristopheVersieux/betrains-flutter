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
  String get navNotifications => 'Meldingen';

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

  @override
  String get navMessages => 'Berichten';

  @override
  String get actionCancel => 'Annuleren';

  @override
  String get actionSave => 'Opslaan';

  @override
  String get chatProfileTitle => 'Chatprofiel';

  @override
  String get chatSignOutGoogle => 'Afmelden bij Google';

  @override
  String get chatSignInGoogle => 'Aanmelden met Google';

  @override
  String get chatNickname => 'Bijnaam';

  @override
  String get chatNicknameHint => 'Je bijnaam';

  @override
  String get chatAllMessages => 'Alle berichten';

  @override
  String get chatEmpty => 'Nog geen berichten.';

  @override
  String get chatMessageHint => 'Je bericht...';

  @override
  String get stationChatUnavailable =>
      'Stations-ID niet beschikbaar voor chat.';

  @override
  String trainNotifActiveTitle(String train) {
    return 'Live volgen · $train';
  }

  @override
  String trainNotifTitle(String train) {
    return 'Treinmelding · $train';
  }

  @override
  String get trainNotifActiveDesc =>
      'De melding wordt elke 2 minuten automatisch bijgewerkt met vertragingen en volgende haltes.';

  @override
  String get trainNotifInactiveDesc =>
      'Schakel een livemelding in om de volgende haltes, perrons en vertragingen van deze trein te volgen.';

  @override
  String trainNotifStarted(String train) {
    return 'Volgen ingeschakeld voor $train';
  }

  @override
  String get trainNotifStopped => 'Volgen uitgeschakeld';

  @override
  String get trainLoading => 'Trein laden...';

  @override
  String get trainNotifStop => 'Melding stoppen';

  @override
  String get trainNotifStart => 'Melding inschakelen';

  @override
  String get trainArrived => 'Deze trein is aangekomen op zijn bestemming.';

  @override
  String get trainUpcomingStops => 'Volgende gevolgde haltes';

  @override
  String unitFirstClassSeats(int count) {
    return '1e klas: $count zitplaatsen';
  }

  @override
  String unitFirstClassCoupe(int count) {
    return '1e coupé: $count';
  }

  @override
  String unitFirstClassStanding(int count) {
    return '1e staanplaatsen: $count';
  }

  @override
  String unitSecondClassSeats(int count) {
    return '2e klas: $count zitplaatsen';
  }

  @override
  String unitSecondClassCoupe(int count) {
    return '2e coupé: $count';
  }

  @override
  String unitSecondClassStanding(int count) {
    return '2e staanplaatsen: $count';
  }

  @override
  String get unitFirstClassOutlets => 'Stopcontacten 1e kl.';

  @override
  String get unitSecondClassOutlets => 'Stopcontacten 2e kl.';

  @override
  String get unitToilets => 'Toiletten';

  @override
  String get unitBikeArea => 'Fietsruimte';

  @override
  String get unitPrmAccess => 'PBM-toegang';

  @override
  String get unitPrioritySeats => 'Voorrangsstoelen';

  @override
  String get unitAirConditioning => 'Airconditioning';

  @override
  String get unitHeating => 'Verwarming';

  @override
  String get unitSemiAutoDoors => 'Halfautomatische deuren';

  @override
  String get unitWalkThrough => 'Doorloop';

  @override
  String get stationPhotoAdd => 'Foto toevoegen';

  @override
  String get stationPhotoFromCamera => 'Foto nemen';

  @override
  String get stationPhotoFromGallery => 'Kiezen uit galerij';

  @override
  String get stationPhotoUploading => 'Foto uploaden...';

  @override
  String get stationPhotoUploaded =>
      'Foto verzonden! Ze wordt zichtbaar na 3 goedkeuringen.';

  @override
  String get stationPhotoUploadError => 'Kan de foto niet uploaden.';

  @override
  String get stationPhotoPendingChip => 'Foto goedkeuren';

  @override
  String get stationPhotoValidateTitle => 'Stationsfoto goedkeuren';

  @override
  String stationPhotoValidateDesc(String station, int votes) {
    return 'Toont deze foto duidelijk het station van $station? Momenteel $votes/3 goedkeuringen — na 3 goedkeuringen wordt ze voor iedereen zichtbaar.';
  }

  @override
  String get stationPhotoApprove => 'Goedkeuren';

  @override
  String get stationPhotoReject => 'Melden';

  @override
  String stationPhotoAlreadyVoted(int votes) {
    return 'Je hebt al gestemd voor deze foto ($votes/3).';
  }

  @override
  String get webDate => 'Datum';

  @override
  String get webTime => 'Tijd';

  @override
  String get trafficAll => 'Alles';

  @override
  String get trafficRefresh => 'Vernieuwen';

  @override
  String get trafficReadMore => 'Meer lezen';

  @override
  String get webDatePrev => 'Vorige dag (-1 d)';

  @override
  String get webDateNext => 'Volgende dag (+1 d)';

  @override
  String get webTimePrev => '15 minuten vroeger';

  @override
  String get webTimeNext => '15 minuten later';

  @override
  String unitCarTitle(int index, int total) {
    return 'Rijtuig $index/$total';
  }
}
