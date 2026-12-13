# Train route map on the web — use Google Maps, clean up

Status (13 Dec 2026): tested by Claude in a separate copy with headless Chrome
and the real web key (the owner gives it to you; it is accepted on localhost
and on https://betrains.web.app). The plain `GoogleMap` widget from
`google_maps_flutter` (already a dependency; `google_maps_flutter_web` 0.6.5
comes automatically) draws the route correctly in the web side panel.
**No custom tile map is needed.**

The exact, tested `map` widget is in `docs/web-google-maps-stack.dart.txt`.

Why the current approaches fail:
- CARTO basemaps (`basemaps.cartocdn.com`) now return a watermark tile
  "API KEY REQUIRED" for every request.
- ArcGIS `Canvas/World_*` tiles: Esri's terms require an ArcGIS account or key
  and attribution for app use, and that service is in "mature support".
- Hand-rolled tiles: no retina tiles, no attribution, and duplicated drawing
  code next to the Google Maps code used on mobile.

## 1. Code: one map for every platform

In `lib/screens/train_info/train_info_screen.dart`:

1. Delete the classes `_WebRouteMap` and `_WebRoutePainter` completely, and
   the doc comment above `_WebRouteMap`.
2. Delete `@visibleForTesting static bool debugForceWebMap = false;` in
   `TrainInfoScreen`.
3. In `_RouteMapCardState.build`, replace
   `final Widget map = (kIsWeb || TrainInfoScreen.debugForceWebMap) ? _WebRouteMap(...) : Stack(...);`
   with just `final Widget map = Stack(...);`. Keep that `Stack` exactly as
   it is: `IgnorePointer(GoogleMap(...))` + the fading `ColoredBox` cover,
   hidden once `onMapCreated` has fitted the bounds (`_ready`). On web,
   Flutter draws the cover above the map's platform view correctly.
   Two web-only additions to that `GoogleMap` (see the reference file):
   - `webCameraControlEnabled: false` and
     `webGestureHandling: WebGestureHandling.none`, so the preview card has
     no Google camera buttons and no gestures;
   - `defaultMarkerWithHue` is ignored on the web (a red pin appears), so the
     train marker is kept only `if (trainPosition != null && !kIsWeb)`, and on
     the web the train is two circles in `circles` (white halo 2200 m,
     zIndex 2; blue `0xFF1A73E8` 1500 m, zIndex 3).
   Keep `import 'package:flutter/foundation.dart';` for `kIsWeb`.
4. Remove the unused local `l10n` that `flutter analyze` reports in this file.
6. Delete `test/web/web_route_map_chrome_test.dart`: it only tested the
   custom map.

## 2. Load the Maps JavaScript API in `web/index.html`

In `<head>`, before `<link rel="manifest" ...>`:

```html
  <!-- Google Maps JavaScript API (train route map). Browser key restricted to
       betrains.web.app / betrains.firebaseapp.com and to "Maps JavaScript API". -->
  <script src="https://maps.googleapis.com/maps/api/js?key=YOUR_WEB_KEY"></script>
```

Keep it a plain, synchronous script tag (the plugin needs `google.maps` to
exist before the first map is created). The console warning about
`loading=async` is harmless.

## 3. API key (done by the owner in Google Cloud Console, project `api-project-88757012213`)

1. APIs & Services → Library → enable **Maps JavaScript API**.
2. Credentials → Create credentials → API key, named "BeTrains web".
   - Application restrictions: **Websites**:
     `https://betrains.web.app/*`, `https://betrains.firebaseapp.com/*`,
     and for local runs `http://localhost:*/*`.
   - API restrictions: **Maps JavaScript API** only.
3. Put that key in place of YOUR_WEB_KEY in `index.html` (the owner has
   one and has checked it works). A browser key is public by design (it ships
   in the page); the restrictions are what protect it. Do **not** reuse the
   Android/iOS Maps key: it is restricted to the apps and gives
   `RefererNotAllowedMapError` or `InvalidKeyMapError` on the web.

## 4. Check

```
flutter analyze
flutter test
flutter build web --release
firebase deploy --only hosting
```

On https://betrains.web.app, open a train (planner → journey → train name):
the map shows the route and the console has no `*MapError`. If it shows
"Oops! Something went wrong", the console error names the cause:
`ApiNotActivatedMapError` → step 3.1; `RefererNotAllowedMapError` → add the
domain to the key; `InvalidKeyMapError` → wrong key in index.html.

## 5. Unrelated changes to keep or review

- `firebase.json`: `Cache-Control: no-cache` on index.html, bootstrap and
  main.dart.js is fine; keep it.
- `web/index.html`: the script that unregisters old service workers is fine.

## 6. Separate bug seen while testing (not the map)

`GET .../chat.json?orderBy="train_id"&equalTo=...` on the Realtime Database
answers **400**: the database rules need `".indexOn": ["train_id"]` on
`chat` for that query.
