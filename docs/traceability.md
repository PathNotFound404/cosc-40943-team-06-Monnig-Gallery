# Traceability Matrix

**Project:** Monnig Meteorite Gallery Tour App
**Team:** 06
**Version:** 0.1
**Last checked:** 2026-11-30, drafted and checked by Claude (agent) for Cody Pinkston; every link still needs a human check against the other document

---

_**How to use this template.** Instructions appear in italic square brackets. Fill in underneath them and leave them in place until the document is stable._

_**What this file is.** The map of your project, from the reason something exists to the thing that does it. Every other document owns its own contents; this one owns the **links between them**, so nobody has to restate anything to find out what connects to what._

_**Why it exists before any code does.** The question it answers in week 4 is "did we specify everything we promised, and nothing we did not?" The question it answers in week 12 is "this broke, what was it supposed to do, and who asked for it?" Those are the same question, and the file that answers the second one is the file you started in week 4. Starting it later means reconstructing links from memory, which is the same work done worse._

_**It grows.** Week 4 fills in the first two tables. Week 8 adds the third, which links each use case to its design, code, and tests and carries your release plan._

_**Run the checks by hand this week.** Each table below ends with two checks. They are cheap, and they fail loudly. Hand the whole file to your agent and ask it to run them, then verify what it tells you, because a check reported as passing by the thing that also wrote the table is not evidence._

---

## 1. Feature to use case area

