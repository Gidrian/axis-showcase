# Security and reliability

This page describes the boundary the application implements. It is not a penetration test, and it does not claim a particular attack is impossible.

## What is protected

Vault note titles and contents, and finance transaction descriptions and tags, are encrypted with AES-256-GCM before they are written to SQLite. The key is kept in the platform secure store. A vault row that is still plaintext is encrypted when it is read.

A backup file can be wrapped with a passphrase. Upload to Google Drive is optional and uses the user's Google account.

The lock screen accepts a PIN and can offer biometrics through `local_auth`. While the lock is showing, the rest of the UI is not. Unlocking it does not decrypt the database file. The file was not encrypted as a whole.

## What is not protected

The SQLite file is ordinary application storage. Amounts, currencies, dates, categories, workout sessions, habit logs, and GPS traces are readable to anything that can read that file. There is no end-to-end encryption, because there is no Axis service holding a second key.

A backup exported without a passphrase is a JSON copy of the tables, including whatever the encrypted columns contain as ciphertext and everything else as plaintext.

Map, weather, elevation, catalog, and Drive requests leave the device. Their credentials, where the application has them, live in local configuration and are not part of this repository.

## Reliability of the writes that matter

| Write | What is committed together |
| --- | --- |
| Posting a transaction | The transaction row. Balances are not a second row. |
| Completing a workout | Session flag and drop sets, then derived statistics in a later transaction. |
| Saving a ride sample | The filtered trace the recorder accepted. |
| Restoring a backup | One transaction, with per-row errors caught inside it. Not a guarantee that every table matches the file. |
| Upgrading the schema | The `onUpgrade` steps. Ride-metric refresh logs failures and continues. |

## What this page leaves out

How the PIN is stored, how a backup key is derived, and the configuration of third-party credentials are deliberately not described here. Those notes are private. This repository does not claim that any of that handling has been changed.
