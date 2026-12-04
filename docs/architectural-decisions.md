# Architectural decisions

These records describe the choices in the Axis code: the context, the decision, and the trade-off that came with it.

## Local persistence, external services for the rest

**Decision.** SQLite on the device is the system of record. Mapbox, OpenWeatherMap, Open-Elevation, the exercise catalog, and Google Drive are called when a feature needs them.

**Why it fits.** Training, finance, notes, and habits have to work with no Axis server, because there isn't one. Maps and elevation cannot be invented locally.

**Alternative.** A backend that stores the same records would make multi-device sync natural and would move backups off a JSON file. It would also be a different system. Axis does not have that server, and the client does not pretend the third-party APIs are one.

## Replay balances instead of storing them

**Decision.** Account balances are the result of replaying posted and reconciled transactions. Pending is a separate total. The cache is rebuilt from rows.

**Why it fits.** Edits and backdated entries stay consistent with history, because history is the only copy.

**Alternative.** A stored balance is cheaper to read and can diverge from the rows. Integer minor units are the sounder arithmetic. Axis uses `REAL` and `double`. See the ledger case study.

## Staged workout completion

**Decision.** The session is marked complete, with stored volume cleared and drop sets replaced, in one transaction. Volume and per-exercise metrics follow in a second transaction. Personal records, the streak, fatigue, and the session story are written after that commit.

**Why it fits.** The durable fact is that the workout finished. The other numbers are functions of the sets. Committing the flag first means a kill during the later work cannot put the session back in progress.

**Alternative.** One transaction around the session, the metrics, the records, and the story would close the gaps between those writes. The implementation leaves the gaps. The next launch does not recompute a completed session whose derived columns are empty.

## Filtered traces, then estimates

**Decision.** Store the filtered moving trace and the paused trace. Compute distance with `Geolocator.distanceBetween`. Estimate power. Look up elevation. Leave heart rate null.

**Why it fits.** The phone produces a noisy stream. The ride screen needs a distance and a map, and it should not label a model as a meter.

**Alternative.** Persisting raw samples would allow refiltering later. Reading a power meter or a barometer would replace the estimates. Neither is what the recorder does.

## Selected fields, not the database file

**Decision.** Encrypt vault title and content, and transaction descriptions and tags, with AES-256-GCM. Leave the rest as ordinary SQLite. Offer a passphrase for the backup file.

**Why it fits.** The sensitive text stops being plaintext in the file. SQL can still sum amounts and list sessions.

**Alternative.** Encrypting the whole file would cover traces and amounts. Axis does not. The UI PIN locks the screen and does not change this boundary.

## Incremental migrations

**Decision.** `onUpgrade` creates missing tables, adds missing columns, rebuilds tables and copies rows, deletes extra in-progress drafts before new unique indexes, and recalculates stored ride metrics.

**Why it fits.** The file being migrated is the only copy of the data. sqflite runs `onCreate` and `onUpgrade` inside one exclusive transaction and writes the schema version in that same transaction after the callback returns. An error that leaves the callback rolls the upgrade back, and the stored version does not change.

**Trade-off.** The notes-title rebuild, the habits rebuild, the in-progress indexes, and the ride-metric refresh catch their own errors. A caught failure does not roll the upgrade back, so the version can advance with that step skipped or only partly applied. The upgrade was not executed against historical database files.

**Alternative.** Replacing the database on upgrade is simpler and discards the existing file. Axis does not do that.
