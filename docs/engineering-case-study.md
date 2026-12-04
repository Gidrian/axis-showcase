# Engineering case studies

Five parts of Axis that carry real design weight: how balances are derived, how a workout is finished, how a GPS trace becomes ride statistics, which fields are encrypted, and how the SQLite file moves from one schema version to the next.

The comparisons with other approaches are retrospective. They are ways of reading the code that shipped. They are not minutes of a design review, and they are not a claim that each alternative was built and measured.

## 1. A ledger that does not store balances

### Problem

A personal ledger has to show what is in each account after income, expenses, transfers, currency conversions, and adjustments, including when some of those rows are still pending. The figure on screen has to match the stored transactions later, not only at the moment of entry.

### Constraints

- One account has one currency. The model treats that currency as fixed. The schema does not enforce it.
- Amounts are positive. The transaction type says which way the money moves.
- The currency is copied onto the transaction row, so a later display does not depend on rereading the account.
- Transfers touch two accounts in the same currency. Conversions record an amount out and an amount in, because the currencies differ.
- A fee reduces the source account. It is not posted to its own fee account.
- Status is `pending`, `posted`, or `reconciled`.

### Implementation

`BalanceCalculator` replays transactions. Posted and reconciled rows change the balance. Pending rows are counted separately and do not. An as-of balance stops at an effective date, so a later transaction does not rewrite an earlier figure.

The in-memory cache on the finance provider is the last replay the screen drew. After a successful write the cache is replaced from the database. Editing the cache without a row does not change history.

Amounts are SQLite `REAL` columns. The calculator uses Dart `double`. Descriptions and tags are encrypted. Amounts, currencies, categories, and dates are plaintext, which is what lets the replay run without decrypting the ledger.

### Why this fits

The user can correct a transaction and the balances follow, because nothing else is storing a second copy of "the balance." Historical screens stay stable as long as they replay with the same as-of rule.

### Alternatives

A stored balance column, updated on every post, is the usual alternative. It is faster to read and easier to get wrong: a crash between the transaction insert and the balance update leaves the two disagreeing, and a backdated edit has to unwind the column. Replay costs a scan of the account's rows, which for a personal ledger is a small table.

Integer minor units avoid binary rounding. The [ledger example](../examples/ledger/README.md) is that approach, written separately so the rounding behaviour can be tested. Axis does not do this. A balance that is a sum of `double` values can drift by fractions of a minor unit. For guaraníes, which have no subunit, the practical damage is smaller than for currencies with cents, and it is still the wrong representation for money.

### Trade-offs

Replay is simple and keeps one source of truth. Floating-point sums are not exact. Encrypted descriptions mean the ledger can be replayed by someone who can read the file, and the descriptions cannot. There is no separate fee account, so a fee is only visible as a reduction of the source.

### Validation

The replay rules were read from `BalanceCalculator` and the v2 finance service. They were not executed against personal data, and this case study does not include any. The example tests cover the integer design only. They are not a test of Axis.

## 2. Finishing a workout after the process dies

### Problem

A strength session is a document of exercises and sets, plus relational drop-set rows, plus a set of numbers derived from that document: volume, per-exercise metrics, personal records, a streak, a fatigue heuristic, and a short session story. Completion has to leave a durable "this workout happened" even if the process is killed while the derived numbers are being written.

### Constraints

- Warm-up sets are excluded from volume.
- One in-progress strength session at a time, enforced by a partial unique index on the open flag.
- Drop sets are rows, not only JSON, so they can be replaced as a set.
- Personal records and streaks depend on the completed session being visible to later queries.

### Implementation

Completion is two transactions.

1. Mark the session completed and replace its drop-set rows. Volume is left null in this write.
2. Write volume, exercise metrics, personal records, the streak, fatigue, and the story.

The session row is the completion boundary. Transaction 2 is subsequent processing. The code does not wrap both in a single transaction.

### Why this fits

The fact of the workout is the part the user cares about not losing. Derived numbers can be recomputed from the document. Splitting them keeps the completion write smaller.

### Alternatives

One transaction around the session, the drop sets, and every derived row would make completion atomic. It would also hold the write lock across record detection and streak updates. A job queued after completion would move the derived work off the UI isolate, at the cost of a second scheduler that this application does not have.

