# Data architecture

One file, `axis.db`, holds the tables. The paragraphs below name the tables that the five case studies depend on. Column types are the SQLite types the migration code creates.

## Training

A workout session is a row plus a JSON document of exercises and sets. Drop sets are also relational rows. Completing a session first commits the completed flag, a null volume, and the drop-set rows. A second transaction writes volume and per-exercise metrics. Personal records, the streak, fatigue, and the session story are written after that commit.

`workout_templates` stores reusable sessions. Habit rows use the current binary completion model: a habit is done for a day or it is not.

Partial unique indexes keep a single in-progress strength session and a single in-progress ride. The migration that adds those indexes deletes older in-progress rows first and keeps the newest.

## Finance

An account has a type (`cash`, `debit`, `credit`, `bank`, `crypto`) and one currency. The model treats that currency as fixed. There is no database constraint that would reject a change.

A transaction has a type (`expense`, `income`, `transfer`, `conversion`, `adjustment`), a status (`pending`, `posted`, `reconciled`), a positive amount, and the currency copied onto the row at write time. Transfers reference two accounts. Conversions store the amount leaving one currency and the amount arriving in the other. A fee is subtracted from the source account. The fee is not posted to a separate fee account.

Amounts are `REAL`. The balance calculator uses Dart `double`. Nothing in the finance path converts to integer minor units.

Descriptions and tags are encrypted strings. Amounts, currencies, account ids, categories, and dates are plaintext, which is what makes a balance replay possible without decrypting every row.

## Cycling

A ride stores the moving trace and, separately, the paused trace. Samples are the platform location points that passed the recorder's filter. Derived figures — distance, speed, splits, climbs, estimated power, training load — are computed from that trace and written back onto the ride.

Heart-rate columns exist. The recorder writes null. Training load therefore takes the branch that does not use heart rate.

Elevation can be replaced later by an Open-Elevation response. That value is a lookup result, not a barometer reading.

## Notes

A vault note stores title and content as ciphertext. A plaintext row left from an earlier version is encrypted when it is next read.

## Relationships

```mermaid
erDiagram
  ACCOUNT ||--o{ TRANSACTION : posts
  WORKOUT_SESSION ||--o{ DROP_SET : contains
  WORKOUT_SESSION ||--o{ PERSONAL_RECORD : may_set
  RIDE ||--o{ TRACK_POINT : samples
  HABIT ||--o{ HABIT_LOG : day
  VAULT_NOTE {
    string title_ciphertext
    string content_ciphertext
  }
  TRANSACTION {
    string description_ciphertext
    string tags_ciphertext
    real amount_plaintext
  }
```

Foreign-key clauses appear in the schema. The open path that was reviewed does not issue `PRAGMA foreign_keys = ON`, so those clauses are not enforced unless some other connection turns the pragma on.

## Backup shape

A backup is a JSON document: metadata, then a table name mapped to its rows. Restore applies the rows inside one SQLite transaction. Errors on individual rows are caught inside that transaction, so a bad row does not roll the restore back. An empty table in the backup does not clear the local table. Workout templates are merged rather than replaced. A schema version mismatch warns and continues. After the transaction commits, stored ride metrics are recalculated. If that recalculation throws, the restored rows are already committed.

That is a best-effort restore. It does not make the file a byte-for-byte copy of the backup.
