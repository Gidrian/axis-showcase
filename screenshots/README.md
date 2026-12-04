# Screenshot capture

This repository does not include application screenshots. The images are meant to be taken from a real build, on a machine that has the Flutter SDK, using fictional data. Do not add image links to the README until the files exist.

The capture below was not run in the environment that prepared this repository. That environment has no Flutter SDK, and the application repository does not contain `lib/config/mapbox_config.dart` or `lib/config/weather_config.dart`. Both are gitignored local files. Do not edit the private application to work around that. Do not restore a personal backup into the build you photograph.

## 1. Toolchain

Install Flutter from the Flutter website, or use an existing SDK. From the application directory:

```bash
flutter --version
dart --version
```

The manifest constraint is Dart `sdk: ^3.10.4`. Use an SDK that satisfies it. `flutter doctor` should show a usable Android toolchain if you are capturing on an emulator.

## 2. Isolated copy

Work on a copy so the private checkout, its local configuration, and its database stay untouched.

```bash
rsync -a --exclude .git --exclude build --exclude .dart_tool \
  /path/to/axis/ /tmp/axis-screenshots/
cd /tmp/axis-screenshots
```

Do not copy backup exports, OAuth client files, or environment files into this directory. If the copy already contains a database under the application support path, do not use it. The emulator will have its own empty store if you have not launched this application id on it before. Prefer a new emulator image.

## 3. Development configuration

Create the two gitignored files from the examples, with development credentials that are not the ones you use for a published build.

```bash
cp lib/config/mapbox_config.example.dart lib/config/mapbox_config.dart
cp lib/config/weather_config.example.dart lib/config/weather_config.dart
```

Fill in a Mapbox public token and an OpenWeatherMap key that you can revoke. Leave the exercise-catalog key empty unless you are pointing at a catalog you control. Do not paste production tokens into the copy, and do not commit the filled-in files.

If a screen requires Google sign-in for a screenshot, skip that screen. Drive upload is not one of the eight shots below.

## 4. Fresh data

Start from an empty database. Create records only through the UI, and only with fictional content.

- Accounts such as "Cash" and "Bank" in currencies you want to show, with round amounts you invent.
- A short workout: two exercises, a few sets, then complete it.
- A habit with a few marked days.
- Two notes whose text you would publish. No addresses, no real names.
- A ride from a synthetic trace. On the Android emulator, set a mock route in extended controls. Use a short loop that is not a place you ride and not your home. Do not import a GPX exported from the real application.

Delete and recreate anything that surprises you before you take the shot. The screenshot is the thing that will be public.

## 5. Run

```bash
flutter emulators
flutter emulators --launch <emulator-id>
flutter run
```

A phone-sized emulator is the right target. The interface is the application's own light and dark theme. Do not restyle it for the capture.

## 6. Frames

Take about eight screenshots, in this order:

1. Home, on the training or overview state, with the fictional data visible.
2. An active workout, mid-session, before completion.
3. Workout history or the statistics view after the session is completed.
4. A cycling summary for the synthetic ride.
5. The route map and the ride figures for that same ride.
6. Finance: the account list and a transaction list. Amounts must be the ones you typed.
7. Habits.
8. Notes, showing only the fictional notes.

If a screen cannot be reached without a service you have not configured, skip it and say so. Do not draw a stand-in.

## 7. Files

Capture at the emulator's native resolution. Crop only device chrome you do not want, and crop every shot the same way.

Strip metadata before the files enter this repository:

```bash
exiftool -all= -overwrite_original screenshots/*.png
```

Open each file and check it for a real place name, a real balance, a face, an account identifier, or a map that shows where you live. Reject the file if any of that is present.

Suggested names:

```text
screenshots/01-home.png
screenshots/02-active-workout.png
screenshots/03-workout-history.png
screenshots/04-ride-summary.png
screenshots/05-ride-route.png
screenshots/06-finance.png
screenshots/07-habits.png
screenshots/08-notes.png
```

## 8. Adding them to the README

When the files are in the repository, add a short "Product" section after the introduction badges. Point each image at a file that exists. A section with no files, or with links to files that are not committed, is worse than no section.

```html
<p>
  <img src="screenshots/01-home.png" alt="Axis home" width="280">
  <img src="screenshots/02-active-workout.png" alt="Active workout" width="280">
</p>
```

Keep alt text descriptive. Do not add a screenshot of the social preview card and call it the product. The card in `assets/github-social-preview.png` is repository metadata.
