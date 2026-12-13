<div align="center">
  <img src="assets/images/app_icon.png" width="104" alt="BeTrains Logo" />
  <h1>BeTrains</h1>
  <p>
    <strong>Fast, modern Belgian rail companion for SNCB / NMBS — on Web, Android &amp; iOS.</strong>
  </p>
  <p>
    <a href="https://betrains.web.app">
      <img src="https://img.shields.io/badge/Web_App-betrains.web.app-FFD23F?style=for-the-badge&labelColor=1B2433" alt="Try Web App" />
    </a>
    <a href="https://docs.irail.be">
      <img src="https://img.shields.io/badge/API-iRail-1B2433?style=for-the-badge" alt="Powered by iRail" />
    </a>
    <img src="https://img.shields.io/badge/Flutter-Material_3-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter Material 3" />
    <img src="https://img.shields.io/badge/Languages-FR_%7C_EN_%7C_NL-2E7D32?style=for-the-badge" alt="FR EN NL" />
  </p>
  <p>
    👉 <a href="https://betrains.web.app"><strong>Launch BeTrains Web (betrains.web.app)</strong></a>
  </p>
</div>

**BeTrains** is the cross-platform **Flutter** evolution of the classic Belgian rail app. Built with a clean **Material 3** interface on mobile and a dedicated **departure-hall desktop layout** on the web, it lets you plan trips, compare journeys on a live timeline, inspect train compositions, track delays, and chat with fellow commuters in seconds.

---

## 🌐 Web Desktop App — [`betrains.web.app`](https://betrains.web.app)

Designed specifically for wide browser windows with an ink-blue & Belgian signal-yellow departure-hall aesthetic, instant search updates, quick `±1 day` / `±15 min` steppers, an interactive timeline, a slide-over train & station panel with live Google Maps, and an `FR | EN | NL` language switcher with auto-detection.

<p align="center">
  <img src="screenshots/web_planner.png" width="100%" alt="BeTrains Web Desktop — Route Planner, Timeline & Live Train Panel" />
</p>
<p align="center">
  <img src="screenshots/web_traffic.png" width="100%" alt="BeTrains Web Desktop — Traffic Disruptions & Planned Works" />
</p>

---

## 📱 Mobile App (Android & iOS)

Material 3 Expressive UI with dynamic theming, adaptive bottom navigation / navigation rail, live Google Maps route headers, train-watch notifications, and community station photos.

<p align="center">
  <img src="screenshots/screen_planner.png" width="180" alt="Route Planner" />
  <img src="screenshots/screen_route_detail.png" width="180" alt="Route Details & Composition" />
  <img src="screenshots/screen_train_detail.png" width="180" alt="Train Detail & Live Map" />
  <img src="screenshots/screen_station_detail.png" width="180" alt="Station Liveboard" />
  <img src="screenshots/screen_traffic.png" width="180" alt="Traffic Issues" />
</p>

---

## ✨ Key Features

- **Route Planner & Timeline** — Live connections between any Belgian stations with real-time delays, platform changes, occupancy levels, risky-transfer warnings, `±1 day` / `±15 min` quick steppers, and a visual time-axis comparison on desktop.
- **Train Composition & Live Map** — Real-time Google Maps route header, car-by-car SNCB/NMBS rolling stock visuals (`HLE18`, `M6`, `M7`, `AM96`, etc.) with bike, PRM, toilet, A/C, and power-outlet details in a navigable car inspector.
- **Station Liveboards & Community Photos** — Upcoming departures and arrivals, platform badges, station photos with 3-vote community validation, and one-tap favorites.
- **Traffic Disruptions & Works** — Real-time SNCB/NMBS disruptions and Infrabel planned works with filterable categories and clickable detail links.
- **Live Train & Station Chat** — Per-train, per-station, and global community chat rooms with GIF support and alternating speaker bubbles.
- **Closest Stations & Favorites** — GPS-powered nearby stations and instant access to saved routes and stations.
- **Multilingual (`FR` / `EN` / `NL`)** — Automatic browser/device language detection plus a persistent top-bar flag switcher on the web.

---

## 🚀 Quick Start

```sh
flutter pub get
flutter run
```

Run the full test suite:

```sh
flutter test
```

Build & deploy the web app to Firebase Hosting:

```sh
flutter build web --release
firebase deploy --only hosting
```

---

## 🙏 Acknowledgements

- Real-time rail data powered by the open **[iRail API](https://docs.irail.be)**.
- Legacy native Android (Java) release (`v5.0.01`) is archived at **[ChristopheVersieux/BeTrains-for-Android](https://github.com/ChristopheVersieux/BeTrains-for-Android)**.
