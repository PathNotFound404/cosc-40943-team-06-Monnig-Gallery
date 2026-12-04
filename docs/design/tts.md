# Text-to-Speech Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `UC-TTS`

> **Realizes:** `UC-TTS-listen-to-content`, `UC-TTS-control-playback`, `UC-TTS-play-in-selected-language`, `UC-TTS-voice-speed`, `FR-TTS-read-description`, `FR-TTS-stop-on-leave`, `FR-LANG-supported-languages`
> **Depends on:** `BR-accessibility-standard`, `BR-monnig-funds-costs`, `SI-device-speech`, `DE-device-tts`, `KD-flutter-tts`, `FR-LANG-content-fallback`, `FR-LANG-interface-text`, `USE-screen-reader`, `USE-text-scaling`, `FR-CONTENT-visitor-read-only`, `FR-DATA-load-failure`, `UC-PREF-customize-visual-preferences`, `UC-PREF-reset-preferences`, `FR-PREF-persist`, `FR-PREF-settings-reachable`, `DI-preferences-on-device`, `OI-33`, `OI-34`, `OI-35`, `OI-40`, `OI-53`, `OI-22`, `OI-36`, `OI-37`, `OI-60`, `RISK-no-spanish-voice`; architecture sections [8.2.1](architectural-design.md#821-error-handling-draft), [8.2.4](architectural-design.md#824-code-conventions-draft), [8.2.10](architectural-design.md#8210-testing-draft)
> **See:** [use cases](../requirements/use-cases.md#uc-tts-listen-to-content-listen-to-content), [control playback](../requirements/use-cases.md#uc-tts-control-playback-control-text-to-speech-playback) [play in selected language](../requirements/use-cases.md#uc-tts-play-in-selected-language-play-in-selected-language) and [voice speed](../requirements/use-cases.md#uc-tts-voice-speed-change-voice-speed), [specification](../requirements/software-requirements-specification.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `b4d1488` (`main`)

---

## Overview

Text-to-speech reads a meteorite's or exhibit's description aloud. It is the `TTS` area, the Speech component of the [architecture-of-record](architectural-design.md#52-use-case-areas-and-components), and the only component that talks to the device speech engine (`KD-flutter-tts`). Meteorite and exhibit screens (`DAT`, `TOUR`) use it through a `ListenButton`. It reads the voice language and speed from Preferences and the text from the screen. It saves nothing (POST-2).

The app already has a `SpeechService` interface, a `FakeSpeechService`, and a `ListenButton` (`app/lib/speech/`). This design changes the interface to read a list of paragraphs, adds a per-screen `ReadingSession`, and adds the real `flutter_tts` implementation. `UC-TTS-control-playback` extends the same session with Pause, Resume, Skip forward, Skip back and Replay, adds a `PlaybackControls` widget, and adds an `InterruptionListener` for the interruptions in its `*b`. The session reads the language and speed from Preferences at the start of each paragraph, so a change applies to whatever is read after a skip or Replay. It adds rules to the architecture (see "Changes to the architecture-of-record").

**Voice.** `UC-TTS-play-in-selected-language` fills in Listen's step 4. The session asks the Speech component to choose a voice for the selected language (`chooseVoice`), and passes that voice to every `speakParagraph` call. The voice is held by the session, never by the shared service, so it is gone when the screen is left (POST-3 of that use case).

**Speed.** `UC-TTS-voice-speed` adds a `VoiceSpeedSelector` to Settings: a radio list of the four speeds, writing into the Settings draft, saved by Settings' Save (`OI-35`). It adds no save code of its own: saving, the failure result and the draft belong to the Preferences area's [design](pref.md) (`design/pref`, not yet merged; build this use case after it). The Speech component takes the voice speed as a multiplier of normal, where `1.0` is normal, `2.0` is twice as fast and `0.5` is half speed. It converts the multiplier to the engine's own rate. The choosable multipliers are `voiceSpeeds` (0.75, 1.0, 1.25, 1.5; `OI-34`).

## Components & classes

```mermaid
classDiagram
    direction LR
    class ListenButton {
        <<reused>>
        +text
        +build()
    }
    class ReadingSession {
        <<new>>
        +paragraphs
        +chosenVoice
        +currentParagraph
        +playbackState
        +pausedAt
        +failure
        +start(text)
        +pause()
        +resume()
        +skipForward()
        +skipBack()
        +replay()
        +interrupt()
        +stop()
    }
    class PlaybackControls {
        <<new>>
    }
    class InterruptionListener {
        <<new>>
    }
    class SpeechService {
        <<reused, interface changed>>
        +chooseVoice(language) VoiceResult
        +speakParagraph(text, voice, speed, onProgress) SpeechResult
        +stop()
    }
    class FlutterTtsSpeechService {
        <<new>>
    }
    class VoiceChooser {
        <<new>>
        +choose(voices, language) Voice
    }
    class FakeSpeechService {
        <<reused>>
    }
    class Meteorite {
        <<reused, DAT>>
        +descriptionFor(language)
    }
    ListenButton --> ReadingSession
    ListenButton --> PlaybackControls
    PlaybackControls --> ReadingSession
    InterruptionListener --> ReadingSession : interrupt()
    ReadingSession --> SpeechService
    SpeechService <|-- FlutterTtsSpeechService
    FlutterTtsSpeechService --> VoiceChooser
    SpeechService <|-- FakeSpeechService
    ListenButton ..> Meteorite : text from the screen
```

- `speech/speech_service.dart` (reused, changed): the interface. It drops the single-string `speak` and the shared `PlaybackState`, and gains `chooseVoice` (returns a typed `VoiceResult`: `chosen(voice)`, `noVoice` or `engineError`), `speakParagraph`, and a typed `SpeechResult` (`completed`, `cancelled`, `noVoice`, `engineError`). `stop()` makes a pending `speakParagraph` complete with `cancelled`. `speakParagraph` takes an `onProgress` callback fed by the engine's word-progress events, so the session knows how far into the paragraph reading is. It holds no state and is no longer a `ChangeNotifier`, so the app provides it with a plain `Provider`. It keeps `FakeSpeechService`, updated to the new interface, so tests never call the engine (8.2.10). The fake lets a test script each result and fire a completion or progress event by hand.
- `speech/flutter_tts_speech_service.dart` (new): wraps the plugin. The only file that imports `flutter_tts`. Converts the speed multiplier to the engine rate (clamped to the engine's valid range, `UC-TTS-voice-speed` 6b), lists voices with `getVoices`, and sets the chosen one with `setVoice`; a voice the engine no longer has is `noVoice`. A paragraph ends on the plugin's completion, cancel or error callbacks; a completion, cancel or progress event that arrives before the paragraph has started belongs to an earlier one and is ignored. `stop()` ends the pending paragraph itself. On iOS it sets the `playback` audio category before speaking, so reading is heard with the silent switch on. It drops iOS novelty voices and reads each voice's quality. Android 11+ needs the `TTS_SERVICE` entry in the manifest's `queries`.
- `speech/voice_chooser.dart` (new, pure Dart): from the engine's voice list and a language, returns the voice to use or none (4b, 4c). It ignores voices of other languages, voices marked not installed or needing the network, then prefers the preferred locale (`en-US`, `es-US`), or else any locale, taking the best quality and, among equals, the first one returned. No plugin import, so it is unit-tested without an engine.
- `speech/reading_session.dart` (new): one per screen. It is given a reader for the current preferences, and `start` takes only the text. It silences the shared engine only while it is itself starting or reading, so an idle session being stopped or disposed cannot cut off another. Holds `paragraphs`, `chosenVoice`, `currentParagraph` and `playbackState`, and before each paragraph re-chooses the voice if its language is not the selected one (POST-2), splits the text, and moves from paragraph to paragraph. A `cancelled` result for a paragraph it has not itself left ends reading as a failure (`*d`), and any failure drops the chosen voice so Replay chooses again. Control playback adds the methods above, `pausedAt` (a character offset in the current paragraph) and `failure` (none, `noVoice` or `engineError`, shown with Replay after `*d`).
- `speech/listen_button.dart` (reused, changed): creates the session, shows Listen (with any failure message) or `PlaybackControls`, and stops it when the screen is left: when its route is no longer current (`ModalRoute`), when its tab is hidden (`Visibility.of`, which `IndexedStack` reports) and on `dispose`. It keeps itself alive in a lazy list, so scrolling it out of view does not stop reading.
- `speech/playback_controls.dart` (new): a "Reading aloud" status while reading, Pause and Resume in one place (only one shows), Skip back, Skip forward and Replay, laid out so they wrap rather than overflow at every text size. The status is not announced to the screen reader, so Pause and Resume swapping adds no spoken message. While reading or paused all the controls show; when finished only Replay shows (11a); after a failure the message and Replay show.
- `speech/interruption_listener.dart` (new): the only file that imports `audio_session`. `InterruptionListener`, one per `ListenButton`, observes the app lifecycle and an `AudioInterruptions` source and calls `session.interrupt()`. It claims the device's audio while its session is reading and gives it up otherwise, because Android reports focus loss and unplugged headphones only to an app that holds audio focus. `DeviceAudioInterruptions` wraps `audio_session` with its speech configuration (pause rather than duck) and ignores the end of an interruption. If the device refuses the audio, as during a call, the listener calls `interrupt()`. The app provides it, and tests provide `FakeAudioInterruptions`.
- `collection/meteorite.dart` (reused, `DAT`): `descriptionFor` must tell "no translation" apart from "no description". That change is made when `FR-LANG-content-fallback` is built; this design only needs the distinction to exist.
- `speech/voice_speed_selector.dart` (new, `UC-TTS-voice-speed`): the radio list of `voiceSpeeds` for Settings. It shows the speed in `draft` as selected and calls `SettingsDraft.change` (PREF) on selection. Labels are formatted for the selected language (`1.25x`, `1,25x`), each option's semantics label includes the speed and whether it is selected, and it wraps rather than overflows at every text size. `preferences/screens/settings_screen.dart` (PREF, changed) replaces its voice-speed placeholder with this widget. The scaffold's dropdown and `'${v}x'` label are removed.
- `l10n/app_en.arb`, `app_es.arb` (reused): new strings for the 2a, 4a and 5a messages, Skip back, Skip forward and the "reading could not continue" message. `pause`, `resume` and `replay` exist.

## Sequence

### UC-TTS-listen-to-content: reading a description aloud

```mermaid
sequenceDiagram
    actor V as Visitor
    participant LB as ListenButton
    participant RS as ReadingSession
    participant SS as SpeechService
    participant E as Device speech engine
    V->>LB: Select Listen (step 1)
    LB->>RS: start(text)
    RS->>RS: read language and speed from Preferences
    alt no translation in the selected language (2a)
        RS-->>LB: notTranslated
        LB-->>V: message; Listen stays (2a1, 2a2)
    else
        RS->>RS: split into paragraphs at paragraph breaks (step 3, 3a)
        RS->>SS: chooseVoice(language) (step 4; play-in-language steps 2 to 5)
        SS->>E: getVoices
        alt engine error or unreachable (play-in-language 3a)
            SS-->>RS: engineError
            RS-->>LB: engineError
            LB-->>V: could not start; Listen stays (3a1, 3a2)
        else no voice for the language (4a)
            SS-->>RS: noVoice
            RS-->>LB: noVoice
            LB-->>V: message; Listen stays (4a1, 4a2)
        else
            Note over SS: VoiceChooser ignores other languages and voices not installed or needing the network; prefers US locale, else first returned (play-in-language 4b, 4c)
            SS-->>RS: chosen(voice)
            RS->>SS: speakParagraph(paragraph 0, voice, speed) (step 5)
            SS->>E: speak
            alt engine fails to start (5a; play-in-language 5a)
                SS-->>RS: engineError
                RS-->>LB: engineError
                LB-->>V: message; no controls (5a1, 5a2)
            else
                LB-->>V: playback controls replace Listen (step 5)
                loop each remaining paragraph (step 6)
                    E-->>SS: paragraph completed
                    SS-->>RS: completed
                    RS->>SS: speakParagraph(next paragraph)
                end
                RS-->>LB: finished (step 7)
                LB-->>V: Replay available (step 7)
            end
        end
    end
    Note over LB,RS: Leaving the screen stops reading and removes the controls (*a)
```

`UC-TTS-play-in-selected-language` adds no screen of its own. Its step 1 is Listen's step 1, its step 2 is reading `language` from Preferences, and its steps 3 to 5 are the `chooseVoice` and first `speakParagraph` calls above. Its 5a shows the same "could not start" message as Listen's 5a (the use case was edited to say so). Its `*a` needs nothing: leaving the screen drops the session and its voice.

Extensions 6a, 7a and `*b` are `UC-TTS-control-playback`, below. Extensions `*c` and `*d` change nothing: the Speech component never reads or changes the device volume, and Listen carries a semantics label.

### UC-TTS-control-playback: pause, resume, skip and replay

```mermaid
sequenceDiagram
    actor V as Visitor
    participant PC as PlaybackControls
    participant RS as ReadingSession
    participant SS as SpeechService
    V->>PC: Pause (step 1)
    PC->>RS: pause()
    RS->>SS: stop()
    RS->>RS: record pausedAt from the last progress event
    RS-->>PC: Paused, Resume shown (step 2)
    V->>PC: Resume (step 3)
    PC->>RS: resume()
    RS->>SS: speakParagraph(rest of the paragraph from pausedAt)
    RS-->>PC: Reading, Pause shown (step 4)
    V->>PC: Skip forward (step 5)
    PC->>RS: skipForward()
    alt last paragraph (6a, 5b)
        RS->>SS: stop()
        RS-->>PC: Finished, only Replay (6a1, step 11)
    else
        RS->>SS: stop(), then speakParagraph(next paragraph) (step 6)
    end
    V->>PC: Skip back (step 7)
    PC->>RS: skipBack()
    RS->>SS: stop(), then speakParagraph(previous paragraph; the same one if first, 8a) (step 8)
    V->>PC: Replay (step 9)
    PC->>RS: replay()
    RS->>SS: stop(), then speakParagraph(paragraph 0) (step 10)
    SS-->>RS: last paragraph completed
    RS-->>PC: Finished, only Replay (step 11, 11a)
    alt engine error or voice gone on resume, skip, replay or advance (*d)
        SS-->>RS: engineError or noVoice
        RS-->>PC: Finished with failure: message and Replay (*d1, *d2)
    end
    Note over RS,SS: While Paused, a skip only moves currentParagraph and clears pausedAt; nothing is spoken (5a)
    Note over RS: Replay clears pausedAt and works in any state (9a)
    Note over RS: *b: InterruptionListener calls interrupt(), which pauses as in step 2 and never resumes by itself (*b1 to *b3)
    Note over PC,RS: *a: leaving the screen stops reading and removes the controls, as in the listen design
```

`*c` changes nothing. `*d` after Replay with a working engine rejoins step 10 (`*d3`).

### UC-TTS-voice-speed: changing the voice speed

```mermaid
sequenceDiagram
    actor V as Visitor
    participant S as SettingsScreen
    participant VS as VoiceSpeedSelector
    participant D as SettingsDraft
    participant P as Preferences
    participant St as PreferencesStore
    V->>S: Open Settings (step 1)
    S->>VS: four speeds, selected = voice speed in effect (step 2)
    V->>VS: Select a speed (step 3)
    VS->>D: change(voiceSpeed) (step 4)
    D-->>VS: new speed shown selected; nothing saved (step 4)
    V->>S: Save (step 5)
    S->>P: update(draft) (step 6)
    P->>St: write the whole set (step 6)
    alt the write fails (6a)
        P-->>S: not saved, applied for this session
        S-->>V: Settings' failure message (6a1)
    end
    V->>S: Leave Settings (step 7)
    Note over P: The next ReadingSession reads voiceSpeed (step 8)
    Note over S: 5a: leaving without Save is Preferences' 8a; the speed is unchanged
    Note over S: *a: reading already stopped on leaving the screen (FR-TTS-stop-on-leave)
```

6b is inside `FlutterTtsSpeechService`: it clamps `0.5 × multiplier` to the engine's valid range when it next reads, and the selected speed never changes on screen. Because all four speeds convert to 0.375 to 0.75, inside the plugin's 0 to 1 range, 6b should be rare; the real risk is that the engine's rate is not linear, so "1.5x" may not sound 1.5 times faster (`OI-33`).

## API contract

This area has no network API (architecture 8.2.3). The contract is the Dart interface between a screen and the Speech component. Failures are typed results, never exceptions or an exception's own message (8.2.1, with the rule added below).

| Call | Caller | Input | Success | Failures, by extension |
|---|---|---|---|---|
| `ReadingSession.start` | `ListenButton`, only for the screen it is on | the description text in the selected language (or none); language and speed are read from Preferences | state `reading`, `currentParagraph` = 0 | 2a: `notTranslated`. 3a: `engineError`. 4a: `noVoice`. 5a: `engineError`. 3a is not a failure: the whole text is one paragraph. |
| `SpeechService.chooseVoice` | `ReadingSession`, at the start of each reading | language code | `chosen(voice)`: a voice whose language is the selected one | play-in-language 3a: `engineError`. 4a: `noVoice` (no usable voice for the language) |
| `SpeechService.speakParagraph` | `ReadingSession` | paragraph text, chosen voice, speed multiplier | completes when that paragraph has been read | `noVoice` or `engineError` as a `SpeechResult`; the first paragraph failing is 5a, shown as "could not start" |
| `SpeechService.stop` | `ReadingSession`, on leaving the screen (`*a`), and on pause, skip and replay | none | reading stops; a pending `speakParagraph` completes with `cancelled` | None |
| `ReadingSession.pause` | `PlaybackControls`, only while reading | none | Paused; `pausedAt` set to the offset of the word being read (step 2) | Ignored in any other state |
| `ReadingSession.resume` | `PlaybackControls`, only while paused | none | Reading continues from `pausedAt`, or from the paragraph start if no progress event arrived (`OI-22`) (step 4) | `*d`: finished, with `failure` |
| `ReadingSession.skipForward` | `PlaybackControls` | none | The next paragraph from its beginning (step 6). While paused it stays paused there (5a). On the last paragraph: finished (6a, 5b) | `*d` |
| `ReadingSession.skipBack` | `PlaybackControls` | none | The previous paragraph from its beginning (step 8). On the first paragraph it restarts that one (8a). Stays paused if paused (5a) | `*d` |
| `ReadingSession.replay` | `PlaybackControls`, any state that shows controls | none | Reading from paragraph 0, `pausedAt` cleared (step 10, 9a) | `*d` |
| `ReadingSession.interrupt` | `InterruptionListener` | none | While reading: as `pause` (`*b1`). While a new reading is still starting: paused, with nothing spoken. In any other state: no change | None |
| `VoiceSpeedSelector` selection | Settings, any visitor | one of 0.75, 1.0, 1.25, 1.5 | Draft updated, shown selected, nothing saved (step 4) | None: no other value can be chosen |
| `Preferences.update` (Preferences area) | Settings, on Save | the full set, including `voiceSpeed` | Saved and applied (step 6) | 6a: applied for the session, reported as not saved; Settings shows its failure message |
| `PreferencesStore.load` (Preferences area) | `Preferences`, at startup | none | The stored set | A stored `voiceSpeed` not in `voiceSpeeds` loads as 1.0 (the Preferences design should say so) |
| `SpeechService.speakParagraph` speed | `ReadingSession` | speed multiplier | Rate converted and clamped to the engine range | 6b: the closest supported rate is used; the visitor's chosen speed is unchanged |

The session's fields match the use case's Associated Information (`paragraphs`, `playbackState`, `currentParagraph`, `pausedAt`), all in memory only. `failure` is added so that `*d` needs no fourth state. The session ignores any result from a `speakParagraph` call it has since moved off. A failure in `ReadingSession.start` before the engine reports a word of the first paragraph is `UC-TTS-listen-to-content` 5a; a failure after reading has started is `*d`, whether it happens on resume, skip, Replay or the automatic move to the next paragraph.

## Key decisions

**One paragraph per engine call, advancing when each one completes.** Rejected: handing the whole description to the engine in one call. `flutter_tts` has no paragraph skip, so the app could not know the position or support Skip and Replay (`UC-TTS-control-playback`), and the engine's own pause is not reliable on every platform.

**Reading state lives in a per-screen `ReadingSession`, not in the shared `SpeechService`.** Rejected: keeping `playbackState` in the service, which is how the scaffold started. One service instance serves every screen, so a second screen would show the first screen's "Reading" state and break "one reader at a time". The service stays a thin engine wrapper.

**Leaving the screen is detected by the screen being covered or hidden, not by `dispose`.** Rejected: calling `stop` only from `dispose` (the scaffold's approach). Opening Settings or another meteorite pushes a screen over this one, and each bottom tab keeps its screen alive in an `IndexedStack`, so `dispose` does not run for those (`*a`). The build watches the route's `isCurrent` and the tab's `Visibility.of`, which need no observer registered on each tab's Navigator. `TickerMode` was not enough: `IndexedStack` does not turn it off for hidden tabs.

**"No voice" is decided from the engine's voice list, not from `isLanguageAvailable` alone.** `chooseVoice` is `noVoice` when no listed voice is usable for the language, and `engineError` when the list cannot be fetched. A failure to start after that is `engineError` (5a). Rejected: trusting `isLanguageAvailable` alone. A spike on an Android emulator (API 37, Google TTS) showed it returned true for languages whose voices were marked not installed or network-only, so a "voice" can exist on paper and still fail to start.

**The Speech component converts the speed multiplier to the engine rate.** In the spike the plugin's rate 0.5 was normal on Android, so the working rule is rate = 0.5 × multiplier, and 2x maps to the plugin's maximum of 1.0. Rejected: passing a raw rate through the interface, because screens and Preferences would then depend on one platform's scale. The mapping was only tried on Android, so it is unverified on iOS (see Open questions).

**Pause stops the engine and records where it was; Resume speaks the rest of the paragraph from there.** The service reports word progress through `onProgress`, and `pausedAt` is the offset of the last word reached. Rejected: the plugin's own `pause()`, which behaves differently on iOS and Android and reports no position. If an engine sends no progress, resume restarts the paragraph (`OI-22`). Skip and Replay clear `pausedAt`.

**A result from a paragraph the session has left is ignored.** Each `speakParagraph` call is tagged, and only the latest tag may advance the session. Without it, the `stop()` that a skip, Pause or Replay issues could also complete the old paragraph and advance a second time, or finish early. Rejected: trusting each platform's cancel and completion callbacks to stay distinct, since they differ between Android and iOS.

**Interruptions come from `audio_session` and the app lifecycle, not `flutter_tts`.** The plugin does not report phone calls, another app's audio, headphones unplugged or Bluetooth disconnecting (`*b`). `audio_session` reports them, and the lifecycle `paused` and `hidden` states cover backgrounding and screen lock. `inactive` (Control Center, the notification shade) is not an interruption. Rejected: the lifecycle alone, which would miss a call or unplugging on Android.

**After a speech failure the state is finished, with `failure` set.** Replay stays (`*d2`) and the use case's three states stay three. Rejected: a fourth `failed` state.

**The voice is chosen by installed state and locale, not by the engine's default.** `flutter_tts` reports no default voice, so the rule in `UC-TTS-play-in-selected-language` 4b was edited: skip voices not installed or needing the network, prefer the US locale, else take the first returned (4c accepts any regional variant). Rejected: "the engine's default", which the plugin cannot provide. It also closes `OI-60` pending a device check.

**The chosen voice lives in `ReadingSession`, and `chooseVoice` runs at every start.** Rejected: holding the voice in the shared `SpeechService`, or caching it, because one service serves every screen and the use case says the voice is not kept after leaving the screen (POST-3). It would also hide a voice the visitor has just installed.

**Listen plays with the iOS silent switch on.** The visitor asked for sound by selecting Listen, so the service uses the `playback` audio category; the volume is still left alone (`*c`). Rejected: the default category, which follows the switch and would leave Listen silent with no message. It is likely to interrupt other audio, which needs a device run.

**Voice speed is an inline radio list, not a slider or dropdown.** Rejected: a slider with four stops, which announces a percentage to the screen reader unless its semantics are overridden; and the scaffold's dropdown, which hides the four options that step 2 says are shown. The Preferences design chose radio lists for the same reasons.

**6b is handled by clamping inside the Speech component, and Preferences keeps the visitor's chosen speed.** Rejected: snapping the stored speed to what the engine supports, because 6b1 keeps the chosen speed selected, and only the Speech component knows the engine's range.

## Data model

No change for reading. `voiceSpeed` already exists in `VisitorPreferences` and is saved in the Preferences area's single stored record (`UC-TTS-voice-speed` POST-2). The reading state is held in memory for the screen that is reading and is never saved (POST-2, `FR-CONTENT-visitor-read-only`).

## Reuse & cross-cutting

- Interface text for Listen and the 2a, 4a and 5a messages comes from the localization files, never a literal (8.2.4, `FR-LANG-interface-text`). The messages are announced to the screen reader.
- Listen has a semantics label and works at every text size (`USE-screen-reader`, `USE-text-scaling`).
- The language and speed come from Preferences (`VisitorPreferences.language`, `voiceSpeed`).
- Shared state uses Provider only (`KD-state-provider`, 8.2.4).
- Failures use the typed-result rule added to 8.2.1.
- Tests use `FakeSpeechService`, never the real engine (8.2.10).

## Tests

All widget or unit tests, run with `FakeSpeechService`; the real engine is covered by the manual pass in 8.2.10.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-TTS-listen-to-content main | widget | Selecting Listen starts paragraph 0 in the selected language at the current speed, shows the controls, reads each paragraph in order, then shows Replay |
| UC-TTS-listen-to-content 2a | widget | With no translation, nothing is spoken, a message in the selected language is shown, and Listen stays available |
| UC-TTS-listen-to-content 3a | unit | Text with no paragraph breaks becomes one paragraph; blank lines split it and empty paragraphs are dropped |
| UC-TTS-listen-to-content 4a | widget | When no voice exists, nothing is spoken, a message is shown, and no other language is used |
| UC-TTS-listen-to-content 5a | widget | An engine failure shows a message and no controls, and selecting Listen again restarts at step 2 |
| UC-TTS-listen-to-content `*a` | widget | Leaving by Back, pushing Settings or another screen, or switching tab stops reading and removes the controls |
| UC-TTS-listen-to-content `*a` | unit | Returning to the screen shows Listen and starts from paragraph 0 |
| UC-TTS-listen-to-content `*c` | unit | Listen never reads or changes the device volume |
| UC-TTS-listen-to-content `*d` | widget | Listen has a semantics label in both languages |
| UC-TTS-listen-to-content one reader | widget | A reading on one screen does not change the controls on another |
| UC-TTS-play-in-selected-language main (1 to 6) | widget | The language is read from Preferences, voices are requested for it, and paragraph 0 is spoken with the chosen voice |
| UC-TTS-play-in-selected-language 3a | widget | `engineError` from `chooseVoice` speaks nothing and shows the "could not start" message; the screen stays usable; selecting Listen again restarts at step 2 |
| UC-TTS-play-in-selected-language 4a | widget | An empty or unusable voice list speaks nothing in any language, shows the "voice not available" message, Listen stays, and selecting it again restarts at step 2 |
| UC-TTS-play-in-selected-language 4b | unit | With several voices, `VoiceChooser` picks the preferred-locale installed one, else the first returned; voices of another language, not installed or needing the network are never chosen |
| UC-TTS-play-in-selected-language 4c | unit | A lone regional variant (for example `es-ES`) is chosen for Spanish |
| UC-TTS-play-in-selected-language 5a | widget | A voice that fails to start shows "could not start" and no controls |
| UC-TTS-play-in-selected-language `*a` | widget | After leaving and returning, the voice is chosen again from the engine; nothing from before is kept |
| UC-TTS-play-in-selected-language POST-2 | unit | A voice whose language is not the selected one is never passed to `speakParagraph`; the session re-chooses first |
| UC-TTS-play-in-selected-language real engine | manual (8.2.10) | On one iOS and one Android device: English and Spanish voices are found and chosen, and a device without one gives 4a. Settles `OI-60` and `RISK-no-spanish-voice` |
| Speed conversion | unit | Multiplier 1.0 gives the engine's normal rate, 0.5 and 2.0 give half and double |
| UC-TTS-listen-to-content 6a, 7a, `*b` | — | Tested under `UC-TTS-control-playback` |
| UC-TTS-control-playback 1 to 4 | widget | Pause silences the engine and shows Resume; Resume speaks the rest of the paragraph and shows Pause |
| UC-TTS-control-playback pause position | unit | With progress events, resume starts at the pause offset; with none, at the paragraph start; a skip or Replay clears `pausedAt` |
| UC-TTS-control-playback 5 to 8 | widget | Skip forward and Skip back start the next and previous paragraph from the beginning, in the selected language and at the current speed |
| UC-TTS-control-playback 9 to 11, 11a | widget | Replay starts paragraph 0; after the last paragraph completes only Replay shows |
| UC-TTS-control-playback 5a | widget | A skip while paused moves the paragraph, speaks nothing, and Resume is still shown; Resume then reads that paragraph |
| UC-TTS-control-playback 5b | widget | Skip forward on the last paragraph while paused shows finished; Replay restarts |
| UC-TTS-control-playback 6a | widget | Skip forward on the last paragraph while reading shows finished with only Replay |
| UC-TTS-control-playback 8a | widget | Skip back on the first paragraph restarts it |
| UC-TTS-control-playback 9a | widget | Replay works from paused and from finished |
| UC-TTS-control-playback stale result | unit | A `cancelled` or late `completed` from a paragraph already left changes nothing; Skip forward during reading advances exactly once |
| UC-TTS-control-playback `*a` | widget | Leaving the screen while reading, paused or finished removes the controls, and returning shows Listen and nothing remembered |
| UC-TTS-control-playback `*b` | unit | `interrupt()` while reading pauses; while paused or finished it changes nothing; reading never resumes by itself |
| UC-TTS-control-playback `*b` | widget | Backgrounding, screen lock, audio focus lost and headphones unplugged each leave reading paused with Resume shown |
| UC-TTS-control-playback `*c` | unit | The session and service never read or change the device volume |
| UC-TTS-control-playback `*d` | widget | An engine error or no voice on resume, skip, Replay or the automatic advance shows the message and Replay, reads nothing in another language, and the rest of the screen works; Replay with a working engine reads from paragraph 0 |
| UC-TTS-control-playback other settings | unit | A changed speed or language is used by the next skip or Replay |
| UC-TTS-control-playback controls | widget | Every control has a semantics label in both languages and none overflows at each text size |
| UC-TTS-control-playback real engine | manual (8.2.10) | On one iOS and one Android device: resume lands near the pause point, a call, another app's audio and unplugged headphones pause reading, with VoiceOver and TalkBack on |
| UC-TTS-voice-speed 1, 2 | widget | Settings shows the four speeds with the one in effect selected; a new device shows 1x |
| UC-TTS-voice-speed 3, 4 | widget | Selecting a speed shows it selected and leaves `Preferences.current` unchanged |
| UC-TTS-voice-speed 5, 6 | widget | Save writes once; a reload shows the new speed |
| UC-TTS-voice-speed 8 | unit | The next `ReadingSession` start, and later skip and Replay, pass the new speed to the fake service |
| UC-TTS-voice-speed 5a | widget | Leaving Settings without Save keeps the old speed, and the next reading uses it |
| UC-TTS-voice-speed 6a | widget | A failed save leaves the new speed in effect for the session, shows Settings' failure message, and leaves the stored record unchanged |
| UC-TTS-voice-speed 6b | unit | A converted rate outside a fake engine's range is clamped to it, and the Preferences value is unchanged |
| UC-TTS-voice-speed `*a` | widget | Opening Settings while reading has stopped it, and returning does not restart it |
| UC-TTS-voice-speed validation | unit | A stored speed of 1.1 loads as 1.0 |
| UC-TTS-voice-speed label | widget | The speeds read "1.25x" in English and "1,25x" in Spanish |
| UC-TTS-voice-speed screen reader and size | widget | Each option's semantics label includes the speed and whether it is selected, and no option overflows at each text size in both languages |
| UC-TTS-voice-speed reset | widget | After Preferences' reset the selector shows 1x |
| UC-TTS-voice-speed real engine | manual (8.2.10) | On one iOS and one Android device, all four speeds are audibly distinct and in order. Settles `OI-33` |

## Changes to the architecture-of-record

- Section 5.2, Speech row: add the audio-session plugin (`audio_session`) to the dependencies. It reports phone calls, other apps' audio and headphones being unplugged, which `flutter_tts` does not (`UC-TTS-control-playback` `*b`).
- Section 8.2.1 (Error handling): add that speech failures (`noVoice`, `engineError`) are typed results returned by the Speech component and shown as a message in the selected language, never an exception's own message.

## Open questions & risks

- **Android emulator run (API 37, 2026-12-03).** With the real engine: Pause, Resume and Replay worked; Resume continued mid-description (a full read took 25 s, the rest after pausing at about 11 s took 13 s); backgrounding and a phone call left reading paused; the engine did not take audio focus from the app. Unplugged headphones, another app's audio, iOS and screen readers are still unrun.
- **Controls appear before the engine confirms it started.** The session is `reading` once a voice is chosen, so on a start failure (5a) the status can show briefly before Listen returns with the message. Avoiding it needs a "started" signal on `SpeechService`.
- **An engine that never answers.** There is no start timeout: if the engine sends neither a start nor an error, the status stays until the visitor leaves the screen. Needs a device run.
- **Voice list fields and locale preference (`OI-60`).** `getVoices` returns different fields on iOS and Android (Android has an installed flag and a network flag), and the US-locale preference is a guess. Both need a device run. If neither platform marks an uninstalled voice, 4a can only be seen by a failed start (5a).
- **Paragraph breaks (`OI-21`, `OI-56`).** The rule used here is one or more blank lines. None of the 108 bundled descriptions contains any line break, so each is one paragraph: Skip back restarts the description and Skip forward ends it. If the content gains another separator, the splitter changes, and nothing else does.
- **`OI-52`.** Until it is decided, English fallback text is not read (2a). The spike showed it only sounds right if the app switches to an English voice for that text; if the team decides to read it, 2a, the session and each text's language tag change.
- **Voices that need a download or the network.** `RISK-no-spanish-voice` covers a missing voice; this adds the case of a voice that exists but cannot start. It is handled as 5a, and the use case's 4a wording ("no voice") does not distinguish them. The wording of the messages is `OI-37`.
- **Speed mapping on iOS** was not tested. The rate scale may differ, and 2x may cap at the engine's maximum (`OI-33`). Only an iOS run can settle it.
- **Voice speed steps** are settled at 0.75x, 1x, 1.25x and 1.5x (`OI-34`); the Speech component works for any multiplier.
- **Exhibit screen.** It currently reads its title because exhibits have no descriptions yet (`OI-56`). The use case says only descriptions are read, so the exhibit Listen is hidden under PRE-2 until they exist.
- **Screen reader and TTS speaking together** is `OI-20`, unresolved. The controls add no spoken announcement when Pause and Resume swap, so the app does not add a second voice.
- **Pause position.** `pausedAt` depends on the engine's word-progress events, whose offsets were not checked on either platform. The manual pass must confirm resume lands near the pause; if an engine sends none, resume restarts the paragraph (`OI-22`).
- **Interruptions** rely on the OS delivering audio-focus and unplug events. Only a device run settles it. Some Android speech engine might itself take audio focus when it starts, which would pause every reading at once; the emulator's engine did not.
- **Refused audio.** Speech is asked for before the device answers, so a word may be heard before reading pauses. A call needs a device run.
- **Specification wording.** Four small gaps in the use case are settled here and should be edited into it: `*d` also covers a failure while moving on to the next paragraph, and ends as finished with Replay; 8a while paused stays paused at the first paragraph; `pausedAt` is a character offset from the engine's progress; and Replay works while reading.
- **Settings after a skip** can only matter if a speed or language control appears on the reading screen, because opening Settings ends reading (`*a`). The session reads them per paragraph regardless.
- **Voice speed depends on the Preferences design (`design/pref`, unmerged).** It replaces that design's voice-speed placeholder (its test 3c) and uses its `SettingsDraft`, save result and `SharedPreferencesStore`. Build `UC-TTS-voice-speed` after it. `pref.md` should add that a stored voice speed not in the four loads as 1.0, and reword 3c once this is built.
- **No sample voice (`OI-53`).** A visitor hears a new speed only on the next Listen. Not built, as the use case says.
- **Speed mapping on iOS** (above) also decides whether 6b ever occurs.
