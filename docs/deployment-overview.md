# Deployment overview

Axis is a mobile application distributed as a Flutter build. It is not a server, and this case study does not describe a production cluster because there isn't one.

## What a build needs

- A Flutter SDK that satisfies the Dart constraint in the application manifest, `sdk: ^3.10.4`.
- Local configuration files for Mapbox and weather. The manifest's example files are the templates. The real files are gitignored in the application repository and are not part of this case study.
- No Axis backend, database server, or container.

A clean checkout of the application does not compile until those two configuration files exist. That was confirmed by the imports in the entrypoint and the ride screen, not by running a build. This environment has no Flutter SDK.

## What runs in CI

The application's GitLab pipeline includes the secret-detection and SAST templates. It does not run `flutter test` or `flutter build`.

## What "offline" means in practice

Once installed, the features that only touch SQLite work without a network. The first launch still needs a build that was produced with the map and weather configuration compiled in, because those imports are unconditional. After that, a missing network drops maps, weather, elevation lookup, catalog refresh, and Drive upload. It does not drop the local records.

## What this environment did not do

The application was not built, installed, or screenshot. Capture steps for a machine that has Flutter are in [screenshots/README.md](../screenshots/README.md).
