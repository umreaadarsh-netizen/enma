# ENMA — Run Tracker

An offline-first GPS run tracker built with Flutter, Riverpod, OpenStreetMap, and local SQLite storage. Track outdoor runs in real time, review splits and elevation, manage weekly distance goals and personal records, import/export GPX & JSON backups, and generate shareable photo stats cards.

## Features

- **Live GPS Run Recording** (`RecordScreen`):
  - Real-time route tracking on OpenStreetMap via `flutter_map` & `geolocator`
  - Live distance, pace, duration, steps (`pedometer`), and smoothed elevation gain
  - Pause, resume, and hold-to-stop controls with rotating motivational quotes
- **Run Summary & History** (`RunSummaryScreen`, `HistoryScreen`, `RunDetailScreen`):
  - Post-run editable title, route map, split breakdown, and PR detection
  - Chronological run history with mini route previews stored locally in SQLite (`sqflite`)
- **Stats, Goals & Personal Records** (`StatsScreen`):
  - Weekly and monthly distance bar charts (`fl_chart`)
  - Editable weekly distance goal ring, run streak counter, and personal record badges
- **Shareable Photo Stats Cards** (`RunCameraScreen`, `StatsCardScreen`):
  - Capture a run photo in-app or pick from gallery
  - Overlay transparent Strava-style stats & route preview stickers (customizable colors, grayscale filter, alignment, and visible metrics)
  - Save to device gallery (`gal`) or share directly (`share_plus`)
- **Profile, Units & Data Portability** (`ProfileScreen`, `GpxBackupService`):
  - Local athlete profile (name, avatar, body weight for calorie estimation)
  - Metric (`km`) and Imperial (`mi`) unit switching
  - Import runs from `.gpx` files (`gpx`) and export all runs to a local JSON backup

## Tech Stack

- **Framework:** Flutter (Dart `^3.14.0`)
- **State Management:** `flutter_riverpod`
- **Maps & Location:** `flutter_map`, `latlong2`, `geolocator`, `pedometer`, `permission_handler`
- **Storage & Preferences:** `sqflite`, `shared_preferences`, `path_provider`
- **Charts & Media:** `fl_chart`, `camera`, `image_picker`, `gal`, `share_plus`, `google_fonts`
- **Data Portability:** `gpx`, `file_picker`, `intl`

## Project Structure

```text
lib/
├── main.dart                  # App entry point & Riverpod ProviderScope
├── app.dart                   # Root MaterialApp with light theme
├── database/
│   └── enma_database.dart     # SQLite schema & CRUD for runs and route points
├── models/                    # RunRecord, RoutePoint, RunSplit, UserProfile, EnmaTab
├── providers/                 # Riverpod providers (navigation, profile, runs, recorder)
├── screens/                   # Splash, MainShell, Record, History, Stats, Profile, Camera, Card
├── services/                  # ElevationSmoother, GpxBackupService, StatsCalculator, UnitFormatter, Permissions
├── theme/                     # EnmaColors, EnmaTypography, EnmaTheme
└── widgets/                   # Reusable cards, buttons, maps, charts, badges, rings
test/
├── stats_and_units_test.dart  # Unit tests for formatting, elevation smoothing, and stats
└── widget_test.dart           # Smoke test for 4-tab navigation & empty states
```

## Getting Started

### Prerequisites

- Flutter SDK (`>= 3.50.0` / Dart `^3.14.0`)
- Android Studio / Xcode or a connected physical device / emulator for GPS & camera testing

### Setup & Run

```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis and tests
flutter analyze
flutter test

# 3. Run the app on a connected device or emulator
flutter run
```

> **Note:** Live GPS tracking, step counting, and in-app camera capture require appropriate runtime permissions on Android (`ACCESS_FINE_LOCATION`, `ACTIVITY_RECOGNITION`, `CAMERA`).

## License

This project is licensed under the [MIT License](LICENSE).
