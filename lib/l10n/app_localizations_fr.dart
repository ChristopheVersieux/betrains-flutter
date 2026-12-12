// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'BeTrains';

  @override
  String get ok => 'Ok';

  @override
  String get cancel => 'Annuler';

  @override
  String get loading => 'Charger…';

  @override
  String get refresh => 'Recharger';

  @override
  String get search => 'Chercher';

  @override
  String get station => 'Gare';

  @override
  String get train => 'Train';

  @override
  String get trip => 'Itinéraire';

  @override
  String get checkConnection => 'Vérifiez votre connection.';

  @override
  String get irailIssue => 'Problème avec le server';

  @override
  String get irailIssueDetail =>
      'Petit soucis avec le serveur, nous sommes désolés.\nSi le prolème persiste, vous pouvez nous envoyer un petit mail avec le rapport.';

  @override
  String get apiErrorTitle => 'Erreur serveur';

  @override
  String get searchNoResult => 'Désolé, pas de résultat';

  @override
  String get genericError =>
      'Une erreur s\'est produite. Vérifiez votre connexion Internet.\n\nPeut-être que notre serveur éprouve des difficultés.';

  @override
  String get actionChangeDateTime => 'Changer la date et l\'heure';

  @override
  String get actionAddToFavorites => 'Ajouter aux favoris';

  @override
  String get stationPickerTitleBelgium => 'Belgique';

  @override
  String get stationPickerTitleFavorite => 'Favoris';

  @override
  String get stationPickerSearch => 'Rechercher une gare';

  @override
  String get issuesEmpty => 'Pas de problèmes de circulation';

  @override
  String get plannerFrom => 'De';

  @override
  String get plannerTo => 'Vers';

  @override
  String get plannerSwap => 'Inverser les gares';

  @override
  String get plannerEarlier => 'Une heure plus tôt';

  @override
  String get plannerLater => 'Une heure plus tard';

  @override
  String get plannerDirect => 'Direct';

  @override
  String plannerPlatform(String platform) {
    return 'Voie $platform';
  }

  @override
  String plannerTransferTime(String duration) {
    return 'Correspondance · $duration';
  }

  @override
  String trainDelay(int minutes) {
    return '$minutes′ de retard';
  }

  @override
  String get trainOnTime => 'À l\'heure';

  @override
  String get navPlanner => 'Itinéraire';

  @override
  String get navIssues => 'Perturbations';

  @override
  String get navStarred => 'Favoris';

  @override
  String get navChat => 'Chat';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get navClosest => 'A proximité';

  @override
  String get navExtras => 'Extras';

  @override
  String get navCompensation => 'Compensation';

  @override
  String get plannerTimeMode => 'Heure de départ ou arrivée?';

  @override
  String get introTipATitle => 'Débuter avec BeTrains';

  @override
  String get introTipA =>
      'Il suffit de cliquer sur le bouton \"Chercher\" pour commencer.';

  @override
  String get introTipBTitle => 'Changer de gare';

  @override
  String get introTipB =>
      'Pour trouver un autre itinéraire, cliquer sur le nom des gares pour le schanger.';

  @override
  String get introTipCTitle => 'Changer la date et l\'heure';

  @override
  String get introTipC =>
      'La bannière du dessus permet de changer la date et l\'heure de votre recherche.';

  @override
  String get remove => 'Supprimer';

  @override
  String get favoritesEmpty =>
      'Vous pouvez rajouter ici vos trajets, trains et gares favorites pour un accès rapide.\n\n* Pour ajouter une gare, gardez votre doigt appuyé sur son nom dans la liste des gares.\n\n*Utilisez l\'icone avec l\'étoile pour ajouter un train ou un voyage dans leurs vues respectives.';

  @override
  String get favoriteAdded => 'Ajoutée aux favoris';

  @override
  String get trafficOfficialTitle => 'Infos Trafic Officielles';

  @override
  String get trafficOfficialMessage =>
      'Veuillez consulter le site officiel SNCB/NMBS pour toutes les infos trafic.';

  @override
  String get trafficOfficialButton => 'Visiter le site';

  @override
  String get trafficTypeWorks => 'Travaux';

  @override
  String get trafficTypeDisruption => 'Perturbation';

  @override
  String get trafficOpenLink => 'Ouvrir';

  @override
  String closestAccuracy(String meters) {
    return 'Précision ±$meters m';
  }

  @override
  String closestWalk(int walkMinutes) {
    return '≈ $walkMinutes min à pied';
  }

  @override
  String get closestWaitGps => 'Attente du GPS';

  @override
  String get closestOpenGps => 'Ouvrir les paramètres de GPS';

  @override
  String get stationDepartures => 'Départs';

  @override
  String plannerChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correspondances',
      one: '$count correspondance',
    );
    return '$_temp0';
  }

  @override
  String get navTraffic => 'Trafic';

  @override
  String get navFavorites => 'Favoris';

  @override
  String get removeFromFavorites => 'Retirer des favoris';

  @override
  String get favoriteRemoved => 'Retiré des favoris';

  @override
  String get stationNoDepartures => 'Aucun départ trouvé.';

  @override
  String get trainAlerts => 'Perturbations sur ce train';

  @override
  String trainComposition(int count) {
    return 'Composition ($count voitures)';
  }

  @override
  String get firstClassShort => '1re';

  @override
  String get closestLocationOff =>
      'La localisation est désactivée sur cet appareil.';

  @override
  String get closestPermissionDenied => 'Permission de localisation refusée.';

  @override
  String get closestOpenAppSettings => 'Ouvrir les réglages de l\'app';

  @override
  String get stationBoardFallbackTitle => 'Infos gare';

  @override
  String openStationBoard(String station) {
    return 'Départs de $station';
  }

  @override
  String openTrainInfo(String train) {
    return 'Train $train';
  }

  @override
  String get plannerDeparture => 'Départ';

  @override
  String get plannerArrival => 'Arrivée';

  @override
  String get plannerNow => 'Maintenant';

  @override
  String get plannerCancelled => 'Supprimé';

  @override
  String get retry => 'Réessayer';

  @override
  String get comingSoonTitle => 'Bientôt disponible';

  @override
  String get comingSoon =>
      'Cette section n\'a pas encore été migrée vers la nouvelle application.';

  @override
  String get plannerNoConnection => 'Aucun trajet trouvé pour cette recherche.';

  @override
  String get plannerAlerts => 'Alertes sur ce trajet';

  @override
  String get plannerSameStation =>
      'La gare de départ et la gare d\'arrivée sont identiques.';

  @override
  String get plannerWalk => 'À pied';

  @override
  String plannerTowards(String direction) {
    return 'direction $direction';
  }

  @override
  String stationPickerEmpty(String query) {
    return 'Aucune gare ne correspond à « $query ».';
  }

  @override
  String get navAbout => 'À propos';
}
