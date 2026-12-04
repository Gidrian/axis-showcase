# Architectural decisions

These records describe choices visible in the Axis code. The "alternatives" lines are retrospective comparisons. They are not a claim that each option was prototyped.

## Local persistence, external services for the rest

**Decision.** SQLite on the device is the system of record. Mapbox, OpenWeatherMap, Open-Elevation, the exercise catalog, and Google Drive are called when a feature needs them.

**Why it fits.** Training, finance, notes, and habits have to work with no Axis server, because there isn't one. Maps and elevation cannot be invented locally.

**Alternative.** A backend that stores the same records would make multi-device sync natural and would move backups off a JSON file. It would also be a different system. Axis does not have that server, and the client does not pretend the third-party APIs are one.

## Replay balances instead of storing them

**Decision.** Account balances are the result of replaying posted and reconciled transactions. Pending is a separate total. The cache is rebuilt from rows.

**Why it fits.** Edits and backdated entries stay consistent with history, because history is the only copy.

**Alternative.** A stored balance is cheaper to read and can diverge from the rows. Integer minor units are the sounder arithmetic. Axis uses `REAL` and `double`. See the ledger case study.

## Two writes to complete a workout

**Decision.** The session is marked complete, and its drop sets are replaced, in one transaction. Volume, records, streak, fatigue, and the story are written in a second transaction.

**Why it fits.** The durable fact is the completed session. The other numbers are functions of it.

**Alternative.** A single transaction would remove the window where the session is complete and the derived columns are empty. That window is present in the implementation.

## Filtered traces, then estimates

**Decision.** Store the filtered moving trace and the paused trace. Compute distance with `Geolocator.distanceBetween`. Estimate power. Look up elevation. Leave heart rate null.

**Why it fits.** The phone produces a noisy stream. The ride screen needs a distance and a map, and it should not label a model as a meter.

**Alternative.** Persisting raw samples would allow refiltering later. Reading a power meter or a barometer would replace the estimates. Neither is what the recorder does.

## Selected fields, not the database file

**Decision.** Encrypt vault title and content, and transaction descriptions and tags, with AES-256-GCM. Leave the rest as ordinary SQLite. Offer a passphrase for the backup file.

**Why it fits.** The sensitive text stops being plaintext in the file. SQL can still sum amounts and list sessions.

**Alternative.** Encrypting the whole file would cover traces and amounts. Axis does not. The UI PIN locks the screen and does not change this boundary.

## Incremental migrations

**Decision.** `onUpgrade` creates missing tables, adds missing columns, rebuilds tables and copies rows, prepares rows before new indexes, and recalculates ride metrics on a best-effort basis.

**Why it fits.** The file being migrated is the user's only copy.

**Alternative.** Replacing the database on upgrade is simpler and discards that copy. Axis does not do that. The upgrade path was not executed against historical files.
