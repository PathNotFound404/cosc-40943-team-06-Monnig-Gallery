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

### What to expect right now

- **The setup survey opens on every launch.** Preferences are kept in memory only until the real store is built, so they reset when the app restarts. Finish or Skip to reach the tabs.
- **Map, Database and Settings tabs.** Screens whose use cases are not built yet (Filter, On Display, meteorite details, Favorites, Similar, 3D model, Visitor information) still use `PlaceholderPage`, which shows chips with the `UC-*` ids still to build.
- **Works with the real content:** browsing and searching the 2,245 meteorites of the gallery catalog, the on-display list, rooms and sections, and Settings (language, text size, color mode; press Save to apply). Content is bundled in the app; see [Content](#content).
- **Listen makes no sound.** `FakeSpeechService` prints the text to the debug console instead (look for `FakeSpeechService:`), and the button still steps through Listen, Pause, Resume and Replay.
- To try Spanish, pick Español in the survey or in Settings, then press Save.

## Test

```sh
cd app
flutter test       # runs everything in test/
flutter analyze    # lints; should say "No issues found!"
```

In VS Code you can also open the **Testing** panel (flask icon) and run tests from there, or click **Run** above a `testWidgets(...)` line.

There is one test so far, `test/app_test.dart`. It starts the app in Spanish with the fakes, checks the tab labels, and checks that the Database tab lists the fake meteorites. Use it as the pattern for new widget tests: build `MonnigApp` with fakes, never the real speech engine (architecture §8.2.10).

The first `flutter test` after a fresh checkout can take a few minutes while it compiles; later runs take seconds.

## Layout

Code is split by use case area (architecture §4, §5.2):

| Folder | Area | What's there |
|---|---|---|
| `lib/app/` | — | `MonnigApp` (providers, theme, locale, text size), `HomeShell` (bottom nav: Map, Database, Settings), `AppTheme` |
| `lib/preferences/` | `PREF` | `VisitorPreferences`, `PreferencesStore`, `Preferences` (ChangeNotifier); Settings and setup survey screens |
| `lib/speech/` | `TTS` | `SpeechService`, `FakeSpeechService`, `ListenButton` |
| `lib/collection/` | `DAT` | `Meteorite`, `MeteoriteRepository`, `FakeMeteoriteRepository`; database screens |
| `lib/tour/` | `TOUR` | `Room`, `Section`, `GalleryRepository`, `FakeGalleryRepository`; map, room, section, exhibit, tour, visitor info screens |
| `lib/shared/` | — | `PlaceholderPage`, `NavTile` |
| `lib/l10n/` | — | `app_en.arb`, `app_es.arb` (gen-l10n; regenerate with `flutter gen-l10n`) |

## Fakes still in use

Real implementations are swapped in at one place, `lib/main.dart`:

- `InMemoryPreferencesStore` → a `shared_preferences` store (preferences are lost on restart until then, so the setup survey shows on every launch).
- `FakeSpeechService` → a `flutter_tts` implementation (`KD-flutter-tts`). The fake only prints what it would say.
- Content is real: `BundledMeteoriteRepository` and `BundledGalleryRepository` read the bundled JSON. `FakeMeteoriteRepository` and `FakeGalleryRepository` remain for tests.

Tests build `MonnigApp` with the fakes directly; see `test/app_test.dart`.

## Content

Meteorites, rooms and sections ship inside the app as JSON in `assets/content/` (`KD-bundled-content`). They are **generated** from `docs/data`; don't edit them by hand. After changing anything in `docs/data`, rebuild and commit the output:

```sh
cd app
dart run tool/build_content.dart
```

The script prints what it wrote and a list of warnings about the source data (conflicting names, descriptions that match no meteorite). Field names are the SRS §7.2 data dictionary's, so Firestore documents can use the same names in Spring (`KD-firestore`).

Every column of `docs/data` is kept, renamed to camelCase, with values as written ("Unknown" included). Each meteorite has summary fields taken from the catalog (name, class, `onDisplay`, ...), a `specimens` list holding every catalog row for it, and, if it has one, `description`, `picture` (the photo's file name, as text) and `descriptionRecord` (the descriptions file's other columns, which often disagree with the catalog). `onDisplay` is true only if a specimen says exactly "Yes".

Only `BundledMeteoriteRepository` and `BundledGalleryRepository` read these files. Screens ask the repositories, never the assets, so the Spring move to Firestore replaces those two classes and nothing else.

## Adding a string

Add the key to both `lib/l10n/app_en.arb` and `lib/l10n/app_es.arb`, then use `AppLocalizations.of(context).yourKey`. No literal interface text in screens (architecture §8.2.4).
