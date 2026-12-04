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

Axis is a local-first mobile application that brings strength training, cycling analytics, personal finances, notes, and habits into one personal workspace.

Built with Flutter, Dart, and SQLite, the application keeps its records on the device. Workout history, transactions, recorded rides, notes, and habits remain available without a dedicated application backend. There is no Axis server in this design. The phone is the system of record.

Maps, weather, elevation lookup, the exercise catalog, and optional Google Drive backups do need a network. The client calls those services directly. They are not an application backend, and a missing connection does not block logging a set, posting a transaction, or writing a note.

The architecture is organized around on-device persistence, derived balances and ride metrics, schema changes that keep existing data, and encryption of selected fields rather than the whole database.

<p>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white">
  <img alt="SQLite" src="https://img.shields.io/badge/SQLite-003B57?style=flat-square&logo=sqlite&logoColor=white">
</p>

## Features

The home screen has five areas: training, finance, notes, habits, and account. Cycling lives under training.

- **Strength training.** Sessions, exercises, sets, templates, personal records, training volume, streaks, and a fatigue heuristic. Warm-up sets stay out of volume.
- **Cycling.** A foreground location stream, distance and speed from the filtered trace, splits, climbs, an estimated power figure, and a later elevation lookup.
- **Personal finance.** Accounts in their own currencies, expenses, income, transfers, conversions, adjustments, and balances derived by replaying posted transactions.
- **Notes.** A vault for note text, with title and content encrypted before they are written.
- **Habits.** Daily habits, with a binary completion model in the current schema.
- **Local persistence.** One SQLite file, schema version 27, opened on the device.
- **Backup and restore.** A JSON snapshot of the tables, an optional passphrase around the backup file, and an optional upload to Google Drive.
- **Selective encryption.** Vault text and transaction descriptions and tags are encrypted. Amounts, dates, and the rest of the database are ordinary SQLite columns.

## Technology stack

| Area | Choice |
| --- | --- |
| Client | Flutter and Dart. The project constraint is Dart `^3.10.4`. |
| Persistence | SQLite through `sqflite`, with `sqflite_common_ffi` on desktop. |
| State | `provider` and `ChangeNotifier`. |
| Navigation | Imperative `Navigator`. `go_router` is declared and unused. |
| Location | `geolocator` position streams. |
| Maps and weather | Mapbox and OpenWeatherMap, called from the client when a ride needs them. |
| Elevation | Open-Elevation, in batches, after a ride. This is a lookup, not a barometer. |
| Field encryption | AES-256-GCM for selected text fields. The database file itself is not encrypted. |
| UI gate | A PIN and optional biometrics through `local_auth`. This locks the screen. It does not encrypt the file. |
| Backups | JSON export, optional passphrase, optional Google Sign-In and Drive upload. |
| Automated tests in the app | The stock counter widget test. It is not coverage of these features. |

## Architecture

```mermaid
flowchart TB
  UI[Flutter screens] --> Providers[ChangeNotifier providers]
  Providers --> Services[Feature services]
  Services --> DB[(SQLite axis.db)]
  Services --> Secure[OS secure storage]
  Services --> Ext["External services<br/>Mapbox and OpenWeatherMap<br/>Open-Elevation<br/>Exercise catalog<br/>Google Drive"]
```

Feature code asks a service. The service reads and writes SQLite. Providers hold what the screen is showing, including cached balances, and reload from the database. Secure storage holds the field-encryption key and the UI-lock verifier. External calls leave the phone only for maps, weather, elevation, the catalog, and Drive.

The longer view is in [System overview](architecture/system-overview.md) and [Data architecture](architecture/data-architecture.md). Diagrams are indexed in [architecture/diagrams](architecture/diagrams/README.md).

## Engineering highlights

