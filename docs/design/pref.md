# Preferences Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `UC-PREF`

> **Realizes:** `UC-PREF-customize-visual-preferences`, `FR-PREF-apply-everywhere`, `FR-PREF-persist`, `FR-PREF-settings-reachable`
> **Depends on:** `BR-accessibility-standard`, `BR-monnig-branding`, `CO-monnig-branding`, `DI-preferences-on-device`, `DI-no-personal-data`, `FR-CONTENT-visitor-read-only`, `FR-LANG-interface-text`, `FR-LANG-content-fallback`, `FR-TTS-stop-on-leave`, `USE-text-scaling`, `USE-screen-reader`, `ROB-offline`, `KD-state-provider`
> **See:** [use cases](../requirements/use-cases.md), [specification](../requirements/software-requirements-specification.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `b4d1488`

---

## Overview

This area owns the visitor's preferences and the Settings screen. It is the Preferences component ([use case areas](architectural-design.md#52-use-case-areas-and-components)) and saves to the Preferences Store ([containers](architectural-design.md#51-containers)). It uses Localization for interface text and calls Speech only to stop reading. The app shell asks it whether the visitor may leave Settings.

Settings is the bottom-right tab of the bar that also holds Map and Database. The app has no separate Home screen, so where `UC-PREF-customize-visual-preferences` says "Home", this design means the tabs: steps 1 and 2 are selecting the Settings tab, and steps 8 and 9 are leaving it for Map or Database, or using the device's Back action, which goes to Map.

Team decisions this design builds on (2026-12-01):

- Four text sizes: Small, Medium, Large, Extra large. No font style.
- Voice speed, captions, retake setup survey, and reset preferences appear as blank placeholders with no function. Their own use cases will design them. This removes the working versions in today's scaffold.
- A successful save shows "Settings Applied".
- A preference that cannot be read takes its fixed default (English, Medium, Light).
- The app's text size scales on top of the device's own setting (`OI-50`).
- After a failed save the visitor can leave Settings without a prompt.

## Components & classes

```mermaid
classDiagram
    direction LR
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
        <<new>>
    }
    class Preferences {
        <<changed>>
        +current
        +load()
        +update(preferences) saved
    }
    class PreferencesStore {
        <<reused>>
        +load()
        +save(preferences)
    }
    class SharedPreferencesStore {
        <<new>>
    }
    class SpeechService {
        <<reused>>
        +stop()
    }
    HomeShell --> SettingsDraft : may the visitor leave?
    HomeShell --> SpeechService
    SettingsScreen --> SettingsDraft
    SettingsScreen --> PreferencePreview
    SettingsScreen --> Preferences
    SettingsDraft --> Preferences
    Preferences --> PreferencesStore
    PreferencesStore <|.. SharedPreferencesStore
```

Paths are under `app/lib/`.

- [`preferences/preferences.dart`](../../app/lib/preferences/preferences.dart) (changed): `update` always applies and notifies, and reports whether the save worked. Today a failed save would skip the notification. The `PreferencesStore` contract and `InMemoryPreferencesStore` are reused.
- `preferences/shared_preferences_store.dart` (new): the Preferences Store on `shared_preferences`.
- `preferences/settings_draft.dart` (new): the unsaved values. Provided above `HomeShell` so both the screen and the shell can read it.
- [`preferences/screens/settings_screen.dart`](../../app/lib/preferences/screens/settings_screen.dart) (rewritten): language, text size, and color mode controls, the placeholders, Save, and messages.
- `preferences/screens/preference_preview.dart` (new): the language, theme, and text size override, taken out of [`setup_survey_screen.dart`](../../app/lib/preferences/screens/setup_survey_screen.dart) so the survey and Settings share it.
- [`preferences/screens/preference_labels.dart`](../../app/lib/preferences/screens/preference_labels.dart) (reused).
- [`app/app.dart`](../../app/lib/app/app.dart) (changed): `applyTextSize` scales from the device's own text scale, never from an already scaled one. Today a preview nested under the app would scale twice.
- [`app/home_shell.dart`](../../app/lib/app/home_shell.dart) (changed): prompts before leaving a dirty Settings, sends Back on Settings to Map, and stops speech on a tab switch.
- [`app/theme.dart`](../../app/lib/app/theme.dart) (reused).
- [`main.dart`](../../app/lib/main.dart) (changed): uses `SharedPreferencesStore`.
- `l10n/app_en.arb`, `l10n/app_es.arb` (changed): "Settings Applied", the failed-save message, and the discard prompt.
- [`speech/listen_button.dart`](../../app/lib/speech/listen_button.dart) and [`collection/screens/meteorite_detail_screen.dart`](../../app/lib/collection/screens/meteorite_detail_screen.dart) (reused): already read `Preferences`.

## Sequence

### UC-PREF-customize-visual-preferences: changing settings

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

## API contract

Release 1.0 has no network API (architecture-of-record 8.2.3). These are the on-device contracts.

| Operation | Caller (who may) | Request | Success | Errors, by extension |
|---|---|---|---|---|
| `PreferencesStore.load` | `Preferences`, at startup | None | The stored set | 2a: a missing or bad field takes its default; nothing is written |
| `Preferences.update` | `SettingsScreen` (any visitor) | The full set; `setupSurveyCompleted` unchanged | Saved, applied, listeners notified | 7a: applied and notified, reported as not saved |
| `PreferencesStore.save` | `Preferences` only | The full set | Every value written | 7a: fails, and the old record is intact |
| Leave check | `HomeShell` | None | Leaving allowed (8b) | 8a: ask whether to discard or keep |

The success message is shown only after a successful write, in the newly saved language. Save with no changes (6a) writes nothing and shows nothing; the button stays enabled.

## Key decisions

**One stored record.** All preferences are one value under one key, read field by field. Rejected: one key per field, because `shared_preferences` cannot write several keys together, and a failure partway would leave a mix of old and new values.

**The preview is a local override.** Only the Settings title and body redraw; the tab bar changes at Save. Rejected: applying to the whole app and reverting on discard, which breaks step 4.

**Controls are inline radio lists,** as in the survey. Rejected: dropdowns, whose menu opens outside the preview in the old theme and size; and segmented buttons, which cut off text at large sizes (`USE-text-scaling`).

**The draft lives in a notifier.** Rejected: widget state, which the shell cannot ask before switching tabs.

**Unsaved means different from the values in effect.** Rejected: different from the values on the device, which would prompt on every exit after a failed save. A later successful Save writes the whole set, including values that failed to save earlier.

**Focus stays on the control (3b1).** Changing the preview does not replace or re-key the controls.

**Text size multiplies the device's setting.** Rejected: replacing it, which would override an accessibility choice the visitor already made. Screens scroll when text grows large.

**Discard prompt language.** The prompt uses the language in effect, not the unsaved one being previewed.

## Data model

No change to the domain model ([specification](../requirements/software-requirements-specification.md) §7). This is the first on-device storage of `VisitorPreferences`, as one record. Fields and validation are those of `UC-PREF-first-launch-survey`, except that `textSize` also allows Extra large.

A record that is wholly unreadable also loses the survey-complete flag, so `UC-PREF-first-launch-survey` 2b applies. If the flag is readable, a bad preference field takes its default (2a) and the survey does not run again.

## Reuse & cross-cutting

- `Preferences` as a `ChangeNotifier` (`KD-state-provider`) is what reaches every screen (`FR-PREF-apply-everywhere`).
- Architecture-of-record 8.2.4 (code conventions), 8.2.7 (logging), 8.2.8 (persistence and concurrency), and 8.2.10 (testing). The 8.2 rules are still marked Draft there.

## Tests

| Use case, flow | Level | Asserts |
|---|---|---|
| Main | widget | The preview changes Settings only; Save writes once, applies on Map and Database, shows "Settings Applied", and the values survive a reload |
| 2a | unit | A bad field takes its default; nothing is written |
| 3a | widget | Selecting the current value leaves the draft clean |
| 3b | widget | Spanish previews in Settings while other tabs stay English; focus stays on the language control; after Save the interface is Spanish |
| 3c | widget | The voice speed and captions placeholders change nothing (behavior deferred) |
| 3d | widget | The retake and reset placeholders do nothing (behavior deferred) |
| 6a | widget | No write and no message |
| 7a | widget | Values applied; failure message and no success message; old record intact; leaving does not prompt |
| 8a | widget | Tab switch and Back both prompt; discard restores the old look; keep stays on Settings |
| 8b | widget | Leaving a clean Settings does not prompt |
| \*a | unit | A new instance loads the saved values, not the draft |
| \*b | widget | Switching tabs stops speech, and it does not restart |
| \*c | manual | Everything above works in airplane mode |
| `USE-text-scaling` | widget | No overflow at all four sizes, in both languages, with a large device text scale |
| `USE-screen-reader` | widget | Each control's label includes its current value |
| `FR-PREF-settings-reachable` | widget | Settings is one tap from each tab |

## Changes to the architecture-of-record

None.

## Notable discrepancies

Recorded here instead of editing the other documents.

- `UC-PREF-customize-visual-preferences` and `UC-PREF-first-launch-survey` list three text sizes (minutes 2026-11-09). The specification (`USE-text-scaling`, data model), the code, and this design use four.
- `FR-PREF-apply-everywhere`, the specification's data model, and the architecture-of-record section 5.2 still mention font style, which is not offered. The data model's use case step numbers are also out of date.
- The use case assumes a Home screen. The app has a tab bar. `FR-PREF-settings-reachable` (one tap from every main screen) matches the app; the use case's note that it should be reworded does not.
- The use case describes working voice speed, captions, retake, and reset controls. They are placeholders here, so 3c and 3d are not yet met.
- POST-1 of the use case does not hold after 7a: the values in effect differ from the values on the device.
- `UC-PREF-first-launch-survey` 2b and this use case's 2a overlap; see Data model for how this design separates them.
- Architecture-of-record 8.2.1 covers content load failures only. It gives no common shape for a failed save.

## Open questions & risks

- `OI-3`, `OI-19`: the accessibility standard is not chosen and could add settings.
- `OI-40`: defaults are not final. This design uses English, Medium, Light.
- The Monnig logo and exact colors have not been supplied; the theme color is a placeholder (`CO-monnig-branding`).
- The new Spanish strings need review.
