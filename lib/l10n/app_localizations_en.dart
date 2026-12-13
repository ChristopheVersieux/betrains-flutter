// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'BeTrains';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancel';

  @override
  String get loading => 'Loading…';

  @override
  String get refresh => 'Refresh';

  @override
  String get search => 'Search';

  @override
  String get station => 'Station';

  @override
  String get train => 'Train';

  @override
  String get trip => 'Trip';

  @override
  String get checkConnection => 'Please check your Internet connection.';

  @override
  String get irailIssue => 'Problem with the server';

  @override
  String get irailIssueDetail =>
      'We have issues with the server, you can wait for us to fix it, or send more informations by email.\n\nWe are sorry for the inconvenience.';

  @override
  String get apiErrorTitle => 'Error from the server';

  @override
  String get searchNoResult => 'Sorry, no result.';

  @override
  String get genericError =>
      'Something went wrong. Please check your connection again. Maybe our server is down…';

  @override
  String get actionChangeDateTime => 'Change date and time';

  @override
  String get actionAddToFavorites => 'Add to favorites';

  @override
  String get stationPickerTitleBelgium => 'Belgium';

  @override
  String get stationPickerTitleFavorite => 'Favorites';

  @override
  String get stationPickerSearch => 'Search a station';

  @override
  String get issuesEmpty => 'No traffic issues';

  @override
  String get plannerFrom => 'From';

  @override
  String get plannerTo => 'To';

  @override
  String get plannerSwap => 'Swap stations';

  @override
  String get plannerEarlier => 'One hour earlier';

  @override
  String get plannerLater => 'One hour later';

  @override
  String get plannerDirect => 'Direct';

  @override
  String plannerPlatform(String platform) {
    return 'Pl. $platform';
  }

  @override
  String plannerTransferTime(String duration) {
    return 'Transfer · $duration';
  }

  @override
  String trainDelay(int minutes) {
    return '$minutes′ late';
  }

  @override
  String get trainOnTime => 'On time';

  @override
  String get navPlanner => 'Route Planner';

  @override
  String get navIssues => 'Traffic Issues';

  @override
  String get navStarred => 'Starred';

  @override
  String get navChat => 'Chat';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get navClosest => 'Closest stations';

  @override
  String get navExtras => 'Extras';

  @override
  String get navCompensation => 'Compensation';

  @override
  String get plannerTimeMode => 'Arrival/Departure time';

  @override
  String get introTipATitle => 'Getting started';

  @override
  String get introTipA => 'To start immediately, click on the search button.';

  @override
  String get introTipBTitle => 'Change stations';

  @override
  String get introTipB =>
      'To change the stations, click on a station name and pick an other one.';

  @override
  String get introTipCTitle => 'Change date/time';

  @override
  String get introTipC =>
      'To change the date or time, click on the date and time field in the upper part.';

  @override
  String get remove => 'Delete';

  @override
  String get favoritesEmpty =>
      'You can add your favorite stations, trains and trips here.\n\n* Add a favorite station by long-pressing it in the station list\n\n* Or, you can click on the top Bar icon in the Train, Station or Planner view.';

  @override
  String get favoriteAdded => 'Added to favourites';

  @override
  String get trafficOfficialTitle => 'Official Traffic Info';

  @override
  String get trafficOfficialMessage =>
      'Please visit the official SNCB/NMBS website for complete traffic information.';

  @override
  String get trafficOfficialButton => 'Visit Website';

  @override
  String get trafficTypeWorks => 'Works';

  @override
  String get trafficTypeDisruption => 'Disruption';

  @override
  String get trafficOpenLink => 'Open';

  @override
  String closestAccuracy(String meters) {
    return 'Accuracy ±$meters m';
  }

  @override
  String closestWalk(int walkMinutes) {
    return '≈ $walkMinutes min walk';
  }

  @override
  String get closestWaitGps => 'Waiting for GPS position';

  @override
  String get closestOpenGps => 'Open GPS settings';

  @override
  String get stationDepartures => 'Departures';

  @override
  String plannerChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes',
      one: '$count change',
    );
    return '$_temp0';
  }

  @override
  String get navTraffic => 'Traffic';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get favoriteRemoved => 'Removed from favorites';

  @override
  String get stationNoDepartures => 'No departures found.';

  @override
  String get trainAlerts => 'Disruptions on this train';

  @override
  String trainComposition(int count) {
    return 'Composition ($count cars)';
  }

  @override
  String get firstClassShort => '1st';

  @override
  String get closestLocationOff => 'Location is turned off on this device.';

  @override
  String get closestPermissionDenied => 'Location permission denied.';

  @override
  String get closestOpenAppSettings => 'Open app settings';

  @override
  String get stationBoardFallbackTitle => 'Station info';

  @override
  String openStationBoard(String station) {
    return 'Departures from $station';
  }

  @override
  String openTrainInfo(String train) {
    return 'Train $train';
  }

  @override
  String get plannerDeparture => 'Departure';

  @override
  String get plannerArrival => 'Arrival';

  @override
  String get plannerNow => 'Now';

  @override
  String get plannerCancelled => 'Cancelled';

  @override
  String get retry => 'Retry';

  @override
  String get comingSoonTitle => 'Coming soon';

  @override
  String get comingSoon =>
      'This section has not been migrated to the new app yet.';

  @override
  String get plannerNoConnection => 'No connection found for this search.';

  @override
  String get plannerAlerts => 'Alerts on this route';

  @override
  String get plannerSameStation =>
      'Departure and arrival are the same station.';

  @override
  String get plannerWalk => 'Walk';

  @override
  String plannerTowards(String direction) {
    return 'towards $direction';
  }

  @override
  String stationPickerEmpty(String query) {
    return 'No station matches “$query”.';
  }

  @override
  String get navAbout => 'About';

  @override
  String get navMessages => 'Messages';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionSave => 'Save';

  @override
  String get chatProfileTitle => 'Chat profile';

  @override
  String get chatSignOutGoogle => 'Sign out of Google';

  @override
  String get chatSignInGoogle => 'Sign in with Google';

  @override
  String get chatNickname => 'Nickname';

  @override
  String get chatNicknameHint => 'Your nickname';

  @override
  String get chatAllMessages => 'All messages';

  @override
  String get chatEmpty => 'No messages yet.';

  @override
  String get chatMessageHint => 'Your message...';

  @override
  String get stationChatUnavailable => 'Station ID unavailable for chat.';

  @override
  String trainNotifActiveTitle(String train) {
    return 'Live tracking · $train';
  }

  @override
  String trainNotifTitle(String train) {
    return 'Train notification · $train';
  }

  @override
  String get trainNotifActiveDesc =>
      'The notification updates automatically every 2 minutes with delays and upcoming stops.';

  @override
  String get trainNotifInactiveDesc =>
      'Enable a live notification to follow upcoming stops, platforms and delays for this train.';

  @override
  String trainNotifStarted(String train) {
    return 'Tracking enabled for $train';
  }

  @override
  String get trainNotifStopped => 'Tracking disabled';

  @override
  String get trainLoading => 'Loading train...';

  @override
  String get trainNotifStop => 'Stop notification';

  @override
  String get trainNotifStart => 'Enable notification';

  @override
  String get trainArrived => 'This train has arrived at its destination.';

  @override
  String get trainUpcomingStops => 'Upcoming tracked stops';

  @override
  String unitFirstClassSeats(int count) {
    return '1st class: $count seats';
  }

  @override
  String unitFirstClassCoupe(int count) {
    return '1st coupe: $count';
  }

  @override
  String unitFirstClassStanding(int count) {
    return '1st standing: $count';
  }

  @override
  String unitSecondClassSeats(int count) {
    return '2nd class: $count seats';
  }

  @override
  String unitSecondClassCoupe(int count) {
    return '2nd coupe: $count';
  }

  @override
  String unitSecondClassStanding(int count) {
    return '2nd standing: $count';
  }

  @override
  String get unitFirstClassOutlets => '1st cl. outlets';

  @override
  String get unitSecondClassOutlets => '2nd cl. outlets';

  @override
  String get unitToilets => 'Toilets';

  @override
  String get unitBikeArea => 'Bike area';

  @override
  String get unitPrmAccess => 'PRM access';

  @override
  String get unitPrioritySeats => 'Priority seats';

  @override
  String get unitAirConditioning => 'Air conditioning';

  @override
  String get unitHeating => 'Heating';

  @override
  String get unitSemiAutoDoors => 'Semi-auto doors';

  @override
  String get unitWalkThrough => 'Walk-through';

  @override
  String get stationPhotoAdd => 'Add a photo';

  @override
  String get stationPhotoFromCamera => 'Take a photo';

  @override
  String get stationPhotoFromGallery => 'Choose from gallery';

  @override
  String get stationPhotoUploading => 'Uploading photo...';

  @override
  String get stationPhotoUploaded =>
      'Photo submitted! It will be visible after 3 validations.';

  @override
  String get stationPhotoUploadError => 'Could not upload photo.';

  @override
  String get stationPhotoPendingChip => 'Validate photo';

  @override
  String get stationPhotoValidateTitle => 'Validate station photo';

  @override
  String stationPhotoValidateDesc(String station, int votes) {
    return 'Does this photo clearly show $station? Currently $votes/3 validations — after 3 approvals it becomes visible to everyone.';
  }

  @override
  String get stationPhotoApprove => 'Approve';

  @override
  String get stationPhotoReject => 'Report';

  @override
  String stationPhotoAlreadyVoted(int votes) {
    return 'You already voted for this photo ($votes/3).';
  }

  @override
  String get webDate => 'Date';

  @override
  String get webTime => 'Time';

  @override
  String get trafficAll => 'All';

  @override
  String get trafficRefresh => 'Refresh';

  @override
  String get trafficReadMore => 'Read more';

  @override
  String get webDatePrev => 'Previous day (-1d)';

  @override
  String get webDateNext => 'Next day (+1d)';

  @override
  String get webTimePrev => '15 minutes earlier';

  @override
  String get webTimeNext => '15 minutes later';

  @override
  String unitCarTitle(int index, int total) {
    return 'Car $index/$total';
  }
}
