# Screenshots

The files in [`mobile/`](mobile/) are photographs of a release build. They are not mockups.

## Device

Motorola Edge 40, 1080×2400, 400 dpi, Android 15. The application was installed as `com.example.axis.demo`, separate from any other install. The theme on screen is the application's dark theme. PNG text chunks were removed before these files were added.

## Data

The database started empty. Records were written through the application's services, not by editing the SQLite file:

- A fictional profile, Alex Rivera.
- Push, pull, and legs templates, completed sessions over about four weeks, and one in-progress push session.
- Three rides from synthetic GPS loops. Distance, speed, and the elevation profile are what the ride pipeline produced from those points. The points are not a recorded personal route. Elevation on the summary is labeled GPS elevation. Open-Elevation was not called.
- Cash and checking in USD, and an everyday account in EUR. Balances on the accounts screen are the replay of posted rows. One pending expense is present and is outside that replay.
- Five habits with daily completion marks, and five free notes. The vault has no notes.

No personal backup, export, or credential file was loaded into this build.

## Frames

| File | What it shows |
| --- | --- |
| `01-workout-dashboard.png` | Training home: the week, recent volume, and the in-progress session. |
| `02-active-workout.png` | The in-progress push session and per-exercise progress. |
| `03-set-logging.png` | Weight and repetitions for a bench-press set. |
| `04-workout-summary.png` | A completed legs session, with duration and volume. |
| `05-workout-statistics.png` | Frequency and the 30-day volume chart. |
| `06-cycling-history.png` | Completed sessions, including the three rides. |
| `07-ride-profile.png` | Speed and GPS elevation for the longer synthetic ride. |
| `08-finance-transactions.png` | Recent ledger rows. |
| `09-finance-accounts.png` | USD and EUR balances. |
| `10-notes.png` | The five free notes. |
| `11-habits.png` | Today's habits. |

## Left out

The route map is not here. The capture build had placeholder Mapbox and weather configuration, and the map surface did not draw a route. Weather, the exercise catalog, and Google Drive were not used. There is no vault screenshot and no light-theme screenshot.