Doing all of the derivation inside the first transaction is the cleaner fix if a crash between the two writes turns out to matter. That was not how the method was written.

### Trade-offs

A kill, a thrown exception, or a full disk between the two commits leaves a completed session whose volume and records are missing. Later screens that trust those columns will under-count until something recomputes them. The design does not currently recompute on the next launch as a matter of course. That limitation is in the code. It is not described here as a fixed bug.

Fatigue is a heuristic from the session, not a physiological measurement. One-rep-max formulas exist in the tree and were not exercised by tests.

### Validation

The two-transaction sequence was read from the workout session service. No crash was injected, and no workout history is reproduced here.

## 3. Getting useful numbers out of a phone GPS trace

### Problem

A phone location stream is noisy, unevenly spaced, and full of points recorded while the rider is stopped. Distance, speed, climbs, and any training figure have to be computed from that stream without pretending the phone is a power meter or a barometer.

### Constraints

- The recorder asks for `LocationAccuracy.best` and a distance filter of 3 metres.
- On Android it also sets `intervalDuration` to 2 seconds and a foreground notification. The interval is a request to the platform. Fixes can arrive later, or not at all, when the device is saving power.
- iOS asks for background location updates with the same accuracy and distance filter.
- Moving and paused stretches are stored as separate traces.
- Heart-rate columns exist on the ride. The recorder writes null.

### Implementation

Incoming points are filtered on reported accuracy and on implausible speed, then smoothed. Distance is the sum of `Geolocator.distanceBetween` over the points that remain. Speed is derived from that distance and the timestamps, not copied from a single GPS speed field as the only source.

Splits and climbs are a second pass over the filtered trace. Estimated power uses the rider mass, gravity, the gradient, and a drag term. Training load has a heart-rate formula and a power formula. Because heart rate is null, the power branch is the one that runs. If elevation correction is enabled, the ride is sent to Open-Elevation in batches and the statistics are recomputed from the returned elevations.

A heatmap buckets points at about 0.0008 degrees, on the order of a hundred metres. It is a density picture, not the raw trace.

### Why this fits

The useful object is the filtered trace, not the raw stream. Keeping paused points separate stops traffic lights from inflating distance. Storing the trace means the statistics can be rebuilt after an elevation lookup.

### Alternatives

Keeping every raw sample would make later filter changes possible, and it would also store the noise the filter exists to drop. Axis stores the filtered moving and paused traces.

A barometric altimeter, where the phone has one, would be a measurement. The elevation path that shipped is an HTTP lookup. A paired power meter or heart-rate strap would replace the estimates. Neither is read by the recorder.

### Trade-offs

| Figure | Kind |
| --- | --- |
| Lat/lon samples that passed the filter | Measured by the platform location API |
| Distance and speed | Calculated from those samples |
| Splits and climbs | Calculated |
| Estimated power | Model, not a meter |
| Training load | Model, and not from heart rate |
| Elevation after correction | Lookup, not a barometer |
| Heart rate | Column present, value not recorded |

The 2 second Android interval must not be read as "a point every 2 seconds." Filtering drops points, so the stored trace is coarser than the request.

### Validation

The sampling arguments, the distance call, the null heart-rate write, and the elevation client were read from the ride services. No ride was recorded in this review, and no personal trace is included. The [trace cleaner example](../examples/trace_cleaner/README.md) uses its own cutoffs so the filter shape can be tested without the Axis thresholds or any real route.

## 4. Encrypting selected fields

### Problem

Notes and transaction descriptions are the sensitive text. Workout sets, GPS points, amounts, and dates are what the features have to query, sort, and sum. Encrypting the whole database would hide the text and would also make those queries the application's problem. Encrypting nothing would leave the text in the SQLite file.

### Constraints

- The database is a normal file in application storage.
- The UI can be locked with a PIN and optional biometrics. That lock is a gate in the widget tree.
- A backup is a JSON extract. It can be wrapped with a passphrase. It can also be left as plaintext JSON.
- There is no Axis server, so there is no end-to-end path to define.

### Implementation

Vault title and content are encrypted with AES-256-GCM before insert. A leftover plaintext vault row is encrypted on read. Transaction descriptions and tags get the same treatment. The key lives in the platform secure store (`flutter_secure_storage`).

Everything else — amounts, currencies, dates, categories, sets, habits, track points, ride statistics — is an ordinary column.

