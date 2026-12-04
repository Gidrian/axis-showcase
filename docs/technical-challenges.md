# Technical challenges

The difficulties below are the ones the implementation takes on.

## Money that has to add up later

Balances are derived. That removes a class of "the balance column drifted" bugs and introduces floating-point sums. Currencies are snapshotted on the row so a replay does not depend on the account's current currency, which the model treats as immutable without a database constraint. Fees reduce the source account only.

## A completion flag that races the derived data

The workout the user finished has to survive the app being killed. The completed flag is committed first. Volume follows in a second transaction. Records, the streak, and the story are written after that. Anything that assumes those columns exist for every completed session is reading a stronger guarantee than the write path offers.

## GPS that is a stream, not a series of truths

Distance filters, accuracy filters, and a requested sampling interval interact. The interval is not a delivery contract. Paused time has to be stored somewhere or it becomes fake distance. Power and elevation are easy to present as measurements and are not.

## A database that cannot be thrown away

Each schema version from the first install to version 27 may be sitting on a phone. sqflite applies `onUpgrade` in one transaction and advances the version when the callback returns. Steps that catch their own errors can leave that step skipped at the new version. Rebuild-and-copy is where a missed column becomes silent data loss. The partial unique indexes require a cleanup of in-progress drafts first, which deletes drafts on purpose.

## Restore that looks transactional

Restore opens one SQLite transaction. Errors on individual rows are caught inside it. Empty tables in the backup do not wipe local tables. Templates are merged. A version mismatch warns and continues, then ride metrics are recalculated. Callers should treat a restore as best-effort reconciliation with a snapshot, not as a rollback-or-all replacement of the file.

## A catalog and a map that are not the product

The exercise catalog, Mapbox, weather, and elevation are optional to the record and mandatory to particular screens. A clean checkout does not include the map or weather configuration files, so those screens do not compile until the files exist locally. That is a build constraint, not a runtime mode.
