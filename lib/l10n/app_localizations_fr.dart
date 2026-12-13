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

  @override
  String get navMessages => 'Messages';

  @override
  String get actionCancel => 'Annuler';

  @override
  String get actionSave => 'Enregistrer';

  @override
  String get chatProfileTitle => 'Profil Chat';

  @override
  String get chatSignOutGoogle => 'Déconnecter Google';

  @override
  String get chatSignInGoogle => 'Connexion avec Google';

  @override
  String get chatNickname => 'Pseudo';

  @override
  String get chatNicknameHint => 'Votre pseudo';

  @override
  String get chatAllMessages => 'Tous les messages';

  @override
  String get chatEmpty => 'Aucun message pour le moment.';

  @override
  String get chatMessageHint => 'Votre message...';

  @override
  String get stationChatUnavailable =>
      'Identifiant de gare indisponible pour le chat.';

  @override
  String trainNotifActiveTitle(String train) {
    return 'Suivi actif · $train';
  }

  @override
  String trainNotifTitle(String train) {
    return 'Notification de train · $train';
  }

  @override
  String get trainNotifActiveDesc =>
      'La notification est mise à jour automatiquement toutes les 2 minutes avec les retards et les prochains arrêts.';

  @override
  String get trainNotifInactiveDesc =>
      'Activez une notification en direct pour suivre les prochains arrêts, quais et retards de ce train.';

  @override
  String trainNotifStarted(String train) {
    return 'Suivi activé pour $train';
  }

  @override
  String get trainNotifStopped => 'Suivi désactivé';

  @override
  String get trainLoading => 'Chargement du train...';

  @override
  String get trainNotifStop => 'Arrêter la notification';

  @override
  String get trainNotifStart => 'Activer la notification';

  @override
  String get trainArrived => 'Ce train est arrivé à destination.';

  @override
  String get trainUpcomingStops => 'Prochains arrêts suivis';

  @override
  String unitFirstClassSeats(int count) {
    return '1re classe : $count assises';
  }

  @override
  String unitFirstClassCoupe(int count) {
    return '1re coupé : $count';
  }

  @override
  String unitFirstClassStanding(int count) {
    return '1re debout : $count';
  }

  @override
  String unitSecondClassSeats(int count) {
    return '2e classe : $count assises';
  }

  @override
  String unitSecondClassCoupe(int count) {
    return '2e coupé : $count';
  }

  @override
  String unitSecondClassStanding(int count) {
    return '2e debout : $count';
  }

  @override
  String get unitFirstClassOutlets => 'Prises 1re cl.';

  @override
  String get unitSecondClassOutlets => 'Prises 2e cl.';

  @override
  String get unitToilets => 'Toilettes';

  @override
  String get unitBikeArea => 'Espace vélos';

  @override
  String get unitPrmAccess => 'Accès PMR';

  @override
  String get unitPrioritySeats => 'Places prioritaires';

  @override
  String get unitAirConditioning => 'Climatisation';

  @override
  String get unitHeating => 'Chauffage';

  @override
  String get unitSemiAutoDoors => 'Portes semi-auto';

  @override
  String get unitWalkThrough => 'Intercirculation';

  @override
  String get stationPhotoAdd => 'Ajouter une photo';

  @override
  String get stationPhotoFromCamera => 'Prendre une photo';

  @override
  String get stationPhotoFromGallery => 'Choisir dans la galerie';

  @override
  String get stationPhotoUploading => 'Envoi de la photo...';

  @override
  String get stationPhotoUploaded =>
      'Photo envoyée ! Elle sera visible en clair après 3 validations.';

  @override
  String get stationPhotoUploadError => 'Impossible d\'envoyer la photo.';

  @override
  String get stationPhotoPendingChip => 'Valider la photo';

  @override
  String get stationPhotoValidateTitle => 'Valider la photo de la gare';

  @override
  String stationPhotoValidateDesc(String station, int votes) {
    return 'Cette photo montre-t-elle bien la gare de $station ? Actuellement $votes/3 validations — après 3 validations, elle sera affichée en clair pour tous.';
  }

  @override
  String get stationPhotoApprove => 'Valider';

  @override
  String get stationPhotoReject => 'Signaler';

  @override
  String stationPhotoAlreadyVoted(int votes) {
    return 'Vous avez déjà voté pour cette photo ($votes/3).';
  }

  @override
  String get webDate => 'Date';

  @override
  String get webTime => 'Heure';

  @override
  String get trafficAll => 'Tout';

  @override
  String get trafficRefresh => 'Actualiser';

  @override
  String get trafficReadMore => 'Lire la suite';

  @override
  String get webDatePrev => 'Jour précédent (-1 j)';

  @override
  String get webDateNext => 'Jour suivant (+1 j)';

  @override
  String get webTimePrev => '15 minutes plus tôt';

  @override
  String get webTimeNext => '15 minutes plus tard';

  @override
  String unitCarTitle(int index, int total) {
    return 'Voiture $index/$total';
  }
}
