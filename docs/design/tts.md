# Text-to-Speech Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `UC-TTS`

> **Realizes:** `UC-TTS-listen-to-content`, `FR-TTS-read-description`, `FR-TTS-stop-on-leave`
> **Depends on:** `BR-accessibility-standard`, `BR-monnig-funds-costs`, `SI-device-speech`, `DE-device-tts`, `KD-flutter-tts`, `FR-LANG-content-fallback`, `FR-LANG-interface-text`, `USE-screen-reader`, `USE-text-scaling`, `FR-CONTENT-visitor-read-only`; architecture sections [8.2.1](architectural-design.md#821-error-handling-draft), [8.2.4](architectural-design.md#824-code-conventions-draft), [8.2.10](architectural-design.md#8210-testing-draft)
> **See:** [use cases](../requirements/use-cases.md#uc-tts-listen-to-content-listen-to-content), [specification](../requirements/software-requirements-specification.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `b4d1488`

---

## Overview

Text-to-speech reads a meteorite's or exhibit's description aloud. It is the `TTS` area, the Speech component of the [architecture-of-record](architectural-design.md#52-use-case-areas-and-components), and the only component that talks to the device speech engine (`KD-flutter-tts`). Meteorite and exhibit screens (`DAT`, `TOUR`) use it through a `ListenButton`. It reads the voice language and speed from Preferences and the text from the screen. It saves nothing (POST-2).

The app already has a `SpeechService` interface, a `FakeSpeechService`, and a `ListenButton` (`app/lib/speech/`). This design changes the interface to read a list of paragraphs, adds a per-screen `ReadingSession`, and adds the real `flutter_tts` implementation. It adds one rule to the architecture (see "Changes to the architecture-of-record").

**Speed.** The Speech component takes the voice speed as a multiplier of normal, where `1.0` is normal, `2.0` is twice as fast and `0.5` is half speed. It converts the multiplier to the engine's own rate. Which multipliers the visitor can choose is `UC-TTS-voice-speed`'s decision (`OI-34`), not this design's.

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
        +currentParagraph
        +playbackState
        +start(text, language, speed)
        +stop()
    }
    class SpeechService {
        <<reused, interface changed>>
        +voiceAvailable(language) bool
        +speakParagraph(text, language, speed) SpeechResult
        +stop()
    }
    class FlutterTtsSpeechService {
        <<new>>
    }
    class FakeSpeechService {
        <<reused>>
    }
    class Meteorite {
        <<reused, DAT>>
        +descriptionFor(language)
    }
    ListenButton --> ReadingSession
    ReadingSession --> SpeechService
    SpeechService <|-- FlutterTtsSpeechService
    SpeechService <|-- FakeSpeechService
    ListenButton ..> Meteorite : text from the screen
```

- `speech/speech_service.dart` (reused, changed): the interface. It drops the single-string `speak` and the shared `PlaybackState`, and gains `voiceAvailable`, `speakParagraph`, and a typed `SpeechResult`. It keeps `FakeSpeechService`, updated to the new interface, so tests never call the engine (8.2.10).
- `speech/flutter_tts_speech_service.dart` (new): wraps the plugin. The only file that imports `flutter_tts`. Converts the speed multiplier to the engine rate.
- `speech/reading_session.dart` (new): one per screen. Holds `paragraphs`, `currentParagraph` and `playbackState`, splits the text, and moves from paragraph to paragraph. `UC-TTS-control-playback` builds on it.
- `speech/listen_button.dart` (reused, changed): creates the session, shows Listen or the controls, and stops it when the screen is left.
- `collection/meteorite.dart` (reused, `DAT`): `descriptionFor` must tell "no translation" apart from "no description". That change is made when `FR-LANG-content-fallback` is built; this design only needs the distinction to exist.
- `l10n/app_en.arb`, `app_es.arb` (reused): new strings for the 2a, 4a and 5a messages.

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
    LB->>RS: start(text, language, speed)
    alt no translation in the selected language (2a)
        RS-->>LB: notTranslated
        LB-->>V: message; Listen stays (2a1, 2a2)
    else
        RS->>RS: split into paragraphs at paragraph breaks (step 3, 3a)
        RS->>SS: voiceAvailable(language) (step 4)
        SS->>E: isLanguageAvailable, setLanguage
        alt no voice for the language (4a)
            RS-->>LB: noVoice
            LB-->>V: message; Listen stays (4a1, 4a2)
        else
            RS->>SS: speakParagraph(paragraph 0, language, speed) (step 5)
            SS->>E: speak
            alt engine fails to start (5a)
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

Extensions 6a, 7a and `*b` are `UC-TTS-control-playback`. Extensions `*c` and `*d` change nothing: the Speech component never reads or changes the device volume, and Listen carries a semantics label.

## API contract

This area has no network API (architecture 8.2.3). The contract is the Dart interface between a screen and the Speech component. Failures are typed results, never exceptions or an exception's own message (8.2.1, with the rule added below).

| Call | Caller | Input | Success | Failures, by extension |
|---|---|---|---|---|
| `ReadingSession.start` | `ListenButton`, only for the screen it is on | the description text in the selected language (or none), language code, speed multiplier | state `reading`, `currentParagraph` = 0 | 2a: `notTranslated`. 4a: `noVoice`. 5a: `engineError`. 3a is not a failure: the whole text is one paragraph. |
| `SpeechService.voiceAvailable` | `ReadingSession` | language code | `true` or `false` | None. A plugin error returns `false`. |
| `SpeechService.speakParagraph` | `ReadingSession` | paragraph text, language code, speed multiplier | completes when that paragraph has been read | `noVoice` or `engineError` as a `SpeechResult` |
| `SpeechService.stop` | `ReadingSession`, on leaving the screen (`*a`) | none | reading stops; state returns to idle | None |

The session's fields match the use case's Associated Information (`paragraphs`, `playbackState`, `currentParagraph`), all in memory only.

## Key decisions

**One paragraph per engine call, advancing when each one completes.** Rejected: handing the whole description to the engine in one call. `flutter_tts` has no paragraph skip, so the app could not know the position or support Skip and Replay (`UC-TTS-control-playback`), and the engine's own pause is not reliable on every platform.

**Reading state lives in a per-screen `ReadingSession`, not in the shared `SpeechService`.** Rejected: keeping `playbackState` in the service, which is how the scaffold started. One service instance serves every screen, so a second screen would show the first screen's "Reading" state and break "one reader at a time". The service stays a thin engine wrapper.

**Leaving the screen is detected by the screen being covered or hidden, not by `dispose`.** Rejected: calling `stop` only from `dispose` (the scaffold's approach). Opening Settings or another meteorite pushes a screen over this one, and each bottom tab keeps its screen alive in an `IndexedStack`, so `dispose` does not run for those (`*a`). The build must observe route changes and tab switches (`RouteObserver` or equivalent).

**"No voice" is decided from the engine's answers, not from the language list.** `voiceAvailable` is false when `isLanguageAvailable` is false or `setLanguage` fails. A failure to start after that is `engineError` (5a). Rejected: trusting `isLanguageAvailable` alone. A spike on an Android emulator (API 37, Google TTS) showed it returned true for languages whose voices were marked not installed or network-only, so a "voice" can exist on paper and still fail to start.

**The Speech component converts the speed multiplier to the engine rate.** In the spike the plugin's rate 0.5 was normal on Android, so the working rule is rate = 0.5 × multiplier, and 2x maps to the plugin's maximum of 1.0. Rejected: passing a raw rate through the interface, because screens and Preferences would then depend on one platform's scale. The mapping was only tried on Android, so it is unverified on iOS (see Open questions).

## Data model

No change. The reading state is held in memory for the screen that is reading and is never saved (POST-2, `FR-CONTENT-visitor-read-only`).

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
| Speed conversion | unit | Multiplier 1.0 gives the engine's normal rate, 0.5 and 2.0 give half and double |
| UC-TTS-listen-to-content 6a, 7a, `*b` | — | Tested under `UC-TTS-control-playback` |

## Changes to the architecture-of-record

- Section 8.2.1 (Error handling): add that speech failures (`noVoice`, `engineError`) are typed results returned by the Speech component and shown as a message in the selected language, never an exception's own message.

## Open questions & risks

- **Paragraph breaks (`OI-21`, `OI-56`).** The rule used here, one or more blank lines, is a guess about the data. If real descriptions use another separator, the splitter changes, and nothing else does.
- **`OI-52`.** Until it is decided, English fallback text is not read (2a). The spike showed it only sounds right if the app switches to an English voice for that text; if the team decides to read it, 2a, the session and each text's language tag change.
- **Voices that need a download or the network.** `RISK-no-spanish-voice` covers a missing voice; this adds the case of a voice that exists but cannot start. It is handled as 5a, and the use case's 4a wording ("no voice") does not distinguish them. The wording of the messages is `OI-37`.
- **Speed mapping on iOS** was not tested. The rate scale may differ, and 2x may cap at the engine's maximum (`OI-33`). Only an iOS run can settle it.
- **Voice speed steps.** `OI-34` fixes the steps at 0.75x, 1x, 1.25x and 1.5x, and this design works for any multiplier. Whether the team wants 0.5x and 2x instead is a decision for `UC-TTS-voice-speed`.
- **Exhibit screen.** It currently reads its title because exhibits have no descriptions yet (`OI-56`). The use case says only descriptions are read, so the exhibit Listen is hidden under PRE-2 until they exist.
- **Screen reader and TTS speaking together** is `OI-20`, unresolved.
