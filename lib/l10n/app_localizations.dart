import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_nl.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
    Locale('nl'),
  ];

  /// Android: R.string.app_name
  ///
  /// In en, this message translates to:
  /// **'BeTrains'**
  String get appName;

  /// Android: R.string.ok
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// Android: R.string.cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Android: R.string.loading
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// Android: R.string.refresh
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// Android: R.string.search
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// Android: R.string.station
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get station;

  /// Android: R.string.train
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get train;

  /// Android: R.string.trip
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get trip;

  /// Android: R.string.check_connection
  ///
  /// In en, this message translates to:
  /// **'Please check your Internet connection.'**
  String get checkConnection;

  /// Android: R.string.irail_issue
  ///
  /// In en, this message translates to:
  /// **'Problem with the server'**
  String get irailIssue;

  /// Android: R.string.irail_issue_detail
  ///
  /// In en, this message translates to:
  /// **'We have issues with the server, you can wait for us to fix it, or send more informations by email.\n\nWe are sorry for the inconvenience.'**
  String get irailIssueDetail;

  /// Android: R.string.msg_api_error_title
  ///
  /// In en, this message translates to:
  /// **'Error from the server'**
  String get apiErrorTitle;

  /// Android: R.string.search_no_result
  ///
  /// In en, this message translates to:
  /// **'Sorry, no result.'**
  String get searchNoResult;

  /// Android: R.string.txt_error
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please check your connection again. Maybe our server is down…'**
  String get genericError;

  /// Android: R.string.action_change_datetime
  ///
  /// In en, this message translates to:
  /// **'Change date and time'**
  String get actionChangeDateTime;

  /// Android: R.string.action_add_to_favorites
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get actionAddToFavorites;

  /// Android: R.string.station_picker_title_belgium
  ///
  /// In en, this message translates to:
  /// **'Belgium'**
  String get stationPickerTitleBelgium;

  /// Android: R.string.station_picker_title_favorite
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get stationPickerTitleFavorite;

  /// Android: R.string.station_picker_search
  ///
  /// In en, this message translates to:
  /// **'Search a station'**
  String get stationPickerSearch;

  /// Android: R.string.issues_empty
  ///
  /// In en, this message translates to:
  /// **'No traffic issues'**
  String get issuesEmpty;

  /// Android: R.string.planner_from
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get plannerFrom;

  /// Android: R.string.planner_to
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get plannerTo;

  /// Android: R.string.planner_swap
  ///
  /// In en, this message translates to:
  /// **'Swap stations'**
  String get plannerSwap;

  /// Android: R.string.planner_earlier
  ///
  /// In en, this message translates to:
  /// **'One hour earlier'**
  String get plannerEarlier;

  /// Android: R.string.planner_later
  ///
  /// In en, this message translates to:
  /// **'One hour later'**
  String get plannerLater;

  /// Android: R.string.planner_direct
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get plannerDirect;

  /// Android: R.string.planner_platform
  ///
  /// In en, this message translates to:
  /// **'Pl. {platform}'**
  String plannerPlatform(String platform);

  /// Android: R.string.planner_transfer_time
  ///
  /// In en, this message translates to:
  /// **'Transfer · {duration}'**
  String plannerTransferTime(String duration);

  /// Android: R.string.info_train_delay
  ///
  /// In en, this message translates to:
  /// **'{minutes}′ late'**
  String trainDelay(int minutes);

  /// Android: R.string.info_train_on_time
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get trainOnTime;

  /// Android: R.string.nav_drawer_planner
  ///
  /// In en, this message translates to:
  /// **'Route Planner'**
  String get navPlanner;

  /// Android: R.string.nav_drawer_issues
  ///
  /// In en, this message translates to:
  /// **'Traffic Issues'**
  String get navIssues;

  /// Android: R.string.nav_drawer_starred
  ///
  /// In en, this message translates to:
  /// **'Starred'**
  String get navStarred;

  /// Android: R.string.nav_drawer_chat
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// Android: R.string.nav_drawer_notifications
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get navNotifications;

  /// Android: R.string.nav_drawer_closest
  ///
  /// In en, this message translates to:
  /// **'Closest stations'**
  String get navClosest;

  /// Android: R.string.nav_drawer_extras
  ///
  /// In en, this message translates to:
  /// **'Extras'**
  String get navExtras;

  /// Android: R.string.nav_drawer_compensation
  ///
  /// In en, this message translates to:
  /// **'Compensation'**
  String get navCompensation;

  /// Android: R.string.settings_planner_da
  ///
  /// In en, this message translates to:
  /// **'Arrival/Departure time'**
  String get plannerTimeMode;

  /// Android: R.string.intro_tip_a_title
  ///
  /// In en, this message translates to:
  /// **'Getting started'**
  String get introTipATitle;

  /// Android: R.string.intro_tip_a
  ///
  /// In en, this message translates to:
  /// **'To start immediately, click on the search button.'**
  String get introTipA;

  /// Android: R.string.intro_tip_b_title
  ///
  /// In en, this message translates to:
  /// **'Change stations'**
  String get introTipBTitle;

  /// Android: R.string.intro_tip_b
  ///
  /// In en, this message translates to:
  /// **'To change the stations, click on a station name and pick an other one.'**
  String get introTipB;

  /// Android: R.string.intro_tip_c_title
  ///
  /// In en, this message translates to:
  /// **'Change date/time'**
  String get introTipCTitle;

  /// Android: R.string.intro_tip_c
  ///
  /// In en, this message translates to:
  /// **'To change the date or time, click on the date and time field in the upper part.'**
  String get introTipC;

  /// Android: R.string.remove
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get remove;

  /// Android: R.string.favorites_empty
  ///
  /// In en, this message translates to:
  /// **'You can add your favorite stations, trains and trips here.\n\n* Add a favorite station by long-pressing it in the station list\n\n* Or, you can click on the top Bar icon in the Train, Station or Planner view.'**
  String get favoritesEmpty;

  /// Android: R.string.closest_fav_added
  ///
  /// In en, this message translates to:
  /// **'Added to favourites'**
  String get favoriteAdded;

  /// Android: R.string.traffic_official_title
  ///
  /// In en, this message translates to:
  /// **'Official Traffic Info'**
  String get trafficOfficialTitle;

  /// Android: R.string.traffic_official_message
  ///
  /// In en, this message translates to:
  /// **'Please visit the official SNCB/NMBS website for complete traffic information.'**
  String get trafficOfficialMessage;

  /// Android: R.string.traffic_official_button
  ///
  /// In en, this message translates to:
  /// **'Visit Website'**
  String get trafficOfficialButton;

  /// Android: R.string.traffic_type_works
  ///
  /// In en, this message translates to:
  /// **'Works'**
  String get trafficTypeWorks;

  /// Android: R.string.traffic_type_disruption
  ///
  /// In en, this message translates to:
  /// **'Disruption'**
  String get trafficTypeDisruption;

  /// Android: R.string.traffic_open_link
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get trafficOpenLink;

  /// Android: R.string.closest_accuracy
  ///
  /// In en, this message translates to:
  /// **'Accuracy ±{meters} m'**
  String closestAccuracy(String meters);

  /// Android: R.string.closest_walk
  ///
  /// In en, this message translates to:
  /// **'≈ {walkMinutes} min walk'**
  String closestWalk(int walkMinutes);

  /// Android: R.string.closest_wait_gps
  ///
  /// In en, this message translates to:
  /// **'Waiting for GPS position'**
  String get closestWaitGps;

  /// Android: R.string.closest_open_gps
  ///
  /// In en, this message translates to:
  /// **'Open GPS settings'**
  String get closestOpenGps;

  /// Android: R.string.info_station_departures
  ///
  /// In en, this message translates to:
  /// **'Departures'**
  String get stationDepartures;

  /// Android: R.plurals.planner_changes
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} change} other{{count} changes}}'**
  String plannerChanges(int count);

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Traffic'**
  String get navTraffic;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get navFavorites;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFromFavorites;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get favoriteRemoved;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'No departures found.'**
  String get stationNoDepartures;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Disruptions on this train'**
  String get trainAlerts;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Composition ({count} cars)'**
  String trainComposition(int count);

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'1st'**
  String get firstClassShort;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Location is turned off on this device.'**
  String get closestLocationOff;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Location permission denied.'**
  String get closestPermissionDenied;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get closestOpenAppSettings;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Station info'**
  String get stationBoardFallbackTitle;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Departures from {station}'**
  String openStationBoard(String station);

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Train {train}'**
  String openTrainInfo(String train);

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Departure'**
  String get plannerDeparture;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Arrival'**
  String get plannerArrival;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get plannerNow;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get plannerCancelled;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoonTitle;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'This section has not been migrated to the new app yet.'**
  String get comingSoon;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'No connection found for this search.'**
  String get plannerNoConnection;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Alerts on this route'**
  String get plannerAlerts;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Departure and arrival are the same station.'**
  String get plannerSameStation;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'Walk'**
  String get plannerWalk;

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'towards {direction}'**
  String plannerTowards(String direction);

  /// New in Flutter
  ///
  /// In en, this message translates to:
  /// **'No station matches “{query}”.'**
  String stationPickerEmpty(String query);

  /// Web navigation: about page
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get navAbout;

  /// No description provided for @navMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get navMessages;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @chatProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat profile'**
  String get chatProfileTitle;

  /// No description provided for @chatSignOutGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of Google'**
  String get chatSignOutGoogle;

  /// No description provided for @chatSignInGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get chatSignInGoogle;

  /// No description provided for @chatNickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get chatNickname;

  /// No description provided for @chatNicknameHint.
  ///
  /// In en, this message translates to:
  /// **'Your nickname'**
  String get chatNicknameHint;

  /// No description provided for @chatAllMessages.
  ///
  /// In en, this message translates to:
  /// **'All messages'**
  String get chatAllMessages;

  /// No description provided for @chatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet.'**
  String get chatEmpty;

  /// No description provided for @chatMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Your message...'**
  String get chatMessageHint;

  /// No description provided for @stationChatUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Station ID unavailable for chat.'**
  String get stationChatUnavailable;

  /// No description provided for @trainNotifActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Live tracking · {train}'**
  String trainNotifActiveTitle(String train);

  /// No description provided for @trainNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Train notification · {train}'**
  String trainNotifTitle(String train);

  /// No description provided for @trainNotifActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'The notification updates automatically every 2 minutes with delays and upcoming stops.'**
  String get trainNotifActiveDesc;

  /// No description provided for @trainNotifInactiveDesc.
  ///
  /// In en, this message translates to:
  /// **'Enable a live notification to follow upcoming stops, platforms and delays for this train.'**
  String get trainNotifInactiveDesc;

  /// No description provided for @trainNotifStarted.
  ///
  /// In en, this message translates to:
  /// **'Tracking enabled for {train}'**
  String trainNotifStarted(String train);

  /// No description provided for @trainNotifStopped.
  ///
  /// In en, this message translates to:
  /// **'Tracking disabled'**
  String get trainNotifStopped;

  /// No description provided for @trainLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading train...'**
  String get trainLoading;

  /// No description provided for @trainNotifStop.
  ///
  /// In en, this message translates to:
  /// **'Stop notification'**
  String get trainNotifStop;

  /// No description provided for @trainNotifStart.
  ///
  /// In en, this message translates to:
  /// **'Enable notification'**
  String get trainNotifStart;

  /// No description provided for @trainArrived.
  ///
  /// In en, this message translates to:
  /// **'This train has arrived at its destination.'**
  String get trainArrived;

  /// No description provided for @trainUpcomingStops.
  ///
  /// In en, this message translates to:
  /// **'Upcoming tracked stops'**
  String get trainUpcomingStops;

  /// No description provided for @unitFirstClassSeats.
  ///
  /// In en, this message translates to:
  /// **'1st class: {count} seats'**
  String unitFirstClassSeats(int count);

  /// No description provided for @unitFirstClassCoupe.
  ///
  /// In en, this message translates to:
  /// **'1st coupe: {count}'**
  String unitFirstClassCoupe(int count);

  /// No description provided for @unitFirstClassStanding.
  ///
  /// In en, this message translates to:
  /// **'1st standing: {count}'**
  String unitFirstClassStanding(int count);

  /// No description provided for @unitSecondClassSeats.
  ///
  /// In en, this message translates to:
  /// **'2nd class: {count} seats'**
  String unitSecondClassSeats(int count);

  /// No description provided for @unitSecondClassCoupe.
  ///
  /// In en, this message translates to:
  /// **'2nd coupe: {count}'**
  String unitSecondClassCoupe(int count);

  /// No description provided for @unitSecondClassStanding.
  ///
  /// In en, this message translates to:
  /// **'2nd standing: {count}'**
  String unitSecondClassStanding(int count);

  /// No description provided for @unitFirstClassOutlets.
  ///
  /// In en, this message translates to:
  /// **'1st cl. outlets'**
  String get unitFirstClassOutlets;

  /// No description provided for @unitSecondClassOutlets.
  ///
  /// In en, this message translates to:
  /// **'2nd cl. outlets'**
  String get unitSecondClassOutlets;

  /// No description provided for @unitToilets.
  ///
  /// In en, this message translates to:
  /// **'Toilets'**
  String get unitToilets;

  /// No description provided for @unitBikeArea.
  ///
  /// In en, this message translates to:
  /// **'Bike area'**
  String get unitBikeArea;

  /// No description provided for @unitPrmAccess.
  ///
  /// In en, this message translates to:
  /// **'PRM access'**
  String get unitPrmAccess;

  /// No description provided for @unitPrioritySeats.
  ///
  /// In en, this message translates to:
  /// **'Priority seats'**
  String get unitPrioritySeats;

  /// No description provided for @unitAirConditioning.
  ///
  /// In en, this message translates to:
  /// **'Air conditioning'**
  String get unitAirConditioning;

  /// No description provided for @unitHeating.
  ///
  /// In en, this message translates to:
  /// **'Heating'**
  String get unitHeating;

  /// No description provided for @unitSemiAutoDoors.
  ///
  /// In en, this message translates to:
  /// **'Semi-auto doors'**
  String get unitSemiAutoDoors;

  /// No description provided for @unitWalkThrough.
  ///
  /// In en, this message translates to:
  /// **'Walk-through'**
  String get unitWalkThrough;

  /// No description provided for @stationPhotoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get stationPhotoAdd;

  /// No description provided for @stationPhotoFromCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get stationPhotoFromCamera;

  /// No description provided for @stationPhotoFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get stationPhotoFromGallery;

  /// No description provided for @stationPhotoUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading photo...'**
  String get stationPhotoUploading;

  /// No description provided for @stationPhotoUploaded.
  ///
  /// In en, this message translates to:
  /// **'Photo submitted! It will be visible after 3 validations.'**
  String get stationPhotoUploaded;

  /// No description provided for @stationPhotoUploadError.
  ///
  /// In en, this message translates to:
  /// **'Could not upload photo.'**
  String get stationPhotoUploadError;

  /// No description provided for @stationPhotoPendingChip.
  ///
  /// In en, this message translates to:
  /// **'Validate photo'**
  String get stationPhotoPendingChip;

  /// No description provided for @stationPhotoValidateTitle.
  ///
  /// In en, this message translates to:
  /// **'Validate station photo'**
  String get stationPhotoValidateTitle;

  /// No description provided for @stationPhotoValidateDesc.
  ///
  /// In en, this message translates to:
  /// **'Does this photo clearly show {station}? Currently {votes}/3 validations — after 3 approvals it becomes visible to everyone.'**
  String stationPhotoValidateDesc(String station, int votes);

  /// No description provided for @stationPhotoApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get stationPhotoApprove;

  /// No description provided for @stationPhotoReject.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get stationPhotoReject;

  /// No description provided for @stationPhotoAlreadyVoted.
  ///
  /// In en, this message translates to:
  /// **'You already voted for this photo ({votes}/3).'**
  String stationPhotoAlreadyVoted(int votes);

  /// Web planner / traffic page
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get webDate;

  /// Web planner / traffic page
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get webTime;

  /// Web planner / traffic page
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get trafficAll;

  /// Web traffic page
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get trafficRefresh;

  /// Web traffic page
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get trafficReadMore;

  /// No description provided for @webDatePrev.
  ///
  /// In en, this message translates to:
  /// **'Previous day (-1d)'**
  String get webDatePrev;

  /// No description provided for @webDateNext.
  ///
  /// In en, this message translates to:
  /// **'Next day (+1d)'**
  String get webDateNext;

  /// No description provided for @webTimePrev.
  ///
  /// In en, this message translates to:
  /// **'15 minutes earlier'**
  String get webTimePrev;

  /// No description provided for @webTimeNext.
  ///
  /// In en, this message translates to:
  /// **'15 minutes later'**
  String get webTimeNext;

  /// No description provided for @unitCarTitle.
  ///
  /// In en, this message translates to:
  /// **'Car {index}/{total}'**
  String unitCarTitle(int index, int total);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr', 'nl'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
    case 'nl':
      return AppLocalizationsNl();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
