<p>
  <img src="assets/brand/mark.png" alt="" width="64" height="64">
</p>
<p>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/brand/wordmark-dark.svg">
    <img src="assets/brand/wordmark-light.svg" alt="Axis" width="220">
  </picture>
</p>

# Axis

Axis is a local-first personal management application that combines strength training, cycling analytics, personal finance, notes, and habit tracking in a single mobile workspace.

Built with Flutter and SQLite, Axis keeps its core records on the device. Logging a set, posting a transaction, writing a note, or marking a habit does not depend on a network. Maps, weather, elevation correction, the exercise catalog, and optional Google Drive backups are direct client calls. They are not an Axis backend.

<p>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white">
  <img alt="SQLite" src="https://img.shields.io/badge/SQLite-003B57?style=flat-square&logo=sqlite&logoColor=white">
</p>

<p>
  <a href="screenshots/mobile/01-workout-dashboard.png"><img src="screenshots/mobile/01-workout-dashboard.png" alt="Workout dashboard showing the week, recent volume, and an in-progress push session" width="240"></a>
  <a href="screenshots/mobile/02-active-workout.png"><img src="screenshots/mobile/02-active-workout.png" alt="In-progress push session with progress for each exercise" width="240"></a>
  <a href="screenshots/mobile/09-finance-accounts.png"><img src="screenshots/mobile/09-finance-accounts.png" alt="Account balances in US dollars and euros, replayed from posted transactions" width="240"></a>
</p>