**Balances are replayed, not stored.** Each account has one currency. A transaction row snapshots that currency and a positive amount. Posting replays posted and reconciled rows into the balance on screen. Pending rows stay out of that figure. Transfers move value between two accounts; conversions record both sides because the currencies differ. The columns are SQLite `REAL` and the arithmetic is Dart `double`. That is a real limitation next to integer minor units. The [ledger example](examples/ledger/README.md) uses integers on purpose, and it is not how Axis stores money. [Case study](docs/engineering-case-study.md#1-a-ledger-that-does-not-store-balances).

**Completing a workout is two writes.** The first transaction marks the session complete and replaces its drop sets. The second writes volume, exercise metrics, personal records, the streak, fatigue, and the session story. A crash between them leaves a completed session whose derived numbers are missing until something recomputes them. The two writes are not one atomic commit. [Case study](docs/engineering-case-study.md#2-finishing-a-workout-after-the-process-dies).

**A ride is a filtered trace plus a set of estimates.** The location API is asked for best accuracy, a 3 metre filter, and on Android a 2 second interval. That interval is a request, not a promise about how often fixes arrive. Distance uses `Geolocator.distanceBetween` on the samples that survive filtering. Estimated power comes from mass, gravity, gradient, and drag. It is not a power meter. Elevation comes from a network lookup, not a barometer. The recorder does not fill heart rate, even though the column exists. [Case study](docs/engineering-case-study.md#3-getting-useful-numbers-out-of-a-phone-gps-trace).

**Encryption stops at selected fields.** Vault title and content, and transaction descriptions and tags, are encrypted before insert. Account balances, amounts, dates, workout sets, and GPS points are ordinary columns. A backup file can be wrapped with a passphrase. None of this is full-database encryption, and there is no end-to-end path because there is no Axis server holding the other end. [Case study](docs/engineering-case-study.md#4-encrypting-selected-fields).

**Migrations change a database the user already has.** Version 27 is reached by creating missing tables, adding columns when they are absent, rebuilding a table and copying rows, deleting extra in-progress drafts before a partial unique index, and recalculating stored ride metrics. A failed upgrade would mean the existing file no longer opens. The path was read from the migration code. It was not executed against old database files. [Case study](docs/engineering-case-study.md#5-changing-the-schema-of-a-database-that-already-exists).

## Testing and validation

The checks below are what this repository actually contains and what was re-run while preparing it.

| Check | Result |
| --- | --- |
| Ledger example | `dart test` in `examples/ledger`. Integer minor-unit ledger. Not the Axis money implementation. |
| Trace cleaner example | `dart test` in `examples/trace_cleaner`. Fictional cutoffs. Not the Axis GPS thresholds. |
| Axis widget test | The Flutter template counter test. It does not exercise training, finance, or rides. |
| Migration tests | None in the application. Schema evolution was reviewed from the upgrade function only. |
| Application CI | GitLab secret detection and SAST templates. No `flutter test` or `flutter build` step. |

This environment does not have the Flutter SDK, and the application does not compile from a clean checkout because its map and weather configuration files are local and untracked. The application was not built or run here. Screenshot capture is a separate step, described in [screenshots/README.md](screenshots/README.md).

## Technical documentation

- [Engineering case studies](docs/engineering-case-study.md)
- [Architectural decisions](docs/architectural-decisions.md)
- [Technical challenges](docs/technical-challenges.md)
- [Security and reliability](docs/security-and-reliability.md)
- [Deployment overview](docs/deployment-overview.md)
- [System overview](architecture/system-overview.md)
- [Data architecture](architecture/data-architecture.md)
- [Diagrams](architecture/diagrams/README.md)
- [Screenshot capture plan](screenshots/README.md)
- [Examples](examples/README.md)

## Copyright

Copyright © 2026 Adrian Penayo. All rights reserved.

This repository is not released under an open-source license. See [COPYRIGHT](COPYRIGHT).

Axis uses third-party software under those projects' own licenses, including Flutter, Dart, SQLite, and the packages named in the application manifest. Their names here are attribution, not a grant of rights to this repository.
