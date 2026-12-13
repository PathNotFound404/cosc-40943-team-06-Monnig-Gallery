# Monnig Meteorite Gallery Tour App

A Flutter app for Android and iOS that guides visitors through the Monnig Meteorite Gallery. It has a gallery map, a self-guided tour, a searchable meteorite collection, and text-to-speech in English and Spanish.

Release 1.0 works fully offline. All content is bundled in the app, and nothing leaves the device.

Built by Team 06 for COSC 40943.

## Download

Get the Android APK from the [latest release](https://github.com/PathNotFound404/cosc-40943-team-06-Monnig-Gallery/releases/latest). Open it on an Android phone and allow installs from that source if Android asks. The release notes list what's included and what's known to be missing.

## Features

- **Gallery tour:** a gallery map of rooms and sections, the exhibits in each section, and a self-guided tour that walks the sections in order.
- **Meteorite collection:** browse, search, and filter the collection; show only meteorites on display; open a meteorite's details and photos; save favorites.
- **Text-to-speech:** listen to content in the selected language, with playback controls and adjustable voice speed.
- **Preferences:** a first-launch setup survey and a Settings screen for language (English or Spanish), text size, and color mode.

[docs/traceability.md](docs/traceability.md) gives the status of each use case.

## Repository

| Path | What |
|---|---|
| [`app/`](app/) | The Flutter project. How to run, test, and build it: [app/README.md](app/README.md). |
| [`docs/requirements/`](docs/requirements/) | The specification: use cases, business rules, SRS, glossary, and open issues. |
| [`docs/design/`](docs/design/) | The architecture and one design per use case area. |
| [`docs/traceability.md`](docs/traceability.md) | Links each use case to its design, code, tests, and release. |
| [`docs/data/`](docs/data/) | The source data for the bundled meteorite content. |

## Quick start

```sh
cd app
flutter pub get
flutter run        # with an Android emulator or phone connected
flutter test
```

All `flutter` commands run from `app/`, not the repository root. [app/README.md](app/README.md) has the full setup.

## Contributing

See [CLAUDE.md](CLAUDE.md) for the team's working rules. In short: work on a branch, open a pull request with the template, and get one approving review from a teammate who didn't write it.