Release build on a Motorola Edge 40. The records are fictional. The rest of the screens are in the [gallery](#application-gallery).

## Product capabilities

The home screen has five areas: training, finance, notes, habits, and account. Cycling sits under training.

- **Strength training.** Sessions, exercises, sets, templates, personal records, volume, streaks, and a fatigue heuristic. Warm-up sets are excluded from volume.
- **Cycling.** A foreground location stream, distance and speed from the filtered trace, splits, climbs, estimated power, and an optional elevation lookup after the ride.
- **Personal finance.** Accounts in their own currencies, income, expenses, transfers, conversions, adjustments, and balances derived by replaying posted and reconciled transactions. Pending rows stay out of that balance.
- **Notes.** Free notes, plus a vault whose title and content are encrypted before they are written.
- **Habits.** Daily habits with a binary completion for each day.
- **Local persistence.** One SQLite file, `axis.db`, at schema version 27.
- **Backup and restore.** A JSON snapshot, an optional passphrase around that file, and an optional upload to Google Drive.
- **Selective encryption.** Vault text and transaction descriptions and tags are encrypted. Amounts, dates, and the rest of the database are ordinary columns.

## Engineering highlights

**Balances are replayed, not stored.** Each account has one currency. A transaction stores a positive amount and a copy of that currency. Posted and reconciled rows are replayed into the balance on screen. Pending rows are a separate total. Transfers move value between two accounts in the same currency. Conversions record both sides, because the currencies differ. Amounts are SQLite `REAL` and the arithmetic is Dart `double`. The [ledger example](examples/ledger/README.md) uses integer minor units so that rounding can be tested on its own. It is not the Axis schema. [Case study](docs/engineering-case-study.md#1-a-ledger-that-does-not-store-balances).

**A finished workout is committed in stages.** The first transaction marks the session complete, clears its stored volume, and replaces its drop sets. A second transaction writes volume and per-exercise metrics. Personal records, the streak, fatigue, and the session story are written after that commit. A crash between those steps leaves a completed session with some of those numbers missing, and the next launch does not fill them in. [Case study](docs/engineering-case-study.md#2-completing-a-workout).

**A ride is a filtered trace plus a set of estimates.** The recorder asks for best accuracy and a 3 metre distance filter. On Android it also requests a 2 second interval. That interval is a request, not a guarantee that a fix arrives on that cadence. Distance is `Geolocator.distanceBetween` over the samples that remain. Estimated power comes from mass, gravity, gradient, and drag. It is not a power meter. Until an elevation lookup runs, the summary labels the altitude as GPS elevation. The recorder does not fill heart rate. [Case study](docs/engineering-case-study.md#3-getting-useful-numbers-out-of-a-phone-gps-trace).

**Encryption covers selected fields.** Vault title and content, and transaction descriptions and tags, are AES-256-GCM ciphertext. The key is in the platform secure store. Amounts, dates, workout sets, and GPS points are ordinary columns. A backup can be wrapped with a passphrase. The PIN and biometric lock gate the UI. They do not encrypt the database file. [Case study](docs/engineering-case-study.md#4-encrypting-selected-fields).

**Schema changes keep the existing file.** Version 27 is reached by creating missing tables, adding columns, rebuilding tables that have to change shape, deleting extra in-progress drafts before a partial unique index, and refreshing stored ride metrics. sqflite runs that upgrade inside one transaction and writes the new version only after the callback returns. An error that escapes the callback rolls the upgrade back. A few steps catch their own errors, so the version can still advance with that step skipped. The path was not executed against old database files. [Case study](docs/engineering-case-study.md#5-changing-the-schema-of-a-database-that-already-exists).

## Architecture

```mermaid
flowchart TB
  UI[Flutter screens] --> Providers[ChangeNotifier providers]
  Providers --> Services[Feature services]
  Services --> DB[(SQLite axis.db)]
  Services --> Secure[OS secure storage]
  Services --> Ext["External services<br/>Mapbox and OpenWeatherMap<br/>Open-Elevation<br/>Exercise catalog<br/>Google Drive"]
```

Screens talk to providers. Providers call services. Services read and write SQLite, and they read the field-encryption key from secure storage when they touch an encrypted column. Providers keep what the screen last drew, including cached balances, and replace that cache from the database after a write. External calls leave the phone only for maps, weather, elevation, the catalog, and Drive.

The longer view is in [System overview](architecture/system-overview.md) and [Data architecture](architecture/data-architecture.md). Diagrams are indexed in [architecture/diagrams](architecture/diagrams/README.md).

### Technology stack

| Area | Choice |
| --- | --- |
| Client | Flutter and Dart. The manifest constraint is Dart `^3.10.4`. |
| Persistence | SQLite through `sqflite`, with `sqflite_common_ffi` on desktop. |
| State | `provider` and `ChangeNotifier`. |
| Navigation | Imperative `Navigator`. `go_router` is a dependency and is not used. |
| Location | `geolocator` position streams. |
| Maps and weather | Mapbox and OpenWeatherMap, called from the client. |
| Elevation | Open-Elevation, in batches, after a ride. A lookup, not a barometer. |
| Field encryption | AES-256-GCM for selected text fields. The database file is not encrypted. |
| UI lock | A PIN and optional biometrics through `local_auth`. |
| Backups | JSON export, optional passphrase, optional Google Sign-In and Drive upload. |

## Application gallery

The same release build, 1080×2400, on a Motorola Edge 40 running Android 15. Capture notes are in [screenshots/README.md](screenshots/README.md).

### Training

<p>
  <a href="screenshots/mobile/01-workout-dashboard.png"><img src="screenshots/mobile/01-workout-dashboard.png" alt="Workout dashboard with the current week and an in-progress session" width="220"></a>
  <a href="screenshots/mobile/02-active-workout.png"><img src="screenshots/mobile/02-active-workout.png" alt="Active push workout listing bench press, overhead press, and accessory work" width="220"></a>
  <a href="screenshots/mobile/03-set-logging.png"><img src="screenshots/mobile/03-set-logging.png" alt="Bench press logging screen with weight in kilograms and repetitions" width="220"></a>
  <a href="screenshots/mobile/04-workout-summary.png"><img src="screenshots/mobile/04-workout-summary.png" alt="Completed legs session with duration, volume, and per-exercise totals" width="220"></a>
  <a href="screenshots/mobile/05-workout-statistics.png"><img src="screenshots/mobile/05-workout-statistics.png" alt="Workout statistics with frequency and a 30-day volume chart" width="220"></a>
</p>

### Cycling

<p>
  <a href="screenshots/mobile/06-cycling-history.png"><img src="screenshots/mobile/06-cycling-history.png" alt="Session history including three completed rides with distance and average speed" width="220"></a>
  <a href="screenshots/mobile/07-ride-profile.png"><img src="screenshots/mobile/07-ride-profile.png" alt="Ride chart of speed and GPS elevation for a synthetic trace" width="220"></a>
</p>

Distance and speed on these rides are what the filtering pipeline produced from a synthetic trace. The elevation line is GPS altitude from that trace. The effort label is the training-load estimate, not a power-meter reading. The route map is not included: the capture build had no Mapbox token, and the map surface did not draw a route.

### Finance

<p>
  <a href="screenshots/mobile/08-finance-transactions.png"><img src="screenshots/mobile/08-finance-transactions.png" alt="Recent ledger transactions, including a transfer and ordinary expenses" width="220"></a>
  <a href="screenshots/mobile/09-finance-accounts.png"><img src="screenshots/mobile/09-finance-accounts.png" alt="Cash, checking, and euro balances derived from posted transactions" width="220"></a>
</p>

The account totals are the replay of posted activity. A pending expense in the ledger is not part of the checking balance.

### Notes and habits

<p>
  <a href="screenshots/mobile/10-notes.png"><img src="screenshots/mobile/10-notes.png" alt="Five fictional notes in the free notes list" width="220"></a>
  <a href="screenshots/mobile/11-habits.png"><img src="screenshots/mobile/11-habits.png" alt="Daily habits with the day's completed and remaining items" width="220"></a>
</p>

These are free notes. The vault was empty, and there is no light-theme frame.

## Testing and validation

The application source is not in this repository. The results below are from the examples in this tree, from the template widget test, and from the release build that produced the screenshots.

| Check | Result |
| --- | --- |
| Ledger example | 6 passed with `dart test` in `examples/ledger`. Dart 3.14.0. Integer minor units. Not the Axis money path. |
| Trace cleaner example | 4 passed with `dart test` in `examples/trace_cleaner`. Dart 3.14.0. Its own cutoffs. Not the Axis GPS filter. |
| Application widget test | 1 failed. The Flutter template test looks for the text "0" and does not exercise training, finance, or rides. |
| Release build | `flutter build apk --release` succeeded. Flutter 3.50.1. |
| Device demonstration | Motorola Edge 40, 1080×2400, Android 15. Frames in [screenshots/mobile](screenshots/mobile/). |
| Migration compatibility | Not run against historical database files. There is no migration fixture in the application. |
| Application CI | GitLab secret detection and SAST templates. No `flutter test` or `flutter build` step. |

## Technical documentation

- [Engineering case studies](docs/engineering-case-study.md)
- [Architectural decisions](docs/architectural-decisions.md)
- [Technical challenges](docs/technical-challenges.md)
- [Security and reliability](docs/security-and-reliability.md)
- [Deployment overview](docs/deployment-overview.md)
- [System overview](architecture/system-overview.md)
- [Data architecture](architecture/data-architecture.md)
- [Diagrams](architecture/diagrams/README.md)
- [Screenshots](screenshots/README.md)
- [Examples](examples/README.md)

## Copyright

Copyright © 2026 Adrian Penayo. All rights reserved.

This repository is not released under an open-source license. See [COPYRIGHT](COPYRIGHT).

Axis uses third-party software under those projects' own licenses, including Flutter, Dart, SQLite, and the packages named in the application manifest. Their names here are attribution, not a grant of rights to this repository.
