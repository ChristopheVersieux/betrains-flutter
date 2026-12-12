# BeTrains (Flutter)

Progressive Flutter port of the Android app `BeTrains-for-Android`
(package `tof.cv.mpp`). Data comes from the [iRail API](https://docs.irail.be).

Flutter 3.47.5 / Dart 3.13.4.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

## Structure

```
lib/
  main.dart, app.dart        entry point, MaterialApp (theme, l10n, AppScope)
  theme/app_theme.dart       static M3 light/dark schemes (Android m3_* colours)
  l10n/                      app_{en,fr,nl}.arb (generated from Android strings.xml) + generated code
  models/                    iRail models (lenient parsing of string scalars)
  services/                  IrailApiService, StationRepository, preferences, favourites, location
  screens/                   app_shell, planner, station_picker, station_board, train_info,
                             traffic, starred, closest
  widgets/                   segmented list tile, connection card, chips, error views…
  utils/                     Brussels time, formatters, geo
assets/data/                 stationsfr.json, stationsnl.json (copied from the Android assets)
test/                        unit + widget tests, real iRail fixtures in test/fixtures
```

## Android → Flutter

| Android | Flutter |
|---|---|
| `bo/Connection`, `Connections`, `Via`, `Station` | `models/connection.dart` (`Connection`, `ConnectionsResponse`, `Via`, `ConnectionStop`, `Leg`) |
| `bo/Vehicle`, `Vehicleinfo`, `PlatformInfo`, `Occupancy`, `Alert(s)` | `models/vehicle.dart`, `models/common.dart` |
| `Station.StationDeparture`, `ConnectionMaker.Liveboard` | `models/liveboard.dart` |
| `bo/Perturbations` | `models/disturbance.dart` |
| `bo/TrainComposition`, `MaterialType` | `models/composition.dart` |
| `bo/StationLocation(Api)` | `models/station.dart` |
| `ConnectionRepository`, Ion calls | `services/irail_api_service.dart` (+ `IrailException`) |
| `PlannerViewModel` + `PlannerFragment` | `screens/planner/planner_controller.dart` + `planner_screen.dart` |
| `StationPickerActivity` | `screens/station_picker/station_picker_screen.dart` |
| `InfoStationFragment` | `screens/station_board/station_board_screen.dart` |
| `InfoTrainFragment` | `screens/train_info/train_info_screen.dart` |
| `TrafficFragment` | `screens/traffic/traffic_screen.dart` |
| `StarredFragment`, `DbAdapterConnection` favs | `screens/starred/starred_screen.dart`, `services/favorites_service.dart` |
| `ClosestFragment` | `screens/closest/closest_stations_screen.dart` |
| `Utils.formatDate` (Europe/Brussels) | `utils/formatters.dart` (`toBrusselsTime`, no tz package) |

The screens of `BeTrains-Flutter-Modules` were merged onto these models and
this single API service (no duplicate `IrailModulesService`).

## Not migrated yet

Chat (Firebase), train-follow notifications, compensation, settings
("force Dutch", default screen), widgets.