_[Your vision and scope lists product **features** (`FEAT-<slug>`), each a capability a stakeholder can see. Your use case file groups behavior into **use case areas** (`UC-<AREA>-*`). This table connects them, and it is where **business objectives attach**: the objective hangs on the feature, and every use case underneath inherits it. That is why the objective is named here once, rather than repeated on forty use cases._

_Features and areas are deliberately many-to-many. A feature that lands on exactly one area is probably too narrow, and a feature that reads "create, edit, and delete X" is a list of use cases wearing a feature's clothes._

_Project Pulse's worked example was removed when this table was filled in.]_

| Feature | Business objectives | Use case areas |
|---|---|---|
| `FEAT-accessibility-settings` | `BO-accessability`, `BO-language-options` | `PREF` |
| `FEAT-audio-tts` | `BO-accessability` | `TTS`, `PREF` (captions) |
| `FEAT-exhibit-content` | `BO-tour`, `BO-display-collection` | `TOUR`, `DAT` (on-display items) |
| `FEAT-collection-search` | `BO-display-collection` | `DAT` |
| `FEAT-translation` | `BO-language-options` | `PREF`, `TTS`, `DAT` |
| `FEAT-section-screens` | `BO-tour` | `TOUR` |
| `FEAT-scavenger-hunt` | `BO-interactive-components` | (none yet; out of MVP) |
| `FEAT-quizzes` | `BO-interactive-components` | (none yet; out of MVP) |
| `FEAT-find-map` | `BO-interactive-components` | (none yet; out of MVP) |
| `FEAT-videos-games` | `BO-interactive-components` | (none yet; out of MVP) |
| `FEAT-content-administration` | (enabling, serves no objective directly) | `ADM` |

`BO-store-release` is attached to no feature: it is met by publishing the app, not by a capability a visitor sees.

_[An enabling feature that serves no measurable objective on its own says so, as the second row does. That is different from forgetting to fill the column in.]_

**Checks.**

1. **Every feature has at least one area.** A feature with none means your vision promises something nobody has specified.
2. **Every area is reached by a feature.** An area no feature points at means you have use cases no stakeholder asked for.

**Check results (2026-11-30).**

1. **Fails for four features, as expected.** `FEAT-scavenger-hunt`, `FEAT-quizzes`, `FEAT-find-map`, and `FEAT-videos-games` have no use cases. All four are out of MVP scope (vision and scope §4.3). `UC-TTS-narrate-activities` narrates their activities, but it belongs to `TTS`, so no area is theirs yet.
2. **Passes.** `PREF`, `TTS`, `DAT`, `TOUR`, and `ADM` are each reached by at least one feature. `ADM` is reached by `FEAT-content-administration`, added to vision and scope §4.2 on 2026-11-30.
3. **Related, not a check failure.** Vision and scope §4.3 still lists `FEAT-section-screens` as out of the MVP, but `OI-25` and `OI-32` put section browsing and the gallery map in release 1.0. §4.3 also does not yet say whether `FEAT-content-administration` (the separate admin portal, `OI-11`) is in the MVP.

---

## 2. Business rule to what enforces it

_[A business rule is a property of your client's business, so it has no implementation of its own. What it has is a set of requirements that enforce it, and this table is how you find them. Rules are **cited, never restated**: the rule's text lives in `business-rules.md` and nowhere else, and this table holds only the identifier and the links._

_The **Source** column is duplicated here from `business-rules.md` on purpose, and it is the one exception in this file. It is the column reviewers and clients actually read, and a rule whose source is one click away is a rule nobody checks._

_Project Pulse's worked example was removed when this table was filled in.]_

| Business rule | Source | Enforced by |
|---|---|---|
| `BR-accessibility-standard` | Heather Stepp, interview §2 and §3, 2026-10-30; minutes 2026-11-02 | `UC-PREF-first-launch-survey`, `UC-PREF-customize-visual-preferences`, `UC-PREF-retake-setup-survey`, `UC-PREF-toggle-captions`, `UC-TTS-control-playback`, `UC-TTS-listen-to-content`, `UC-TTS-voice-speed`, `UC-TTS-narrate-activities`, `UC-TTS-play-in-selected-language`, `UC-DAT-browse-database`, `UC-DAT-search-database`, `UC-DAT-filter-database`, `UC-DAT-view-meteorite`, `UC-DAT-save-favorite`, `UC-DAT-view-favorites`, `UC-DAT-view-on-display-items`, `UC-TOUR-browse-gallery-section`, `UC-TOUR-view-gallery-map`; SRS `USE-accessibility-standard` |
| `BR-only-admin-can-edit-database` | Minutes 2026-11-02 and 2026-10-21 (team, not yet confirmed by the client) | `UC-DAT-browse-database`, `UC-DAT-search-database`, `UC-DAT-filter-database`, `UC-DAT-view-meteorite`, `UC-DAT-save-favorite`, `UC-DAT-view-favorites`, `UC-DAT-view-on-display-items`, `UC-TOUR-browse-gallery-section`, `UC-TOUR-view-gallery-map`, `UC-ADM-log-in`, `UC-ADM-update-content`; SRS `FR-CONTENT-visitor-read-only`, `SEC-admin-authenticated` |
| `BR-permanent-exhibit` | 10/15 kickoff brief (interview §7); minutes 2026-10-21 | `UC-DAT-view-on-display-items`, `UC-TOUR-browse-gallery-section`, `UC-TOUR-view-gallery-map`, `UC-TOUR-take-self-guided-tour`, `UC-TOUR-view-exhibit`, `UC-ADM-update-content`; SRS `MNT-content-update` |
| `BR-monnig-branding` | Heather Stepp, interview §9, 2026-10-30 | `UC-PREF-first-launch-survey`, `UC-PREF-customize-visual-preferences`, `UC-PREF-retake-setup-survey`, `UC-ADM-log-in`; SRS `CO-monnig-branding` (and `UI-branding`) |
| `BR-no-tcu-affiliation` | Heather Stepp, interview §9, 2026-10-30; minutes 2026-11-02 | SRS `CO-monnig-branding`; SRS §11 (app store listings) |
| `BR-monnig-funds-costs` | Heather Stepp, interview §9, 2026-10-30 | `UC-TTS-listen-to-content`; SRS `CO-client-funded-services` |
| `BR-group-size-split` | Heather Stepp, interview §7, 2026-10-30; minutes 2026-11-02 | SRS `SCA-group-concurrency` |
| `BR-no-gallery-photography` | Heather Stepp, interview §5 and §9, 2026-10-30 | SRS `CO-no-in-gallery-photography` |
| `BR-visitor-survey-data` | Heather Stepp, interview §3 and §9, 2026-10-30; minutes 2026-11-02 | SRS `FR-SURVEY-optional`, SRS §7.3. The survey is not in release 1.0 (`OI-10`), so neither ships in 1.0. |
| `BR-final-signoff` | Heather Stepp, interview §12, 2026-10-30; minutes 2026-11-02 | SRS §11 (Approval). A release process, not software behavior. |
| `BR-guided-tour-window` | Heather Stepp, interview §4, 2026-10-30 | None, deliberately (`OI-57`) |
| `BR-grant-timeline` | Heather Stepp, interview §9, 2026-10-30 | None, deliberately (`OI-58`) |

**Checks.**

1. **Every rule is enforced by something.** A rule with an empty third column is a policy your software ignores. That may be the right answer, and it is only the right answer if you decided it on purpose. Write the decision in `OPEN-ISSUES.md` rather than leaving the cell blank.
2. **Every requirement that cites a rule cites one that exists.** Search your use cases and specification for every `BR-` identifier and confirm each one is defined in `business-rules.md`. This is the check that catches a draft citing `BR-late-penalty` because a late penalty is the kind of thing a course usually has. A generated document cites plausible identifiers with complete confidence, and nothing else in your process will notice.

**Check results (2026-11-30).**

1. **Passes.** Every rule has at least one enforcing requirement, or a recorded decision that none is needed (`OI-57`, `OI-58`). Two rows deserve a second look. `BR-visitor-survey-data` is enforced only by requirements that are not in release 1.0. `BR-final-signoff` is enforced by a process, not by the app.
2. **Passes for the use cases and the specification.** Every `BR-` identifier they cite is defined in `business-rules.md`. **One dangling reference inside `business-rules.md` itself:** the note on `BR-only-admin-can-edit-database` mentions `BR-database-access`, which is not defined anywhere. Either define it or reword the note.

---

## 3. Use case to design, code, and test (week 8)

_[In week 8 the spine extends past the use case: **business objective → feature → use case area → use case → design → code → test.** This table has one row per use case, plus one row per non-use-case FR (`FR-<AREA>-<slug>`) that needs building. Add a row the day a use case is written, not the day it is built._

_**Build** and **Verify** are two separate states, so that a use case which is built but untested stays visibly unverified rather than being absorbed into a single "done":_

- _Build: `❌ Not started`, `📐 Designed` (its design pull request merged), `🟡 In progress`, `✅ Built`. It says nothing about tests._
- _Verify: `✅ Verified` (tests cover the main flow and every extension, and pass), `🟡 Partial` (the Tests cell names the gap), `🔎 None`, or left blank while there is nothing built to verify._

_**Release** is your **release plan**: the release the row's code ships in. It tracks the build only; a shipped row with missing tests keeps its Release, and the gap shows in Verify. Use `v0.1.0` (the proving slice, Checkpoint 2), `v0.2.0` (Checkpoint 3), `v1.0.0` (the December MVP), `Spring`, or `Out`. Every row has one by Checkpoint 2; an empty cell is work nobody planned. Place rows by risk first, then by what your client needs first, then by dependency, and change a Release cell only by pull request, saying why. Your client's agreement on scope by feature stays in vision and scope's MVP Scope section; this column carries it down to use cases. How to forecast from it: [Process and Planning](https://washingtonwei.github.io/cosc-40943/modules/process-and-planning/#46-from-estimates-to-a-release-plan)._

_Project Pulse's worked example was removed when this table was filled in.]_

| Use case or FR | Build | Verify | Release | Design | Code | Tests |
|---|---|---|---|---|---|---|
| `UC-DAT-browse-database` | ✅ Built | 🟡 Partial | `v0.1.0` | [design/dat.md](design/dat.md#uc-dat-browse-database-browsing-the-meteorite-list) | `app/lib/collection/screens/database_screen.dart`, `meteorite_list_item.dart`, `meteorite_repository.dart` (`BundledMeteoriteRepository`), `meteorite.dart` (`compareForList`), `app/lib/shared/` | `app/test/collection/database_screen_test.dart` (main, 3a, 3b, 5–6/6b, 8a, \*a, \*b, header in every state), `meteorite_list_item_test.dart` (3c1, 4a, accessibility), `bundled_meteorite_repository_test.dart` (sort order, 3a, 3b, 3c, full collection). Gap: the Import row is not built (design's import not built), and the suite has not yet been run in CI |
| `FR-DATA-load-failure` | 📐 Designed |  | `v0.1.0` | [design/dat.md](design/dat.md) |  |  |
| `FR-DATA-missing-field` | 📐 Designed |  | `v0.1.0` | [design/dat.md](design/dat.md) |  |  |
| `FR-CONTENT-visitor-read-only` | ❌ Not started |  | `v0.1.0` |  |  |  |
| `FR-CONTENT-no-visitor-account` | ❌ Not started |  | `v0.1.0` |  |  |  |
| `UC-DAT-view-meteorite` | ✅ Built | 🟡 Partial | `v0.2.0` | [design/dat.md](design/dat.md#uc-dat-view-meteorite-viewing-one-meteorite) | `app/lib/collection/screens/meteorite_detail_screen.dart`, `photo_gallery.dart`, `full_screen_photo_page.dart`, `app/lib/collection/found_date.dart`, `catalog_terms.dart`, `meteorite.dart` (`composition`) | `app/test/collection/view_meteorite_test.dart` (main, 3a, 3b, 3c, 4a, 4c, 4d, 5a–5d, 5f, \*a, \*b, text scaling; 5e is in `save_favorite_test.dart`), `found_date_test.dart` and `catalog_terms_test.dart` (3c, parsing). Gap: the Import row is not built; 2a and 2b are Spring-only (`KD-firestore`); 4b needs a 3D scan (`OI-27`); no manual screen-reader or device pass yet (§8.2.10) |
| `UC-DAT-search-database` | ✅ Built | 🟡 Partial | `v0.2.0` | [design/dat.md](design/dat.md#uc-dat-search-database-searching-the-meteorite-list) | `app/lib/collection/meteorite_search.dart`, `screens/meteorite_search_field.dart`, `screens/database_screen.dart`, `app/lib/app/home_shell.dart` (unfocus on tab switch) | `app/test/collection/meteorite_search_test.dart` (what matches, sort order, 5c, 3c), `meteorite_search_field_test.dart` (pause, search key, 3a, 3b, 3d, labels), `database_search_test.dart` (main, 6b, 3a, 3b, 3c, typing before the load, 3d, 5a, 5b, 6a, 8a, \*a, accessibility). 6c and 5b with filters: `database_filter_test.dart` (with search, 6b). Gap: 4a is Spring-only (`KD-firestore`); no manual screen-reader or device pass yet (§8.2.10) |
| `UC-PREF-first-launch-survey` | ✅ Built | ✅ Verified | `v0.2.0` | `design/pref.md` | `app/lib/preferences/`, `app/lib/app/app.dart` | `app/test/preferences/`: main, 2a, 2b, 3a, 5a, 5b, \*a, \*b, 6a in `setup_survey_test.dart` and `preferences_store_test.dart`; \*c run by hand on an Android emulator. Not run: screen-reader pass, flags on iOS, Android reinstall |
| `UC-PREF-customize-visual-preferences` | ✅ Built | 🟡 Partial | `v0.2.0` | `design/pref.md` | `app/lib/preferences/`, `app/lib/app/home_shell.dart` | `app/test/preferences/`: main, 2a, 3a, 3b, 6a, 7a, 8a, 8b, \*a, \*b. 3d in `retake_survey_test.dart` and `reset_preferences_test.dart`. Gaps: 3c is not met for captions (the mock is disabled); voice speed is under `UC-TTS-voice-speed`; \*c (airplane mode) not run |
| `UC-TTS-listen-to-content` | 🟡 In progress | 🟡 Partial | `v0.2.0` | `design/tts.md` | `app/lib/speech/` | `app/test/speech/`: main, 3a, 4a, 5a, 7a, \*a, \*d, PRE-2, one reader; 2a at `ListenButton` only; \*c at the plugin wrapper. 6a and \*b are covered under `UC-TTS-control-playback`. Gaps: 2a is not reachable from the meteorite screen until `FR-LANG-content-fallback`; no iOS run (Android emulator only) |
| `UC-TTS-control-playback` | ✅ Built | 🟡 Partial | `v0.2.0` | `design/tts.md` | `speech/reading_session.dart`, `speech/playback_controls.dart`, `speech/interruption_listener.dart` | `app/test/speech/`: main (1 to 11), 5a, 5b, 6a, 8a, 9a, 11a, \*a, \*b, \*d; \*c at the plugin wrapper. Android emulator run: main steps 1 to 4, 9 and 11, background and phone call (\*b). Gaps: `DeviceAudioInterruptions` (the `audio_session` wiring) has no automated test; other apps' audio and unplugged headphones not run; no iOS run; no screen reader run |
| `UC-TTS-play-in-selected-language` | ✅ Built | 🟡 Partial | `v0.2.0` | `design/tts.md` | `speech/voice_chooser.dart`, `speech/reading_session.dart`, `speech/listen_button.dart`, `speech/flutter_tts_speech_service.dart` | `app/test/speech/`: `listen_button_test.dart` (main, 3a, 4a, 5a, \*a), `reading_session_test.dart` (main, 3a, 4a, 5a, \*a, POST-2), `voice_chooser_test.dart` (4b, 4c), `flutter_tts_speech_service_test.dart` (3a, 4a, 5a at the plugin). Gap: the manual real-engine run on iOS and Android has not been done (`OI-60`) |
| `FR-PREF-apply-everywhere` | 🟡 In progress | 🟡 Partial | `v0.2.0` | `design/pref.md` | `app/lib/preferences/`, `app/lib/app/app.dart` | `app/test/preferences/settings_screen_test.dart`, `reset_preferences_test.dart`. Gaps: not checked on every view in `UI-visitor-views`; font style is not offered |
| `FR-PREF-settings-reachable` | ✅ Built | ✅ Verified | `v0.2.0` | `design/pref.md` | `app/lib/app/home_shell.dart` | `app/test/preferences/leaving_settings_test.dart`: one tap from each tab |
| `FR-PREF-persist` | ✅ Built | ✅ Verified | `v0.2.0` | `design/pref.md` | `app/lib/preferences/` | `app/test/preferences/`: `preferences_store_test.dart`, `setup_survey_test.dart` (reload skips the survey), `settings_screen_test.dart` (saved values survive a reload) |
| `FR-LANG-supported-languages` | ❌ Not started |  | `v0.2.0` |  |  |  |
| `FR-LANG-interface-text` | ❌ Not started |  | `v0.2.0` |  |  |  |
| `FR-LANG-content-fallback` | ❌ Not started |  | `v0.2.0` |  |  |  |
| `FR-TTS-read-description` | 🟡 In progress | 🟡 Partial | `v0.2.0` | `design/tts.md` | `app/lib/speech/` | `app/test/speech/`, including Pause as the way to stop. Gaps: no iOS or physical-device run |
| `FR-TTS-stop-on-leave` | ✅ Built | ✅ Verified | `v0.2.0` | `design/tts.md` | `speech/listen_button.dart` | `test/speech/listen_button_test.dart`: Back, pushed screen, tab switch, after finish |
| `UC-DAT-filter-database` | ✅ Built | 🟡 Partial | `v1.0.0` | [design/dat.md](design/dat.md#uc-dat-filter-database-filtering-the-meteorite-list) | `app/lib/collection/meteorite_filters.dart`, `found_date.dart` (`year`), `screens/filter_panel.dart`, `screens/database_screen.dart`, `app/lib/app/home_shell.dart` (sheet kept on tab switch) | `app/test/collection/meteorite_filters_test.dart` (combine, 6c, `activeCount`, choices), `found_date_test.dart` (year), `database_filter_test.dart` (main, 7a, choices, composition left out, 2a, year lists, 3b, 3c, 4b, 4a, 6a, 6b, search 5b with filters, with search and search 6c, year range at full extent, 9a, \*a, opening while loading, empty catalog, accessibility). Gap: 5a is Spring-only (`KD-firestore`); 3a removed (v2.11); no manual screen-reader or device pass yet (§8.2.10) |
| `UC-DAT-view-on-display-items` | ✅ Built | 🟡 Partial | `v1.0.0` | [design/dat.md](design/dat.md#uc-dat-view-on-display-items-narrowing-the-list-to-meteorites-on-display) | `app/lib/collection/screens/database_screen.dart` (On Display switch, one announcement), with the filter's `meteorite_filters.dart` (`onDisplayOnly`) and `screens/filter_panel.dart`; `on_display_screen.dart` and `meteorite_list.dart` deleted | `app/test/collection/database_on_display_test.dart` (main, 1a, step 2 and 5a, 5b, 3a, 3b in English and Spanish, step 5, 7a, \*a, 7b, selecting twice while loading, accessibility); `meteorite_filters_test.dart` (`onDisplayOnly`); `bundled_meteorite_repository_test.dart` (`onDisplay` "Yes" reads as false). Gap: 2a is Spring-only (`KD-firestore`); 3c and 4a are covered by the browse rows; the import test row cannot run (no import tool); no manual screen-reader or device pass yet (§8.2.10) |
| `UC-TOUR-view-gallery-map` | ✅ Built | 🟡 Partial | `v1.0.0` | `design/tour.md` | `app/lib/tour/screens/gallery_map_screen.dart`, `gallery_map_view.dart`, `room_screen.dart`; `app/lib/tour/gallery.dart`, `gallery_repository.dart`; `app/lib/shared/` | `app/test/tour/gallery_map_screen_test.dart` (main, 3a, 3b, 3c, 5b, 6a, 6b, 6d, 8a, *a, language, text size), `gallery_map_view_test.dart` (main, 3b, 4a labels and text size, 5a, 5b, dark mode), `gallery_repository_test.dart` (3a, 3b, bad data), `bundled_content_test.dart` (bundled content). Not run: the manual tap-size, dark-mode and VoiceOver/TalkBack passes. 2a and 6c cannot happen in 1.0 |
| `UC-TOUR-browse-gallery-section` | ✅ Built | 🟡 Partial | `v1.0.0` | `design/tour.md` | `app/lib/tour/screens/section_screen.dart`, `section_details.dart`; `app/lib/tour/display_contents.dart`, `gallery.dart` | `app/test/tour/section_screen_test.dart` (main, nothing looked up, 4a, 4b, 4c, 6a, *a, *b, display names, text size). Not run: the manual VoiceOver and TalkBack pass. 2a and 3a cannot happen in 1.0; 4d and 5a were removed (use cases 2.20: meteorites are listed in View exhibit only) |
| `UC-TOUR-view-exhibit` | ✅ Built | 🟡 Partial | `v1.0.0` | `design/tour.md` | `app/lib/tour/screens/exhibit_screen.dart`, `app/lib/tour/display_contents.dart`, `app/lib/collection/screens/meteorite_list_item.dart` | `app/test/tour/exhibit_screen_test.dart` (main, 2a, 3a, 4a, 4b, 4c, 5a including leaving by Back, a tab switch and opening a meteorite, 6a, *a, text size). Not run: the manual screen reader pass |
| `UC-TOUR-take-self-guided-tour` | ✅ Built | 🟡 Partial | `v1.0.0` | `design/tour.md` | `app/lib/tour/screens/self_guided_tour_screen.dart`, `tour_section_list.dart`, `app/lib/tour/walking_order.dart`; `gallery_map_screen.dart` (last section viewed) | `app/test/tour/self_guided_tour_test.dart` (main, step 6, 2a, 2b, 4a, 5a, 5b, *a, section load failure, language, text size, announcements), `walking_order_test.dart`. Not run: the manual VoiceOver and TalkBack pass through a whole tour |
| `UC-TOUR-view-visitor-info` | 📐 Designed |  | `v1.0.0` | `design/tour.md` |  |  |
| `UC-TTS-voice-speed` | ✅ Built | 🟡 Partial | `v1.0.0` | `design/tts.md` | `speech/voice_speed_selector.dart`, `preferences/screens/settings_screen.dart` | `app/test/speech/voice_speed_test.dart`: main, 5a, 6a, 6b, \*a, label, screen reader, text size, reset; `flutter_tts_speech_service_test.dart` (speed conversion); `preferences_store_test.dart` (bad stored speed). Gaps: step 8's skip is untested until `UC-TTS-control-playback` (Replay is tested); no real-engine run (`OI-33`) |
| `UC-PREF-reset-preferences` | ✅ Built | 🟡 Partial | `v1.0.0` | `design/pref.md` | `app/lib/preferences/preferences.dart`, `screens/settings_screen.dart` | `app/test/preferences/reset_preferences_test.dart`: main, 3a, 5a, 3d of `UC-PREF-customize-visual-preferences`, screen-reader labels, text size. Not run: offline (airplane mode) |
| `FR-DATA-no-results` | 📐 Designed |  | `v1.0.0` | [design/dat.md](design/dat.md) |  |  |
| `FR-PLAN-contact-link` | 📐 Designed |  | `v1.0.0` | `design/tour.md` |  |  |
| `FR-PLAN-visitor-info` | 📐 Designed |  | `v1.0.0` | `design/tour.md` |  |  |
| `UC-PREF-toggle-captions` | ❌ Not started |  | `Spring` |  |  |  |
| `UC-PREF-retake-setup-survey` | ✅ Built | 🟡 Partial | `Spring` |  | `app/lib/preferences/screens/settings_screen.dart`, `setup_survey_screen.dart` | `app/test/preferences/retake_survey_test.dart` (main, 5b, 6a, *a by Back and Cancel, and neither closes the survey while Finish is saving). Built without a design; adds a confirmation before starting, which the use case does not have. `OI-49` still open |
| `UC-DAT-save-favorite` | ✅ Built | 🟡 Partial | `Spring` | [design/dat.md](design/dat.md#uc-dat-save-favorite-saving-and-removing-a-favorite) | `app/lib/collection/favorites.dart`, `shared_preferences_favorites_store.dart`, `screens/favorite_star.dart`, `screens/meteorite_detail_screen.dart` (the star), `app/lib/app/app.dart` and `app/lib/main.dart` (wiring), l10n (`favorite*`, `resetConfirmMessage`) | `app/test/collection/save_favorite_test.dart` (main, 2a, \*a: save fails, list unreadable, two quick taps, view closed, where the message shows; POST-3; PRE-1; one state across tabs; accessibility), `favorites_test.dart` (\*a unreadable list, two quick taps), `favorites_store_test.dart` (POST-3, bad stored data), `app/test/preferences/reset_preferences_test.dart` (reset POST-3, `OI-41`). Gap: \*b (airplane mode on a device) is manual and not yet run; no manual screen-reader pass yet (§8.2.10) |
| `UC-DAT-view-favorites` | ✅ Built | 🟡 Partial | `Spring` | [design/dat.md](design/dat.md#uc-dat-view-favorites-viewing-and-removing-favorites) | `app/lib/collection/screens/favorites_screen.dart`, `favorites.dart` (`isEmpty`, `isUnreadable`, one busy flag), `screens/meteorite_list_item.dart` (`trailing`), l10n (`favoritesEmpty*`, `favoritesUnreadable`, `favoritesLoadFailed`, `favoriteRemoveNamed`, `undo`) | `app/test/collection/view_favorites_test.dart` (main, 2a, 2b, 3a, 3b, 5a1–5a4, Undo timing with and without a screen reader, two quick taps, kept current, accessibility), `favorites_test.dart` (load and toggle together), `meteorite_list_item_test.dart` (`trailing`). Gap: offline (`ROB-offline`) is manual and not yet run; no manual screen-reader pass yet, including focus after a removal (§8.2.10) |
| `UC-DAT-view-similar-meteorites` | ❌ Not started |  | `Spring` |  |  |  |
| `UC-DAT-view-3d-model` | ❌ Not started |  | `Spring` |  |  |  |
| `UC-TTS-narrate-activities` | ❌ Not started |  | `Spring` |  |  |  |
| `UC-ADM-log-in` | ❌ Not started |  | `Spring` |  |  |  |
| `UC-ADM-update-content` | ❌ Not started |  | `Spring` |  |  |  |
| `FR-PREF-reset-for-new-visitor` | ❌ Not started |  | `Spring` |  |  |  |
| `FR-SURVEY-optional` | ❌ Not started |  | `Out` |  |  |  |

**Release plan (proposed 2026-11-30; the team confirms or changes it by pull request).** Rows are placed by risk first, then by what the client needs first, then by dependency.

- **`v0.1.0`, the proving slice (Checkpoint 2):** `UC-DAT-browse-database`. It carries the biggest unknown, getting real meteorite data from the reworked old-app data and catalog (`OI-4`, `OI-56`) into a running app on both platforms, through every layer. In 1.0 that data ships bundled in the app (`KD-bundled-content`), so the slice also proves the Content Repository, the one component that Firestore will replace in the Spring (`KD-firestore`). The read-only and load-failure requirements come with it because the first screen that reads data has to have them.
- **`v0.2.0` (Checkpoint 3):** the second-largest risk, text-to-speech on the device's own engine (`KD-flutter-tts`), whose Spanish voice and speeds have to be checked on real devices (`RISK-no-spanish-voice`, `OI-33`, `OI-60`), plus the preferences and language requirements. Those apply to every screen, so building them early avoids reworking every screen later. Viewing and searching a meteorite come here because text-to-speech reads the meteorite view.
- **`v1.0.0` (the December MVP):** the rest of what the client asked for in release 1.0. That covers the tour (Dr. Mayne's priority, `OI-1`; `BO-tour`), filters, on-display items, visitor information, voice speed, and reset. The tour sits here rather than earlier because its content depends on the gallery's section list (`OI-23`, `OI-24`), which the client has not yet given.
- **`Spring`:** use cases marked Low or deferred. Captions are planned for 1.1 to 1.3 (team decision, 2026-11-20). Favorites can be left off if time runs out (minutes 2026-11-11). 3D models wait on scans (`OI-27`). Retaking the survey is still in question (`OI-49`). Narration belongs to interactive features that are out of the MVP. The admin portal is a separate build (`OI-11`), and it edits the database the app reads, so it comes after content moves to Firestore (`KD-firestore`). That move is not a use case and has no row; it is tracked as `TD-content-needs-release` in [architectural-design.md](design/architectural-design.md) §11. `FR-PREF-reset-for-new-visitor` is needed only if the gallery provides tablets (`OI-7`).
- **`Out`:** `FR-SURVEY-optional`, because the survey is not in release 1.0 and not yet planned (`OI-10`, `OI-16`).
- **Dependency to watch:** `UC-DAT-view-meteorite` (`v0.2.0`) shows Save favorite and View similar controls, but those use cases are planned for `Spring`. Decided in its design (2026-12-01): the controls stay as they are until then, a disabled Favorites star and Similar and 3D model tiles that open placeholder screens ([dat.md](design/dat.md), Open questions).

**Checks.**

1. **Every use case and FR has a row, and every row has a Release.** A missing row is a requirement nothing tracks; an empty Release is work nobody planned.
2. **Nothing reads Verified without a test you can name.** Open the test cited in each `✅ Verified` row and confirm it exercises that use case, extensions included.

**Check results (2026-11-30).**

1. **Passes.** All 26 use cases in `use-cases.md` (v2.4) and all 17 FRs in SRS §5.2 have a row, and every row has a Release. The releases are a proposal until the team merges them.
2. **Nothing to check yet.** No design, code, or tests exist, so no row is Verified.

---

## Working this document with your agent

_[Delegate: running both checks and reporting what fails; finding every `BR-`, `FEAT-`, and `UC-` identifier cited anywhere in `docs/` and listing the ones with no definition; regenerating the second table from the Business Rules fields of your use cases after you have edited them._

_Keep human: whether an area with no feature is a missing feature or a use case that should not exist, and whether an unenforced rule is an oversight or a decision. Both are questions about your client's business, and the answer is not in your repository._

_**The specific failure to watch for:** an agent asked to "fill in the traceability matrix" produces a complete, well-formed table in which every cell is populated and some of the links are invented. A blank cell is information. A confidently wrong link is worse than no link, because it makes the check pass. Verify every row you did not write yourself by opening the document at the other end.]_
