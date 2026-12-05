# CLAUDE.md: Monnig Meteorite Gallery Tour App (Team 06)

This is the team's charter, the file the agent always reads. It holds project-wide rules and what the agent must not do. The detail lives in the documents it links to: **cite them, don't restate them.**

A Flutter app for Android and iOS that guides visitors through TCU's Monnig Meteorite Gallery: the gallery map, rooms and sections, exhibits, a searchable meteorite database, text-to-speech, and visitor preferences (English and Spanish). Release 1.0 has no server: content is bundled in the app, and nothing leaves the device (architecture §8.1).

## Where things are

| Path | What |
|---|---|
| `app/` | The Flutter project. **Run every `flutter`/`dart` command from here**, not the repository root. How to run it: [app/README.md](app/README.md). |
| `app/lib/<area>/` | Code split by use case area: `preferences/` (`PREF`), `speech/` (`TTS`), `collection/` (`DAT`), `tour/` (`TOUR`), plus `app/` (shell, theme), `shared/`, `l10n/`. |
| `app/assets/content/` | Bundled content JSON (meteorites, rooms, sections). `app/assets/images/` holds the meteorite pictures. |
| `app/tool/build_content.dart` | Generates `assets/content/` from `docs/data/`. **See the content warning below.** |
| `docs/requirements/` | The specification: `use-cases.md`, `business-rules.md`, `software-requirements-specification.md`, `project-glossary.md`, `OPEN-ISSUES.md`. |
| `docs/design/` | `architectural-design.md` (architecture-of-record), one design-of-record per area (`dat.md`, `pref.md`, `tour.md`, `tts.md`), and the template `design-of-record.md`. |
| `docs/traceability.md` | Links each use case to its design, code, tests, and release. |

## Commands

```sh
cd app
flutter pub get
flutter test                 # all tests; run targeted tests while building, the full suite before a PR
flutter analyze              # must say "No issues found!"
dart format .
flutter gen-l10n             # after changing an .arb file
```

## How work is done

- **Identifiers** follow the specification: `UC-<AREA>-<slug>`, `FR-*`, `BR-*`, `OI-*`, `KD-*`. Cite them; never restate what they say. Use the glossary's terms in code and UI text, with no synonyms.
- **Two stages per use case:** `/design <UC-ID>` writes the area's design-of-record and stops before any code. After a teammate merges that design, run `/clear` and then `/implement <UC-ID>`, which builds from the merged design. Don't design inside a build.
- **The specification is authoritative, not infallible.** When something is ambiguous, contradictory, or stale, ask or push back. Don't invent the missing detail.
- **Branches:** `feat/UC-<AREA>-<slug>` for builds, `design/<area>` for designs, `docs/<slug>` for documentation.
- **Pull requests** use `.github/PULL_REQUEST_TEMPLATE.md`. A PR needs **one approving review from a teammate who did not write it**.
- **Keep `docs/traceability.md` honest:** update a use case's row in the same branch that designs or builds it.

## Conventions (architecture §8.2)

The §8.2 rules are still marked Draft. Follow them anyway; the section has the reasons.

- **Error handling (§8.2.1):** only the repositories catch content-load failures, and they return a typed result. Screens show the shared error view with a retry control (`lib/shared/content_error_view.dart`). Missing fields show "[NOT INDICATED]" through the shared formatter (`lib/shared/not_indicated.dart`). Speech failures are typed (`noVoice`, `engineError`). Never show an exception's message.
- **Time (§8.2.2):** nothing reads the current time. Dates of find are stored as written.
- **Content (§8.2.3):** one JSON file per kind of record, with camelCase field names from SRS §7.2. Only `BundledMeteoriteRepository` and `BundledGalleryRepository` read the assets, and they return typed models. Screens ask the repositories, never the assets.
- **Code (§8.2.4):** Dart style, `flutter_lints`, and `dart format`. State uses **Provider only** (`KD-state-provider`). **Every UI string comes from l10n:** add the key to both `app_en.arb` and `app_es.arb`, and use no literals. **Every color and font comes from the theme** (`lib/app/theme.dart`). **Every control and image has a semantics label.**
- **Validation (§8.2.5):** parsing a model never throws on a missing or wrongly typed field. The field becomes empty.
- **Config and secrets (§8.2.6):** none in release 1.0. Signing keys and store credentials never go in the repo.
- **Logging (§8.2.7):** use `debugPrint` or `dart:developer` `log` only. No analytics, crash reporting, or other off-device service without a team decision.
- **Persistence (§8.2.8):** content is read-only and loaded once per launch. Preferences are saved only when the visitor confirms Settings.
- **Testing (§8.2.10):** unit tests for model parsing, the repositories, and preferences. Widget tests cover each use case's main flow and **every extension**. Build `MonnigApp` with the fakes (`FakeSpeechService`, `FakeMeteoriteRepository`, `FakeGalleryRepository`, `InMemoryPreferencesStore`); never use the real speech engine in a test. See `test/app_test.dart` and `test/support/collection_harness.dart`.
- **Real implementations are wired in one place:** `lib/main.dart`.

## ⚠️ Bundled content: don't regenerate until after the demo

`app/assets/content/meteorites.json` was **edited by hand for the demo**. Only the 26 described meteorites are marked on display, with room, section, and display numbers. It no longer matches `docs/data/`. **Do not run `dart run tool/build_content.dart`, and do not regenerate or overwrite `assets/content/`, until after the demo.** Ask first. Normally (app/README, `KD-bundled-content`) these files are generated from `docs/data/` and never hand-edited. Remove this section after the demo.

## The agent must not

- **Push to, or commit on, `main`.** Work on a branch, and every change arrives as a pull request.
- **Merge a pull request.** A teammate who did not write it reviews and merges.
- **Add a dependency** (a pub package or plugin) until a person has confirmed it exists and is the one meant.
- **Remove the `Co-Authored-By` trailer** from a commit.
