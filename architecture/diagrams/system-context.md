# System context

The phone owns the records. External services answer specific requests and never receive the SQLite file.

```mermaid
flowchart TB
  subgraph device [Device]
    App[Axis] --> DB[(SQLite)]
  end
  App --> Ext["External services<br/>Mapbox and OpenWeatherMap<br/>Open-Elevation<br/>Exercise catalog<br/>Google Drive"]
```

## Persistence boundary

```mermaid
flowchart LR
  subgraph features [Features]
    Train[Training]
    Ride[Cycling]
    Fin[Finance]
    Notes[Notes]
    Habits[Habits]
  end
  DB[(SQLite axis.db)]
  Sec[OS secure storage]
  Train --> DB
  Ride --> DB
  Fin --> DB
  Notes --> DB
  Habits --> DB
  Notes --> Sec
  Fin --> Sec
```

Training, rides, and habits write only SQLite. Notes and finance also read the field-encryption key from secure storage, and only for the columns they encrypt.

## Request path

```mermaid
flowchart LR
  Screen[Screen] --> Provider[ChangeNotifier]
  Provider --> Service[Feature service]
  Service --> SQL[SQLite]
  Provider -. cached balances .-> Screen
```

The cache is what the screen drew last. The transaction rows are the record. A balance on screen is discarded and rebuilt from those rows.

## Migration

```mermaid
flowchart TD
  Open[Open axis.db] --> Ver{Stored version}
  Ver -->|no file| Create[onCreate at version 27]
  Ver -->|older| Up[onUpgrade]
  Up --> Add[Create missing tables and columns]
  Add --> Rebuild[Rebuild tables that must change shape]
  Rebuild --> Clean[Prepare rows before new indexes]
  Clean --> Recalc[Recalculate stored ride metrics]
  Recalc --> Done[Database open]
  Create --> Done
```

`onUpgrade` does not replace the file. sqflite runs the callback in one transaction and stores the new version when the callback returns. A step that catches its own error can be skipped while the version still advances.
