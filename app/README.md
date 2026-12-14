# Monnig Meteorite Gallery Tour App

The Flutter app for Android and iOS. Architecture: [docs/design/architectural-design.md](../docs/design/architectural-design.md).

## Run the app

The Flutter project is in this `app/` folder, not the repository root. Run every `flutter` command from here.

### First time

1. Install Flutter and Android Studio, then run `flutter doctor` and fix anything it marks with ✗ under Flutter or Android.
2. In Android Studio, open **Device Manager** and create an Android emulator (any recent Pixel works).
3. Get the packages:
   ```sh
   cd app
   flutter pub get
   ```

### From VS Code

1. Start the Android emulator (Device Manager in Android Studio, or `flutter emulators --launch <id>`).
2. In the status bar at the bottom right, pick the emulator as the device. **Not Windows or Chrome**: the app is set up for Android and iOS only.
3. If you opened the repository root rather than `app/`, VS Code needs a launch configuration that points into `app/`. Create `.vscode/launch.json` at the repository root (the folder is gitignored, so each person makes their own):
   ```json
   {
     "version": "0.2.0",
     "configurations": [
       { "name": "app", "cwd": "app", "program": "lib/main.dart", "request": "launch", "type": "dart" }
     ]
   }
   ```
   If you opened the `app/` folder itself, you don't need this.
4. Open **Run and Debug**, choose **app** in the dropdown, and press F5.

### From the terminal

```sh
cd app
flutter devices                   # list devices; note the emulator's id
flutter run -d emulator-5554      # use your emulator's id
```

While it runs: `r` hot reload, `R` hot restart, `q` quit.

### iOS

Building for iOS needs a Mac with Xcode. On a Mac, run `open -a Simulator`, then `flutter run` and pick the iPhone simulator. From Windows you can only run Android.

### What to expect

- **The setup survey opens on the first launch.** Your answers are saved on the device, so later launches go straight to the tabs. Settings can retake the survey or reset the preferences.
- **Map, Database and Settings tabs.** Map holds the gallery map, rooms, sections, exhibits and the self-guided tour. Database holds the meteorite list with search, filters, the On Display switch, meteorite details and favorites.
- **Some screens are still placeholders.** Visitor information, Similar meteorites and 3D model use `PlaceholderPage`, which shows the `UC-*` ids still to build.
- **Listen uses the device's text-to-speech engine.** On an emulator, install an English or Spanish voice in Android's text-to-speech settings if nothing plays.
- To try Spanish, pick Español in the survey or in Settings, then press Save.

## Test

```sh
cd app
flutter test       # runs everything in test/
flutter analyze    # lints; should say "No issues found!"
```

In VS Code you can also open the **Testing** panel (flask icon) and run tests from there, or click **Run** above a `testWidgets(...)` line.

Tests are in `test/`, one folder per area (`collection/`, `preferences/`, `speech/`, `tour/`, `shared/`). Widget tests build `MonnigApp` with the fakes, never the real speech engine (architecture §8.2.10). Start from `test/app_test.dart` and the harnesses (`test/support/collection_harness.dart`, `test/tour/tour_harness.dart`, `test/preferences/settings_harness.dart`).

The first `flutter test` after a fresh checkout can take a few minutes while it compiles; later runs take seconds.

## Layout

Code is split by use case area (architecture §4, §5.2):

| Folder | Area | What's there |
|---|---|---|
| `lib/app/` | — | `MonnigApp` (providers, theme, locale, text size), `HomeShell` (bottom nav: Map, Database, Settings), `AppTheme` |
| `lib/preferences/` | `PREF` | `Preferences` (ChangeNotifier), `PreferencesStore` and `SharedPreferencesStore`; Settings and setup survey screens |
| `lib/speech/` | `TTS` | `SpeechService`, `FlutterTtsSpeechService`, `ReadingSession`, `ListenButton`, playback controls, voice choice and speed |
| `lib/collection/` | `DAT` | `Meteorite`, `MeteoriteRepository`, search, filters, `Favorites`; database, detail and favorites screens |
| `lib/tour/` | `TOUR` | `Room`, `Section`, `GalleryRepository`, walking order; map, room, section, exhibit, tour, visitor info screens |
| `lib/shared/` | — | Content error view, "[NOT INDICATED]" formatter, localized text, `PlaceholderPage` |
| `lib/l10n/` | — | `app_en.arb`, `app_es.arb` (gen-l10n; regenerate with `flutter gen-l10n`) |

## Real implementations and fakes

`lib/main.dart` is the one place the real implementations are wired in:

| Interface | In the app | In tests |
|---|---|---|
| Preferences store | `SharedPreferencesStore` | `InMemoryPreferencesStore` |
| Favorites store | `SharedPreferencesFavoritesStore` | `InMemoryFavoritesStore` |
| Speech | `FlutterTtsSpeechService` (`KD-flutter-tts`) | `FakeSpeechService` |
| Audio interruptions | `DeviceAudioInterruptions` | `FakeAudioInterruptions` |
| Meteorites | `BundledMeteoriteRepository` | `FakeMeteoriteRepository` |
| Gallery | `BundledGalleryRepository` | `FakeGalleryRepository` |

## Content

Meteorites, rooms and sections ship inside the app as JSON in `assets/content/` (`KD-bundled-content`). They are **generated** from `docs/data`; don't edit them by hand.

> **Until after the demo:** `assets/content/meteorites.json` was edited by hand so that only the 26 described meteorites are on display, with room, section and display numbers. Don't run `build_content.dart` until then, or the edits are lost (see `CLAUDE.md`). After changing anything in `docs/data`, rebuild and commit the output:

```sh
cd app
dart run tool/build_content.dart
```

The script prints what it wrote and a list of warnings about the source data (conflicting names, descriptions that match no meteorite). Field names are the SRS §7.2 data dictionary's, so Firestore documents can use the same names in Spring (`KD-firestore`).

Every column of `docs/data` is kept, renamed to camelCase, with values as written ("Unknown" included). Each meteorite has summary fields taken from the catalog (name, class, `onDisplay`, ...), a `specimens` list holding every catalog row for it, and, if it has one, `description`, `picture` (the photo's file name, as text) and `descriptionRecord` (the descriptions file's other columns, which often disagree with the catalog). `onDisplay` is true only if a specimen says exactly "Yes".

Only `BundledMeteoriteRepository` and `BundledGalleryRepository` read these files. Screens ask the repositories, never the assets, so the Spring move to Firestore replaces those two classes and nothing else.

## Build a release APK

```sh
cd app
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`, with its SHA-1 fingerprint in `app-release.apk.sha1` beside it. Release 1.0 is signed with the debug key (`android/app/build.gradle.kts`), which is fine for installing by hand but not for an app store. Publish it as a GitHub release with the version from `pubspec.yaml` as the tag (for example `v1.0.0`).

## Adding a string

Add the key to both `lib/l10n/app_en.arb` and `lib/l10n/app_es.arb`, then use `AppLocalizations.of(context).yourKey`. No literal interface text in screens (architecture §8.2.4).
