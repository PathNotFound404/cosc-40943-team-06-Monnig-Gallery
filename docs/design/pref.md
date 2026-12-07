# Preferences Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `UC-PREF`

> **Realizes:** `UC-PREF-customize-visual-preferences`, `UC-PREF-first-launch-survey`, `UC-PREF-reset-preferences`, `FR-PREF-apply-everywhere`, `FR-PREF-persist`, `FR-PREF-settings-reachable`, `FR-LANG-supported-languages`
> **Depends on:** `BR-accessibility-standard`, `BR-monnig-branding`, `BR-no-tcu-affiliation`, `CO-monnig-branding`, `DI-preferences-on-device`, `DI-no-personal-data`, `FR-CONTENT-visitor-read-only`, `FR-LANG-interface-text`, `FR-LANG-content-fallback`, `FR-TTS-stop-on-leave`, `UI-language-picker`, `USE-text-scaling`, `USE-screen-reader`, `ROB-offline`, `KD-state-provider`
> **See:** [use cases](../requirements/use-cases.md), [specification](../requirements/software-requirements-specification.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `b4d1488`

---

## How to build from this document

Each use case has its own section, so each can be built alone. `/implement <UC-ID>` builds **only**:

1. that use case's section, including its tests, and
2. the [shared pieces](#shared-pieces) that section lists, if they do not exist yet.

Nothing in another use case's section is built, changed, or tested. Whichever use case is built first creates the shared pieces it lists, and later ones reuse them.

| Use case | Section |
|---|---|
| `UC-PREF-customize-visual-preferences` | [Changing settings](#uc-pref-customize-visual-preferences) |
| `UC-PREF-first-launch-survey` | [First-launch survey](#uc-pref-first-launch-survey) |
| `UC-PREF-reset-preferences` | [Reset preferences](#uc-pref-reset-preferences) |

`UC-PREF-retake-setup-survey` is built but has no section here: it was built without a design, and `OI-49` is still open. Its code is in `settings_screen.dart` and `setup_survey_screen.dart`, and its tests in `app/test/preferences/retake_survey_test.dart`.

This departs from the template, which keeps one set of sections for the whole area (team decision, 2026-12-01).

---

## Shared

### Overview

This area owns the visitor's preferences, the first-launch setup survey, the Settings screen, and reset. It is the Preferences component ([use case areas](architectural-design.md#52-use-case-areas-and-components)) and saves to the Preferences Store ([containers](architectural-design.md#51-containers)). It uses Localization for interface text and calls Speech only to stop reading.

The app has no separate Home screen. Where either use case says "Home", this design means the tabs (Map, Database, Settings), opening on Map. On a device with no completed survey, the app shows the survey instead of the tabs.

Team decisions this design builds on (2026-12-01):

- Four text sizes: Small, Medium, Large, Extra large. No font style.
- The defaults are English, Medium, Light, voice speed 1.0x, and captions off (`OI-40`). A preference that cannot be read takes its default, as does a stored voice speed that is not one of the four.
- The app's text size scales on top of the device's own setting (`OI-50`).
- Each language choice shows a flag beside the language's name: United States for English, Mexico for Spanish.
- Android's automatic backup is turned off.

### Class diagram

```mermaid
classDiagram
    direction LR
    class MonnigApp {
        <<reused>>
    }
    class SetupSurveyScreen {
        <<changed>>
    }
    class HomeShell {
        <<changed>>
    }
    class SettingsScreen {
        <<rewritten>>
    }
    class SettingsDraft {
        <<new>>
        +isDirty
        +change(preferences)
        +discard()
    }
    class PreferencePreview {
        <<new, shared>>
    }
    class Preferences {
        <<changed, shared>>
        +current
        +load()
        +update(preferences) saved
        +completeSetupSurvey(answers) saved
        +reset() saved
    }
    class PreferencesStore {
        <<reused>>
        +load()
        +save(preferences)
    }
    class SharedPreferencesStore {
        <<new, shared>>
    }
    class SpeechService {
        <<reused>>
        +stop()
    }
    MonnigApp --> Preferences
    MonnigApp --> SetupSurveyScreen : survey not completed
    MonnigApp --> HomeShell : survey completed
    SetupSurveyScreen --> Preferences
    SetupSurveyScreen --> PreferencePreview
    HomeShell --> SettingsDraft : may the visitor leave?
    HomeShell --> SpeechService
    SettingsScreen --> SettingsDraft
    SettingsScreen --> PreferencePreview
    SettingsScreen --> Preferences
    SettingsScreen --> SpeechService : stop before reset
    SettingsDraft --> Preferences
    Preferences --> PreferencesStore
    PreferencesStore <|.. SharedPreferencesStore
```

### Shared pieces

Paths are under `app/lib/` unless they start with `app/`.

| Piece | Status | What it does | Needed by |
|---|---|---|---|
| [`preferences/preferences.dart`](../../app/lib/preferences/preferences.dart) | changed | `update` and `completeSetupSurvey` always apply and notify, and report whether the save worked. Today a failed save would skip the notification. The `PreferencesStore` contract and `InMemoryPreferencesStore` are reused. | both |
| `preferences/shared_preferences_store.dart` | new | The Preferences Store on `shared_preferences`: one record. An unreadable record loads as "nothing saved", and a read error never stops startup. A failed write is reported and leaves the old record intact. | both |
| [`app/pubspec.yaml`](../../app/pubspec.yaml) | changed | Adds `shared_preferences` | both |
| [`main.dart`](../../app/lib/main.dart) | changed | Uses `SharedPreferencesStore` | both |
| `preferences/screens/preference_preview.dart` | new | The language, theme, and text size override, taken out of [`setup_survey_screen.dart`](../../app/lib/preferences/screens/setup_survey_screen.dart) so the survey and Settings share it | both |
| [`app/app.dart`](../../app/lib/app/app.dart) | changed | `applyTextSize` scales from the device's own text scale, never from an already scaled one. Today a preview nested under the app could scale twice. The existing choice between survey and tabs is reused. | both |
| [`preferences/screens/preference_labels.dart`](../../app/lib/preferences/screens/preference_labels.dart) | changed | Adds the flag for each language | both |
| [`app/theme.dart`](../../app/lib/app/theme.dart) | reused | Colors and fonts | both |

### Shared decisions

**One stored record.** All preferences, with the survey-complete flag, are one value under one key, read field by field. Rejected: one key per field, because `shared_preferences` cannot write several keys together, and a failure partway would leave a mix of old and new values.

**Which unreadable data reruns the survey.** Only an unreadable record or an unreadable survey-complete flag. A single bad preference field takes its default and the survey does not run again. Bad data is ignored at load and overwritten by the next save, never written during startup. Rejected: discarding everything because one field is bad.

**Text size multiplies the device's setting.** Rejected: replacing it, which would override an accessibility choice the visitor already made. Screens scroll when text grows large.

**Language flags are emoji, hidden from the screen reader,** which reads only the language's name (`UI-language-picker`). Rejected: image assets, which add files and sizing work for no gain.

### Data model

No change to the domain model ([specification](../requirements/software-requirements-specification.md) §7). This is the first on-device storage of `VisitorPreferences`, as one record. Fields and validation are those of `UC-PREF-first-launch-survey`, except that `textSize` also allows Extra large.

### Reuse & cross-cutting

- `Preferences` as a `ChangeNotifier` (`KD-state-provider`) is what reaches every screen (`FR-PREF-apply-everywhere`).
- Architecture-of-record 8.2.4 (code conventions), 8.2.7 (logging), 8.2.8 (persistence and concurrency), and 8.2.10 (testing). The 8.2 rules are still marked Draft there.
- Architecture-of-record 8.2.1 gives no shape for a failed save, so this area reports it as a yes-or-no result.

---

## UC-PREF-customize-visual-preferences

### Build scope

**In:** the Settings screen, its draft, Save, leaving Settings, and stopping speech on a tab switch.
**Out:** everything in [UC-PREF-first-launch-survey](#uc-pref-first-launch-survey), including the survey screens, the 6a message, and the Android backup setting.
**Shared pieces needed:** all of [Shared pieces](#shared-pieces).

Decisions for this use case (2026-12-01):

- Voice speed is the `VoiceSpeedSelector` of the [TTS design](tts.md), held in `SettingsDraft` and saved by the same Save. Captions (a switch) is a disabled mock that shows the value in effect and cannot be changed (disabled 2026-12-05). Retake setup survey and reset preferences appear as blank placeholders with no function. Their own use cases will design them. This removes the working versions in today's scaffold. Retake and reset have since been built, so both controls now work.
- A successful save shows "Settings Applied".
- After a failed save the visitor can leave Settings without a prompt.

Settings is the bottom-right tab of the bar that also holds Map and Database. Steps 1 and 2 are selecting the Settings tab, and steps 8 and 9 are leaving it for Map or Database, or using the device's Back action, which goes to Map. The app shell asks this area whether the visitor may leave Settings.

### Files of its own

- `preferences/settings_draft.dart` (new): the unsaved values. Provided above `HomeShell` so both the screen and the shell can read it.
- [`preferences/screens/settings_screen.dart`](../../app/lib/preferences/screens/settings_screen.dart) (rewritten): language (with flags), text size, and color mode controls, the placeholders, Save, and messages.
- [`app/home_shell.dart`](../../app/lib/app/home_shell.dart) (changed): prompts before leaving a dirty Settings, sends Back on Settings to Map, and stops speech on a tab switch.
- `l10n/app_en.arb`, `l10n/app_es.arb` (changed): "Settings Applied", the failed-save message, and the discard prompt.
- [`speech/listen_button.dart`](../../app/lib/speech/listen_button.dart) and [`collection/screens/meteorite_detail_screen.dart`](../../app/lib/collection/screens/meteorite_detail_screen.dart) (reused): already read `Preferences`.

### Sequence

```mermaid
sequenceDiagram
    actor V as Visitor
    participant H as HomeShell
    participant S as SettingsScreen
    participant D as SettingsDraft
    participant P as Preferences
    participant St as PreferencesStore
    V->>H: Select the Settings tab (step 1)
    H->>S: Show Settings (step 2)
    S->>P: Read the values in effect (step 2)
    loop each preference (step 5)
        V->>S: Select a value (step 3)
        S->>D: Change the draft (step 4)
        D-->>S: Redraw the preview only (step 4)
    end
    V->>S: Save (step 6)
    S->>P: update(draft) (step 7)
    P->>St: Write the whole set (step 7)
    alt the write succeeds
        P-->>S: Saved (step 7)
        S-->>V: "Settings Applied" (step 7)
    else the write fails (7a)
        P-->>S: Not saved, applied for this session
        S-->>V: Non-blocking failure message
    end
    P-->>H: Notify, every screen rebuilds (step 7)
    V->>H: Select Map or Database, or Back (step 8)
    H->>D: Unsaved changes? (8a, 8b)
    H-->>V: The chosen tab with the new values (step 9)
```

### API contract

Release 1.0 has no network API (architecture-of-record 8.2.3). These are the on-device contracts.

| Operation | Caller (who may) | Request | Success | Errors, by extension |
|---|---|---|---|---|
| `PreferencesStore.load` | `Preferences`, at startup | None | The stored set | 2a: a missing or bad field takes its default; nothing is written |
| `Preferences.update` | `SettingsScreen` (any visitor) | The full set; the survey-complete flag as it is in memory | Saved, applied, listeners notified | 7a: applied and notified, reported as not saved |
| `PreferencesStore.save` | `Preferences` only | The full set | Every value written | 7a: fails, and the old record is intact |
| Leave check | `HomeShell` | None | Leaving allowed (8b) | 8a: ask whether to discard or keep |

The success message is shown only after a successful write, in the newly saved language. Save with no changes (6a) writes nothing and shows nothing: the button is disabled while there are no unsaved changes, so it cannot be selected.

### Key decisions

**The preview is a local override.** Only the Settings title and body redraw; the tab bar changes at Save. Rejected: applying to the whole app and reverting on discard, which breaks step 4.

**Language and text size are dropdowns; color mode is a radio list.** Radio lists for all three took too much space. The dropdown menu opens outside the preview, so its items are given the previewed text size and color. Rejected: segmented buttons, which cut off text at large sizes (`USE-text-scaling`).

**The draft lives in a notifier.** Rejected: widget state, which the shell cannot ask before switching tabs.

**Unsaved means different from the values in effect.** Rejected: different from the values on the device, which would prompt on every exit after a failed save. A later successful Save writes the whole set, including values that failed to save earlier.

**Focus stays on the control (3b1).** Changing the preview does not replace or re-key the controls.

**Discard prompt language.** The prompt uses the language in effect, not the unsaved one being previewed.

### Tests

| Flow | Level | Asserts |
|---|---|---|
| Main | widget | The preview changes Settings only; Save writes once, applies on Map and Database, shows "Settings Applied", and the values survive a reload |
| 2a | unit | A bad field takes its default; nothing is written |
| 3a | widget | Selecting the current value leaves the draft clean |
| 3b | widget | Spanish previews in Settings while other tabs stay English; focus stays on the language control; after Save the interface is Spanish |
| 3c | widget | Voice speed is covered by the [TTS design](tts.md#tests); the captions mock is disabled (behavior deferred) |
| 3d | widget | Retake is tested in `retake_survey_test.dart`, and [reset](#uc-pref-reset-preferences) in `reset_preferences_test.dart` |
| 6a | widget | No write and no message |
| 7a | widget | Values applied; failure message and no success message; old record intact; leaving does not prompt |
| 8a | widget | Tab switch and Back both prompt; discard restores the old look; keep stays on Settings |
| 8b | widget | Leaving a clean Settings does not prompt |
| \*a | unit | A new instance loads the saved values, not the draft |
| \*b | widget | Switching tabs stops speech, and it does not restart |
| \*c | manual | Everything above works in airplane mode |
| `USE-text-scaling` | widget | No overflow in Settings at all four sizes, in both languages, with a large device text scale |
| `USE-screen-reader` | widget | Each control's label includes its current value |
| `UI-language-picker` | widget | Each language shows its flag and name; the screen reader reads only the name |
| `FR-PREF-settings-reachable` | widget | Settings is one tap from each tab |

### Discrepancies

- The use case lists three text sizes (minutes 2026-11-09). The specification (`USE-text-scaling`, data model), the code, and this design use four.
- `FR-PREF-apply-everywhere`, the specification's data model, and the architecture-of-record section 5.2 still mention font style, which is not offered. The data model's use case step numbers are also out of date.
- The use case assumes a Home screen. The app has a tab bar. `FR-PREF-settings-reachable` (one tap from every main screen) matches the app; the use case's note that it should be reworded does not.
- The use case describes working voice speed, captions, and reset controls. Captions is a mock here, so 3c (for captions) is not yet met. Voice speed, retake, and reset work.
- POST-1 of the use case does not hold after 7a: the values in effect differ from the values on the device.

---

## UC-PREF-first-launch-survey

### Build scope

**In:** the two survey screens, saving on Finish or Skip, restoring on later launches, the failed-save message, and the Android backup setting.
**Out:** everything in [UC-PREF-customize-visual-preferences](#uc-pref-customize-visual-preferences), including `SettingsDraft`, the Settings screen, the app shell, and their messages. The retake mode of the survey screen is not part of this section. It was built afterward (`UC-PREF-retake-setup-survey`): it asks for confirmation first, reports a failed save, and treats device Back on the second screen as on first launch.
**Shared pieces needed:** all of [Shared pieces](#shared-pieces).

### Files of its own

- [`preferences/screens/setup_survey_screen.dart`](../../app/lib/preferences/screens/setup_survey_screen.dart) (changed): flags on the language screen; device Back on the preferences screen goes to the language screen; titles move into the scrolling body; handles a failed save; uses `PreferencePreview`.
- `l10n/app_en.arb`, `l10n/app_es.arb` (changed): the failed-save message for the survey.
- [`app/android/app/src/main/AndroidManifest.xml`](../../app/android/app/src/main/AndroidManifest.xml) (changed): `allowBackup="false"`.

### Sequence

```mermaid
sequenceDiagram
    actor V as Visitor
    participant A as MonnigApp
    participant P as Preferences
    participant St as PreferencesStore
    participant S as SetupSurveyScreen
    V->>A: Open the app (step 1)
    A->>P: load() (step 2)
    P->>St: Read the record (step 2)
    St-->>P: No completed survey (step 2)
    A->>S: Show the language screen, English selected (step 2)
    V->>S: Select a language and continue (step 3)
    S-->>V: Preferences screen in that language, Medium and Light selected (step 4)
    V->>S: Select text size and color mode, preview only (step 5)
    V->>S: Finish (step 5)
    S->>P: completeSetupSurvey(answers) (step 6)
    P->>St: Write preferences and flag as one record (step 6)
    alt the write succeeds
        P-->>S: Saved (step 6)
    else the write fails (6a)
        P-->>S: Not saved, applied for this session
        S-->>V: Non-blocking message in the selected language
    end
    P-->>A: Notify, the tabs replace the survey (steps 6, 7)
```

Skip (\*a) joins at `completeSetupSurvey` with the answers selected so far and defaults for the rest.

### API contract

| Operation | Caller (who may) | Request | Success | Errors, by extension |
|---|---|---|---|---|
| `PreferencesStore.load` | `Preferences`, at startup | None | The stored set; a true survey-complete flag skips the survey (2a) | 2b: no record, an unreadable record or flag, or a read error gives the defaults with the flag false; nothing is written |
| `Preferences.completeSetupSurvey` | `SetupSurveyScreen`, on Finish or Skip (any visitor) | Language, text size, color mode | Saved with the flag true, applied, listeners notified | 6a: applied and notified, reported as not saved |
| `PreferencesStore.save` | `Preferences` only | The full set | All values and the flag written together | 6a: fails, and the device record is unchanged |

### Key decisions

**A later Save after 6a records the survey as complete.** The values in memory carry the flag as true, so a later successful Save in Settings writes it. Rejected: tracking the stored flag separately to force a rerun after the preferences have been saved.

**Apply first, then report.** The failure message is taken from the survey, in the selected language, and shown over the tabs. Rejected: holding the visitor on the survey, which 6a1 forbids.

**Survey titles scroll with the body.** Rejected: app bar titles, which are cut off at large sizes in Spanish (`USE-text-scaling`).

**Selections live in the survey's own state.** Nothing is written or restored before step 6 (\*b). Rejected: saving a draft, or Flutter state restoration.

**Android backup is off.** Rejected: the default automatic backup, which copies preferences off the device (`DI-preferences-on-device`) and restores them on reinstall, skipping the survey.

Smaller choices:

- Skip keeps a selected language even if the visitor has not continued past the language screen.
- Device Back on the language screen leaves the app and saves nothing, treated as \*b.
- The buttons keep the existing "Next", "Back", "Finish", and "Skip" strings.
- English is preselected even on a device set to Spanish (step 2).

### Tests

| Flow | Level | Asserts |
|---|---|---|
| Main | widget | Both screens preview in place; Finish writes once with the flag true; the tabs open on Map with the choices; a reload skips the survey |
| 2a | widget | A completed record opens the tabs with the saved values |
| 2b | unit, widget | A missing or corrupt record, a bad flag, and a read error each show the survey with defaults and write nothing; one bad preference field alone does not |
| 3a | widget | Continuing without choosing keeps English |
| 5a | widget | Finishing without choosing keeps Medium and Light |
| 5b | widget | On-screen Back and device Back both return to the language screen with language, size, and mode kept |
| \*a | widget | Skip on each screen saves the given answers plus defaults, with the flag true |
| \*b, closed | widget | Disposing before step 6 writes nothing; a new launch starts at the language screen |
| \*b, background | widget | Pause and resume keeps the screen and selections |
| 6a | unit, widget | The tabs open with the choices; the message is in the selected language; the record is unchanged; the next load shows the survey; a later successful save records the flag |
| \*c | manual | The survey works in airplane mode |
| `USE-text-scaling` | widget | No overflow or cut-off text at all four sizes, in both languages, with a large device text scale |
| `USE-screen-reader` | widget | Every control is labelled and reports whether it is selected |
| `UI-language-picker` | widget | Each language shows its flag and name; the screen reader reads only the name |
| Flags | manual | Both flags display on one iOS and one Android device |
| Backup | manual | Reinstalling on Android shows the survey again |

### Discrepancies

- The use case lists three text sizes. The code, `USE-text-scaling`, and this design use four.
- 2b as written discards the preferences and the flag whenever the preferences cannot be read. This design reruns the survey only for an unreadable record or flag.
- 6a3 and POST-2 do not hold if a later Save in Settings succeeds.
- The use case does not mention flags. `UI-language-picker` allows them.
- Architecture-of-record 8.2.8 says preferences are written only when the visitor confirms Settings. The survey writes them too.

---

## UC-PREF-reset-preferences

### Build scope

**In:** the Reset preferences control, the confirmation, the reset, its failure message, and the reset half of 3d in `UC-PREF-customize-visual-preferences`.
**Out:** retake, favorites, the gallery-tablet "new visitor" reset (`FR-PREF-reset-for-new-visitor`), and any voice speed or captions controls.
**Build first:** [UC-PREF-customize-visual-preferences](#uc-pref-customize-visual-preferences). Reset lives on its Settings screen and reads its unsaved changes. If that is not built, stop and say so rather than building it here.
**Shared pieces needed:** those in [Shared pieces](#shared-pieces), which exist once Customize is built.

Also depends on `FR-PREF-apply-everywhere`, `FR-PREF-persist`, `DI-preferences-on-device`, `FR-LANG-interface-text`, `USE-text-scaling`, `USE-screen-reader`, and `ROB-offline`. The use case cites no business rule.

### Files of its own

- [`preferences/preferences.dart`](../../app/lib/preferences/preferences.dart) (changed): `reset` saves first, applies only if the save worked, and reports the result.
- [`preferences/screens/settings_screen.dart`](../../app/lib/preferences/screens/settings_screen.dart) (changed): the reset placeholder starts working.
- `preferences/settings_draft.dart` (reused): detects and discards unsaved changes.
- [`speech/speech_service.dart`](../../app/lib/speech/speech_service.dart) (reused): `stop`.
- `l10n/app_en.arb`, `l10n/app_es.arb` (changed): the confirmation and failure text. The scaffold's reset success message is not used.

### Sequence

```mermaid
sequenceDiagram
    actor V as Visitor
    participant S as SettingsScreen
    participant D as SettingsDraft
    participant Sp as SpeechService
    participant P as Preferences
    participant St as PreferencesStore
    V->>S: Choose Reset preferences (step 1)
    opt unsaved changes (UC-PREF-customize-visual-preferences 3d)
        S->>V: Discard them? If kept, stop here
        S->>D: discard()
    end
    S->>V: Ask to confirm, naming what resets (step 2)
    V->>S: Confirm (step 3), or cancel and nothing changes (3a)
    S->>Sp: stop() (step 4)
    S->>P: reset() (step 5)
    P->>St: Write the defaults as one record (step 5)
    alt the write succeeds
        P-->>S: Apply and notify every screen (step 5)
        S-->>V: Settings with the default values (step 6)
    else the write fails (5a)
        P-->>S: Nothing changed
        S-->>V: The reset did not complete, try again
    end
```

### API contract

| Operation | Caller (who may) | Request | Success | Errors, by extension |
|---|---|---|---|---|
| `Preferences.reset` | `SettingsScreen`, after confirmation (any visitor) | None | Defaults saved, then applied, listeners notified; survey-complete flag as it is in memory | 5a: nothing applied or saved, reported as failed |
| `PreferencesStore.save` | `Preferences` only | The full set | All values written together | 5a: fails, and the old record is intact |

### Key decisions

**Save, then apply.** Rejected: reusing `update`, which applies even when the save fails and so breaks 5a1. The scaffold's `reset` does this today.

**"As they were" (5a1) means the values in effect,** including any applied only for this session after an earlier failed save. Rejected: reloading from the device, which would change the screen after a failed reset.

**The confirmation names only settings the visitor can see and change.** Voice speed, captions, and favorites are named once their controls exist; all five preferences are reset regardless. Rejected: naming all of them from the start, which tells the visitor about things the app does not have. **Favorites:** the `UC-DAT-save-favorite` design ([dat.md](dat.md)) adds "Your favorites are kept." to the confirmation.

**Two dialogs when there are unsaved changes:** discard, then confirm. Rejected: one combined dialog, which merges two choices the use cases keep separate. Cancelling the confirmation does not bring discarded changes back.

**No success message.** The default values on screen are the feedback (step 6). Rejected: keeping the scaffold's success message, which no step asks for.

### Tests

| Flow | Level | Asserts |
|---|---|---|
| Main | widget | Confirmation shown; speech stopped; all five values at their defaults, saved once, applied on every tab, and still there after a reload; survey-complete flag unchanged |
| 3a | widget | The cancel button and device Back write nothing, change nothing, and do not stop speech |
| 5a | unit, widget | Values in effect and stored record unchanged; failure message shown |
| `UC-PREF-customize-visual-preferences` 3d, reset | widget | Unsaved changes prompt first; keeping them leaves the draft; discarding continues to the confirmation |
| Offline | manual | Reset works in airplane mode |
| `USE-text-scaling` | widget | The dialogs do not overflow or cut off text at all four sizes, in both languages |
| `USE-screen-reader` | widget | The reset control and dialog buttons are labelled |

POST-3 is tested with `UC-DAT-save-favorite` ([dat.md](dat.md), Tests): a reset leaves the favorites unchanged. Favorites are in their own store, which reset never writes.

### Discrepancies

- The use case says this reset also covers "reset for new visitor" and never reruns the survey. `FR-PREF-reset-for-new-visitor` requires returning to the language screen. This design does not realize that requirement.
- The note on `OI-49` says reset makes the survey run again, which contradicts POST-2.
- `DI-preferences-on-device` says preferences are deleted on reset. This reset overwrites them with the defaults.
- Step 2 says which settings return to their defaults and that favorites are kept. The confirmation leaves out what the app does not yet have.

---

## Changes to the architecture-of-record

None.

## Open questions & risks

- `OI-3`, `OI-19`: the accessibility standard is not chosen and could add settings or survey questions.
- `OI-7`: if the gallery provides tablets, nothing stops a visitor from resetting preferences mid-tour.
- The Monnig logo and exact colors have not been supplied; the theme color is a placeholder and no logo is shown (`CO-monnig-branding`).
- A flag stands for a country, not a language. The language's name remains the label that counts (`UI-language-picker`).
- An iOS device backup can still restore preferences after a reinstall. Accepted.
- The new Spanish strings need review.