The passphrase path wraps the backup file. It does not change how the live database is stored.

### Why this fits

The fields that are painful to leak in a backup or a copied file are exactly the ones encrypted. The fields the ledger and the training screens have to scan stay queryable in SQL.

### Alternatives

Full-database encryption, such as SQLCipher, would cover GPS traces and amounts as well as notes. It would also mean the backup story, desktop FFI builds, and migration code all sit on an encrypted file. That is a different product. Axis did not take it.

Encrypting only on the way to Drive, and leaving the local file plaintext, would not protect a device backup made outside the app. Field encryption covers the local file and a plaintext JSON export of those columns. A passphrase-wrapped backup covers the rest of the JSON only when the user sets one.

### Trade-offs

Someone who can read the SQLite file learns the shape of training, the track, and the amounts. They do not learn vault text or transaction descriptions without the key. Someone who can read secure storage as well gets the key. The UI lock is not a substitute for that: dismissing the lock screen does not decrypt a file that was never encrypted as a whole.

This note does not describe how the PIN verifier or the backup key is derived. Those details belong in a private remediation note, not in a public architecture page. Nothing here claims that derivation has been changed.

### Validation

The encrypted columns were identified from the vault and finance services. No ciphertext was produced for this document, and no key material is included.

## 5. Changing the schema of a database that already exists

### Problem

The file on the device is already at some version between the first release and 27. An upgrade that drops the file and starts over would throw away workouts, rides, transactions, and notes. The upgrade has to move whatever version it finds to 27 without that.

### Constraints

- `onCreate` builds a current file. `onUpgrade` runs only when `oldVersion` is lower.
- Each step is gated by `if (oldVersion < N)`, so a file already past that step does not repeat it.
- Some tables gain columns. Some change shape enough that `ADD COLUMN` is not enough.
- New partial unique indexes are only valid if the existing rows already satisfy them.
- Stored ride metrics from older builds need a refresh after the trace columns change.

### Implementation

| Strategy | Where it shows up |
| --- | --- |
| `CREATE TABLE IF NOT EXISTS` | Tables added after the first version |
| Read `PRAGMA table_info`, then `ADD COLUMN` | Columns added to a table that can keep its rows in place |
| Create a new table, copy, drop, rename | Notes title becoming nullable, habits moving to a binary log |
| Delete rows that would violate the new index, then create it | One open strength session and one open ride. Older in-progress drafts are deleted. The newest is kept. |
| Recompute derived ride columns after the structural change | Best-effort. A failure is logged and the upgrade continues. |

Version 26 adds the paused trace. Version 27 adds drop-set entries. The current constant is 27.

### Why this fits

Phone databases are not migrated by an operator with a backup window. The only copy of the data is the file being migrated. Incremental steps that copy rows forward are the approach that preserves it. Replacing the file is the approach that destroys it.

### Alternatives

Shipping a new file and importing a backup would also move data, and it depends on the user having just exported one. They usually have not. A destructive `onUpgrade` that drops tables is shorter to write and unacceptable for this kind of application.

Expand-contract migrations, with a version that writes both shapes before reading the new one, are easier to roll back. The upgrade function does not keep the old shape around. A failed upgrade on device is a file that may already be partly rewritten. SQLite runs each statement in its own implicit transaction unless the code opens one. The upgrade function was not reviewed as a single transaction around every version step.

### Trade-offs

Conditional column adds are safe when the column is nullable or has a default, and easy to get wrong when later code assumes every row was backfilled. Table rebuilds copy only the columns the migration lists. A forgotten column is data loss at upgrade time, which is why the copy list is the risky part of those steps.

The ride recalculation is explicitly best-effort. Users can end an upgrade with a new schema and stale ride figures if that step throws.

Deleting extra in-progress drafts is intentional data loss of drafts, chosen so the unique index can be created. Completed sessions are not the rows that index targets.

Foreign-key clauses are present in the schema text. The open path that was reviewed does not turn `PRAGMA foreign_keys` on.

### Validation

The strategies above were read from `onUpgrade`. They were not run against old database files, and there is no migration test in the application. Compatibility is an argument from the shape of the code, not a result from a fixture at version 1.

## Where the decisions are written up

[Architectural decisions](architectural-decisions.md) restates the same choices as short decision records, with the same limit: they describe the code, they do not invent a meeting.
