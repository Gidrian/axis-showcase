# Flows

## Workout completion

The session is marked complete first. Volume commits in a second transaction. Records, the streak, and the story are written after that. The gap is the limitation in the case study.

```mermaid
sequenceDiagram
  participant UI as Session screen
  participant S as Workout service
  participant DB as SQLite
  UI->>S: Complete session
  S->>DB: Transaction 1 — mark complete, clear volume, replace drop sets
  DB-->>S: Committed
  S->>DB: Transaction 2 — volume and exercise metrics
  DB-->>S: Committed
  S->>DB: Personal records and streak
  S->>DB: Effort, fatigue, and session story
  S-->>UI: Session completed
```

If the process dies after transaction 1, the session is complete and its volume is still null. A failure while saving records or the story does not roll the volume write back.

## GPS

```mermaid
flowchart LR
  OS[Platform location stream] --> Rec[Recorder]
  Rec --> Filter[Accuracy and spike filter]
  Filter --> Store[Moving and paused traces]
  Store --> Dist[Distance and speed]
  Dist --> Ride[Ride row]
  Ride --> Elev[Elevation lookup]
  Ride --> Power[Estimated power]
  Elev --> Stats[Stored ride statistics]
  Power --> Stats
```

The stream is requested at best accuracy with a 3 metre distance filter. Android also sets a 2 second interval. That interval is what the application asks for. The platform does not guarantee a fix on that cadence.

Distance and speed are calculated from accepted samples. Power and training load are estimates. Elevation after the lookup is a network result. Heart rate is not filled in by the recorder.

## Finance

```mermaid
flowchart TD
  Edit[Edit transaction] --> Row[Insert or update the row]
  Row --> Status{Status}
  Status -->|pending| Pend[Counts as pending only]
  Status -->|posted or reconciled| Replay[Replay into account balances]
  Replay --> Cache[Replace the in-memory cache]
```

The row is the source of truth. The cache is replaced after a successful write. An account balance is not a column that the editor increments.

## Encryption boundary

```mermaid
flowchart TB
  subgraph encrypted [Encrypted before insert]
    Vault[Vault title and content]
    Desc[Transaction description and tags]
  end
  subgraph plain [Ordinary SQLite]
    Amt[Amounts, currencies, dates]
    Sets[Sets, templates, habits]
    GPS[Track points and ride stats]
  end
  Key[Key in OS secure storage] --> Vault
  Key --> Desc
  Wrap[Optional passphrase on a backup file]
```

The database file is not encrypted. A person who can read the file can read everything outside the encrypted columns, and can read those columns if they also have the key.

## Unlock

```mermaid
sequenceDiagram
  participant UI as Lock screen
  participant Auth as Local auth
  participant Store as Secure storage
  UI->>Auth: PIN or biometric
  Auth->>Store: Compare verifier
  Store-->>UI: Unlock for this process
```

Unlocking dismisses the lock UI. It does not decrypt the database, because the database was not encrypted as a file.

## Backup and restore

```mermaid
flowchart TD
  Read[Read tables] --> JSON[JSON snapshot]
  JSON --> Choice{Passphrase?}
  Choice -->|yes| Wrap[Wrap the file]
  Choice -->|no| File[Backup file]
  Wrap --> File
  File --> Up{Upload?}
  Up -->|Drive| Cloud[Google Drive]
  Up -->|local only| Disk[Save on device]
  Disk --> Restore[Restore]
  Cloud --> Restore
  Restore --> Tx[One SQLite transaction]
  Tx --> Rows[Apply rows, catch per-row errors]
  Rows --> Rides[Recalculate ride metrics]
```

The restore transaction is one transaction. Per-row errors are caught inside it, so a bad row does not by itself abort the rest. See the data architecture note for which tables are merged rather than replaced.
