# Examples

Two small Dart programs, written for this case study. They do not import the Axis application, they do not read a database, and they do not need credentials.

| Example | What it illustrates | What it is not |
| --- | --- | --- |
| [ledger](ledger/README.md) | Replaying posted entries, including transfers and conversions, in integer minor units. | The Axis finance implementation, which uses `REAL` and `double`. |
| [trace_cleaner](trace_cleaner/README.md) | Dropping bad fixes before measuring distance. | The Axis GPS filter, its thresholds, or a recorded ride. |

Run each suite from its own directory with `dart test`. Results belong in the testing section of the repository README only after they have actually been run.
