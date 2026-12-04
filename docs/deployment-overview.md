# Deployment overview

Axis is a mobile application distributed as a Flutter build. There is no Axis server in this design.

## What a build needs

- A Flutter SDK that satisfies the Dart constraint in the application manifest, `sdk: ^3.10.4`.
- Local configuration files for Mapbox and weather. The manifest's example files are the templates. The real files are gitignored in the application repository and are not part of this case study.
- No Axis backend, database server, or container.

A clean checkout of the application does not compile until those two configuration files exist. The entrypoint and the ride screen import them unconditionally.

## What runs in CI

The application's GitLab pipeline includes the secret-detection and SAST templates. It does not run `flutter test` or `flutter build`.

## What "offline" means in practice

Once installed, the features that only touch SQLite work without a network. A missing network drops maps, weather, elevation lookup, catalog refresh, and Drive upload. It does not drop the local records.

## Demonstration

A release build was installed on a Motorola Edge 40 running Android 15. The screenshots in [screenshots/mobile](../screenshots/mobile/) are from that build, using fictional data. The map was not captured. The build had no Mapbox token, and the map surface did not draw a route.
