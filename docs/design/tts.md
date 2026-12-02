# Text-to-Speech Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `UC-TTS`

> **Realizes:** `UC-TTS-listen-to-content`, `UC-TTS-control-playback`, `FR-TTS-read-description`, `FR-TTS-stop-on-leave`
> **Depends on:** `BR-accessibility-standard`, `BR-monnig-funds-costs`, `SI-device-speech`, `DE-device-tts`, `KD-flutter-tts`, `FR-LANG-content-fallback`, `FR-LANG-interface-text`, `USE-screen-reader`, `USE-text-scaling`, `FR-CONTENT-visitor-read-only`, `OI-22`; architecture sections [8.2.1](architectural-design.md#821-error-handling-draft), [8.2.4](architectural-design.md#824-code-conventions-draft), [8.2.10](architectural-design.md#8210-testing-draft)
> **See:** [use cases](../requirements/use-cases.md#uc-tts-listen-to-content-listen-to-content) and [control playback](../requirements/use-cases.md#uc-tts-control-playback-control-text-to-speech-playback), [specification](../requirements/software-requirements-specification.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `b4d1488`

---

## Overview

Text-to-speech reads a meteorite's or exhibit's description aloud. It is the `TTS` area, the Speech component of the [architecture-of-record](architectural-design.md#52-use-case-areas-and-components), and the only component that talks to the device speech engine (`KD-flutter-tts`). Meteorite and exhibit screens (`DAT`, `TOUR`) use it through a `ListenButton`. It reads the voice language and speed from Preferences and the text from the screen. It saves nothing (POST-2).

The app already has a `SpeechService` interface, a `FakeSpeechService`, and a `ListenButton` (`app/lib/speech/`). This design changes the interface to read a list of paragraphs, adds a per-screen `ReadingSession`, and adds the real `flutter_tts` implementation. `UC-TTS-control-playback` extends the same session with Pause, Resume, Skip forward, Skip back and Replay, adds a `PlaybackControls` widget, and adds an `InterruptionListener` for the interruptions in its `*b`. The session reads the language and speed from Preferences at the start of each paragraph, so a change applies to whatever is read after a skip or Replay. It adds rules to the architecture (see "Changes to the architecture-of-record").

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
        +pausedAt
        +failure
        +start(text, language, speed)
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
        +voiceAvailable(language) bool
        +speakParagraph(text, language, speed, onProgress) SpeechResult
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
    ListenButton --> PlaybackControls
    PlaybackControls --> ReadingSession
    InterruptionListener --> ReadingSession : interrupt()
    ReadingSession --> SpeechService
    SpeechService <|-- FlutterTtsSpeechService
    SpeechService <|-- FakeSpeechService
    ListenButton ..> Meteorite : text from the screen
```

- `speech/speech_service.dart` (reused, changed): the interface. It drops the single-string `speak` and the shared `PlaybackState`, and gains `voiceAvailable`, `speakParagraph`, and a typed `SpeechResult` (`completed`, `cancelled`, `noVoice`, `engineError`). `stop()` makes a pending `speakParagraph` complete with `cancelled`. `speakParagraph` takes an `onProgress` callback fed by the engine's word-progress events, so the session knows how far into the paragraph reading is. It keeps `FakeSpeechService`, updated to the new interface, so tests never call the engine (8.2.10). The fake lets a test script each result and fire a completion or progress event by hand.
- `speech/flutter_tts_speech_service.dart` (new): wraps the plugin. The only file that imports `flutter_tts`. Converts the speed multiplier to the engine rate.
- `speech/reading_session.dart` (new): one per screen. Holds `paragraphs`, `currentParagraph` and `playbackState`, splits the text, and moves from paragraph to paragraph. Control playback adds the methods above, `pausedAt` (a character offset in the current paragraph) and `failure` (none, `noVoice` or `engineError`, shown with Replay after `*d`).
- `speech/listen_button.dart` (reused, changed): creates the session, shows Listen or `PlaybackControls`, and stops it when the screen is left.
- `speech/playback_controls.dart` (new): Pause and Resume in one place (only one shows), Skip back, Skip forward and Replay, laid out so they wrap rather than overflow at every text size. While reading or paused all show; when finished only Replay shows (11a); after a failure the message and Replay show.
- `speech/interruption_listener.dart` (new): the only file that imports `audio_session` and observes the app lifecycle. It calls `session.interrupt()`.
- `collection/meteorite.dart` (reused, `DAT`): `descriptionFor` must tell "no translation" apart from "no description". That change is made when `FR-LANG-content-fallback` is built; this design only needs the distinction to exist.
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

## API contract

This area has no network API (architecture 8.2.3). The contract is the Dart interface between a screen and the Speech component. Failures are typed results, never exceptions or an exception's own message (8.2.1, with the rule added below).

| Call | Caller | Input | Success | Failures, by extension |
|---|---|---|---|---|
| `ReadingSession.start` | `ListenButton`, only for the screen it is on | the description text in the selected language (or none), language code, speed multiplier | state `reading`, `currentParagraph` = 0 | 2a: `notTranslated`. 4a: `noVoice`. 5a: `engineError`. 3a is not a failure: the whole text is one paragraph. |
| `SpeechService.voiceAvailable` | `ReadingSession` | language code | `true` or `false` | None. A plugin error returns `false`. |
| `SpeechService.speakParagraph` | `ReadingSession` | paragraph text, language code, speed multiplier | completes when that paragraph has been read | `noVoice` or `engineError` as a `SpeechResult` |
| `SpeechService.stop` | `ReadingSession`, on leaving the screen (`*a`), and on pause, skip and replay | none | reading stops; a pending `speakParagraph` completes with `cancelled` | None |
| `ReadingSession.pause` | `PlaybackControls`, only while reading | none | Paused; `pausedAt` set to the offset of the word being read (step 2) | Ignored in any other state |
| `ReadingSession.resume` | `PlaybackControls`, only while paused | none | Reading continues from `pausedAt`, or from the paragraph start if no progress event arrived (`OI-22`) (step 4) | `*d`: finished, with `failure` |
| `ReadingSession.skipForward` | `PlaybackControls` | none | The next paragraph from its beginning (step 6). While paused it stays paused there (5a). On the last paragraph: finished (6a, 5b) | `*d` |
| `ReadingSession.skipBack` | `PlaybackControls` | none | The previous paragraph from its beginning (step 8). On the first paragraph it restarts that one (8a). Stays paused if paused (5a) | `*d` |
| `ReadingSession.replay` | `PlaybackControls`, any state that shows controls | none | Reading from paragraph 0, `pausedAt` cleared (step 10, 9a) | `*d` |
| `ReadingSession.interrupt` | `InterruptionListener` | none | While reading: as `pause` (`*b1`). In any other state: no change | None |

The session's fields match the use case's Associated Information (`paragraphs`, `playbackState`, `currentParagraph`, `pausedAt`), all in memory only. `failure` is added so that `*d` needs no fourth state. The session ignores any result from a `speakParagraph` call it has since moved off. A failure in `ReadingSession.start` is `UC-TTS-listen-to-content` 5a; a failure after reading has started is `*d`, whether it happens on resume, skip, Replay or the automatic move to the next paragraph.

## Key decisions

**One paragraph per engine call, advancing when each one completes.** Rejected: handing the whole description to the engine in one call. `flutter_tts` has no paragraph skip, so the app could not know the position or support Skip and Replay (`UC-TTS-control-playback`), and the engine's own pause is not reliable on every platform.

**Reading state lives in a per-screen `ReadingSession`, not in the shared `SpeechService`.** Rejected: keeping `playbackState` in the service, which is how the scaffold started. One service instance serves every screen, so a second screen would show the first screen's "Reading" state and break "one reader at a time". The service stays a thin engine wrapper.

**Leaving the screen is detected by the screen being covered or hidden, not by `dispose`.** Rejected: calling `stop` only from `dispose` (the scaffold's approach). Opening Settings or another meteorite pushes a screen over this one, and each bottom tab keeps its screen alive in an `IndexedStack`, so `dispose` does not run for those (`*a`). The build must observe route changes and tab switches (`RouteObserver` or equivalent).

**"No voice" is decided from the engine's answers, not from the language list.** `voiceAvailable` is false when `isLanguageAvailable` is false or `setLanguage` fails. A failure to start after that is `engineError` (5a). Rejected: trusting `isLanguageAvailable` alone. A spike on an Android emulator (API 37, Google TTS) showed it returned true for languages whose voices were marked not installed or network-only, so a "voice" can exist on paper and still fail to start.

**The Speech component converts the speed multiplier to the engine rate.** In the spike the plugin's rate 0.5 was normal on Android, so the working rule is rate = 0.5 × multiplier, and 2x maps to the plugin's maximum of 1.0. Rejected: passing a raw rate through the interface, because screens and Preferences would then depend on one platform's scale. The mapping was only tried on Android, so it is unverified on iOS (see Open questions).

**Pause stops the engine and records where it was; Resume speaks the rest of the paragraph from there.** The service reports word progress through `onProgress`, and `pausedAt` is the offset of the last word reached. Rejected: the plugin's own `pause()`, which behaves differently on iOS and Android and reports no position. If an engine sends no progress, resume restarts the paragraph (`OI-22`). Skip and Replay clear `pausedAt`.

**A result from a paragraph the session has left is ignored.** Each `speakParagraph` call is tagged, and only the latest tag may advance the session. Without it, the `stop()` that a skip, Pause or Replay issues could also complete the old paragraph and advance a second time, or finish early. Rejected: trusting each platform's cancel and completion callbacks to stay distinct, since they differ between Android and iOS.

**Interruptions come from `audio_session` and the app lifecycle, not `flutter_tts`.** The plugin does not report phone calls, another app's audio, headphones unplugged or Bluetooth disconnecting (`*b`). `audio_session` reports them, and the lifecycle `paused` and `hidden` states cover backgrounding and screen lock. `inactive` (Control Center, the notification shade) is not an interruption. Rejected: the lifecycle alone, which would miss a call or unplugging on Android.

**After a speech failure the state is finished, with `failure` set.** Replay stays (`*d2`) and the use case's three states stay three. Rejected: a fourth `failed` state.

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

## Changes to the architecture-of-record

- Section 5.2, Speech row: add the audio-session plugin (`audio_session`) to the dependencies. It reports phone calls, other apps' audio and headphones being unplugged, which `flutter_tts` does not (`UC-TTS-control-playback` `*b`).
- Section 8.2.1 (Error handling): add that speech failures (`noVoice`, `engineError`) are typed results returned by the Speech component and shown as a message in the selected language, never an exception's own message.

## Open questions & risks

- **Paragraph breaks (`OI-21`, `OI-56`).** The rule used here, one or more blank lines, is a guess about the data. If real descriptions use another separator, the splitter changes, and nothing else does.
- **`OI-52`.** Until it is decided, English fallback text is not read (2a). The spike showed it only sounds right if the app switches to an English voice for that text; if the team decides to read it, 2a, the session and each text's language tag change.
- **Voices that need a download or the network.** `RISK-no-spanish-voice` covers a missing voice; this adds the case of a voice that exists but cannot start. It is handled as 5a, and the use case's 4a wording ("no voice") does not distinguish them. The wording of the messages is `OI-37`.
- **Speed mapping on iOS** was not tested. The rate scale may differ, and 2x may cap at the engine's maximum (`OI-33`). Only an iOS run can settle it.
- **Voice speed steps.** `OI-34` fixes the steps at 0.75x, 1x, 1.25x and 1.5x, and this design works for any multiplier. Whether the team wants 0.5x and 2x instead is a decision for `UC-TTS-voice-speed`.
- **Exhibit screen.** It currently reads its title because exhibits have no descriptions yet (`OI-56`). The use case says only descriptions are read, so the exhibit Listen is hidden under PRE-2 until they exist.
- **Screen reader and TTS speaking together** is `OI-20`, unresolved. The controls add no spoken announcement when Pause and Resume swap, so the app does not add a second voice.
- **Pause position.** `pausedAt` depends on the engine's word-progress events, whose offsets were not checked on either platform. The manual pass must confirm resume lands near the pause; if an engine sends none, resume restarts the paragraph (`OI-22`).
- **Interruptions** rely on the OS delivering audio-focus and unplug events. Only a device run settles it. If `audio_session` is refused, `*b` is limited to backgrounding and screen lock.
- **Specification wording.** Four small gaps in the use case are settled here and should be edited into it: `*d` also covers a failure while moving on to the next paragraph, and ends as finished with Replay; 8a while paused stays paused at the first paragraph; `pausedAt` is a character offset from the engine's progress; and Replay works while reading.
- **Settings after a skip** can only matter if a speed or language control appears on the reading screen, because opening Settings ends reading (`*a`). The session reads them per paragraph regardless.
