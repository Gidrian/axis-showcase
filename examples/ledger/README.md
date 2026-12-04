# Ledger example

A small integer ledger. Amounts are minor units (`int`). Posted and reconciled entries are replayed into a balance. Pending entries are excluded from that balance and included in a separate total. Transfers move an amount between two accounts and can charge a fee to the source. Conversions record an amount leaving one account and a different amount arriving in another.

This is not how Axis stores money. Axis uses SQLite `REAL` columns and Dart `double`. The example exists so the replay rules can be tested without the application and without any personal records.

## Run

From this directory, with a Dart SDK:

```bash
dart test
```

No credentials and no Flutter install are required. The package does not import the Axis application.
