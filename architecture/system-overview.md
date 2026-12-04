# System overview

Axis is a Flutter application with a single SQLite database on the device. Feature screens talk to `ChangeNotifier` providers. Providers call services. Services read and write the database. There is no Axis HTTP API and no second process that owns the data.

## What stays on the device

Recording a set, posting a transaction, writing a note, marking a habit, and saving a GPS sample are local writes. The home screen can show training, finance, notes, habits, and account from that file alone.

## What needs a network

| Call | When | What fails closed |
| --- | --- | --- |
| Mapbox | A ride screen asks for a map. | The map does not draw. The trace is still stored. |
| OpenWeatherMap | A ride asks for weather. | Weather is missing. The ride record remains. |
| Open-Elevation | After a ride, if elevation correction is on. | Stored elevation is left as the device reported it. |
| Exercise catalog | Search or fetch of an exercise. | Cached catalog entries still open. A first-time search does not. |
| Google Drive | The user exports a backup and chooses upload. | The JSON file can still be written locally. |

Those calls are the client talking to someone else's service. They are not an Axis backend.

## Process shape

A screen calls a provider, the provider calls a service, and the service writes SQLite. The same service reads the field-encryption key from secure storage when it touches an encrypted column. Navigation is the imperative `Navigator`. `go_router` is in the manifest and is not used. The diagrams for this path are in [system context](diagrams/system-context.md).

## Schema

`AppConstants.databaseVersion` is 27. Opening the database runs `onCreate` for a new file and `onUpgrade` when the stored version is lower. The upgrade function is a sequence of `if (oldVersion < N)` blocks. It is the only migration mechanism.

## What this document does not claim

The application was not built or run while this note was written. Behaviour below is taken from the service and database code, not from a live session.
