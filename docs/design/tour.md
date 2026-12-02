# Gallery Tour Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `TOUR`

> **Realizes:** `UC-TOUR-view-gallery-map`, `UC-TOUR-browse-gallery-section`, `UI-room-selection`
> **Depends on:** `BR-permanent-exhibit`, `BR-only-admin-can-edit-database`, `BR-accessibility-standard`, `FR-CONTENT-visitor-read-only`, `FR-DATA-load-failure`, `FR-DATA-missing-field`, `FR-LANG-interface-text`, `FR-PREF-apply-everywhere`, `FR-LANG-content-fallback` (Proposed), `USE-screen-reader`, `USE-text-scaling`, `ROB-no-crash-on-bad-data`, `SCA-full-collection`, `OE-remote-use`, `CO-monnig-branding`, `KD-bundled-content`, `KD-firestore`, `KD-state-provider`
> **See:** [use cases](../requirements/use-cases.md#tour-gallery-tour), [specification](../requirements/software-requirements-specification.md), [business rules](../requirements/business-rules.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `b4d1488`

---

_**How to use this document.** It follows the team's [design-of-record template](design-of-record.md), whose instructions apply to every section. One document for the `TOUR` area: the overview, class diagram and data model are **revised in place** as use cases are added, and the sequence diagrams, API contract rows and test rows are **appended**, one set per use case._

---

## Overview

The `TOUR` area is the **Tour** component ([use case areas](architectural-design.md#52-use-case-areas-and-components)) inside the Visitor App ([containers](architectural-design.md#51-containers)). It reads rooms and sections only through the **Content Repository**, here `GalleryRepository`. In release 1.0 that reads `assets/content/rooms.json` from the Bundled Content (`KD-bundled-content`); in the Spring it will read Firestore (`KD-firestore`), and no screen changes.

The **gallery map** (`UC-TOUR-view-gallery-map`) is the Map tab. It shows the floor plan picture with the names drawn over it by the app, and the same rooms as a list below. The app has no separate Home screen: "Home" in the use case is the tab bar, and the Map tab is its Gallery Map entry.

The **section screen** (`UC-TOUR-browse-gallery-section`) shows one section: its name, room, description and displays, with the meteorites in each display. It is opened with the section that arrived with the map, and looks up the listed meteorites through the `DAT` area's `MeteoriteRepository`. It is the only way from the gallery to a display or a meteorite.

This design changes one line of the architecture-of-record (see the end).

## Components & classes

```mermaid
classDiagram
    direction LR
    class GalleryMapScreen {
        <<changed>>
        -load()
    }
    class GalleryMapView {
        <<new>>
        +onRoom(room)
        +onSection(room, section)
    }
    class RoomScreen {
        <<changed>>
    }
    class SectionScreen {
        <<changed>>
    }
    class SectionDetails {
        <<new>>
        -load()
    }
    class ExhibitScreen {
        <<changed>>
    }
    class MeteoriteRepository {
        <<reused, DAT>>
        +getByMonnigNumber(n) Meteorite?
    }
    class MeteoriteDetailScreen {
        <<reused, DAT>>
    }
    class GalleryRepository {
        <<changed, interface>>
        +getMap() GalleryMap
        +getRooms() List~Room~
    }
    class BundledGalleryRepository {
        <<new>>
    }
    class FakeGalleryRepository {
        <<changed>>
    }
    class GalleryMap {
        <<new>>
        picture, size, landmarks
    }
    class Room {
        <<changed>>
        names, descriptions, button area
    }
    class Section {
        <<changed>>
        descriptions, displays
        region, label box
    }
    class Display {
        <<new>>
        number, name, meteorites
    }
    class DisplayedMeteorite {
        <<new>>
        name, monnigNumber
    }
    class ContentLoadException {
        <<shared, DAT design>>
    }
    class ContentErrorView {
        <<shared, DAT design>>
    }
    class NotIndicated {
        <<shared, DAT design>>
    }
    GalleryMapScreen --> GalleryRepository
    GalleryMapScreen --> GalleryMapView
    GalleryMapScreen --> RoomScreen
    GalleryMapScreen --> SectionScreen
    GalleryMapScreen --> ContentErrorView
    GalleryMapView --> GalleryMap
    GalleryMapView --> Room
    RoomScreen --> SectionScreen
    RoomScreen --> NotIndicated
    GalleryRepository <|.. BundledGalleryRepository
    GalleryRepository <|.. FakeGalleryRepository
    BundledGalleryRepository ..> ContentLoadException : throws
    Room --> Section
    SectionScreen --> SectionDetails
    SectionDetails --> MeteoriteRepository
    SectionDetails --> ExhibitScreen
    SectionDetails --> MeteoriteDetailScreen
    SectionDetails --> ContentErrorView
    SectionDetails --> NotIndicated
    Section --> Display
    Display --> DisplayedMeteorite
```

- [`app/lib/tour/screens/gallery_map_screen.dart`](../../app/lib/tour/screens/gallery_map_screen.dart) (changed): stops using `PlaceholderPage`. It is one scroll view. The self-guided tour tile and the visitor information button stay as they are in **every** state; their own use cases design them. Below them is exactly one of four states: loading, load failed (3a), no rooms (3c), or the map with the room list under it. The state lives in the screen's own `State` (`KD-state-provider`).
- `app/lib/tour/screens/gallery_map_view.dart` (new): the picture, scaled to the screen's width, with the room buttons, section areas and labels over it. It converts a tap to map units and reports the room or section it hit, or nothing (5a). If the picture cannot be shown, the whole view, buttons and labels included, is replaced by the 3b message. The room list below it stays.
- [`app/lib/tour/screens/room_screen.dart`](../../app/lib/tour/screens/room_screen.dart) (changed): stops using `PlaceholderPage`. Shows the room's name, its description, and its sections by name in walking order, or the "no sections" message (6b). The name is a wrapping heading in the body, not the app bar title, which would cut a long name off at the largest text (`USE-text-scaling`). There is no Listen here or on the map (`UC-TTS-listen-to-content`, *Where Listen appears*).
- [`app/lib/tour/screens/section_screen.dart`](../../app/lib/tour/screens/section_screen.dart) (changed): stops using `PlaceholderPage`. It is given the **room and the section**, so the map and the room screen pass both. It holds only the scaffold, the Back button and `SectionDetails`.
- `app/lib/tour/screens/section_details.dart` (new): the section's content. In order: the section's name as a wrapping heading, its room's name, its description, then its displays, each with its meteorites under it. The self-guided tour will show the same widget with its own controls (`UC-TOUR-take-self-guided-tour` step 3). It shows exactly one of three states: loading, load failed (3a), or the details. The state lives in the widget's own `State` (`KD-state-provider`), and a result that arrives after the screen closes is dropped.
- [`app/lib/tour/screens/exhibit_screen.dart`](../../app/lib/tour/screens/exhibit_screen.dart) (changed): is given the room, section and display instead of a display number. `UC-TOUR-view-exhibit` designs the rest.
- [`app/lib/tour/gallery.dart`](../../app/lib/tour/gallery.dart) (changed): adds `GalleryMap`, the map areas on `Room` and `Section`, and the room's name and description per language. Adds `Display` and `DisplayedMeteorite`. On `Section`, `displays` replaces `displayNumbers`, and a description per language is added. Parsing never throws (§8.2.5).
- [`app/lib/tour/gallery_repository.dart`](../../app/lib/tour/gallery_repository.dart) (changed): adds `getMap()` to the interface and the fake. `getRoom` and `getSection` are reused unchanged, and return null for an unknown id.
- `app/lib/tour/bundled_gallery_repository.dart` (new): reads `rooms.json` through an injected `AssetBundle`, so tests can feed it bad files. It loads once per launch (§8.2.8), keeps **only a successful load**, and shares a load that is already running. It calls `loadString` with `cache: false`: Flutter's own asset cache keeps a failed load, so try again (3a2) would fail forever.
- `app/assets/content/rooms.json` (new): the rooms, their sections and the map areas. See the API contract.
- `app/assets/content/gallery-map.png` (new): [`modern-monning-map.svg`](../data/modern-monning-map.svg) exported at 2940 × 1660 with every `<text>` element removed, on an **opaque white** background. The walls, colors, theater, arrows and other shapes stay. The SVG is transparent outside the walls, where the room buttons, Entry and Exit sit, so a transparent export would hide them in dark mode.
- [`app/lib/app/theme.dart`](../../app/lib/app/theme.dart) (changed): the map label color, `#2A2438`, which is the drawing's own. [`app/lib/main.dart`](../../app/lib/main.dart) (changed): provides `BundledGalleryRepository`. [`app/pubspec.yaml`](../../app/pubspec.yaml) (changed): the two assets.
- `app/lib/l10n/app_en.arb` and `app_es.arb` (changed): the map load failure, "map could not be shown", "map is not available", "no sections", "section could not be loaded" and "no displays" messages; the Entry, Exit and Theater labels; the picture's screen reader label ("Gallery floor plan"); and, if the `DAT` area has not added them yet, the loading indicator's label and the "Not translated" marker.
- **Shared pieces from the `DAT` design** (`docs/design/dat.md`, on the `design/dat` branch): `ContentLoadException`, `ContentErrorView` and `NotIndicated`, under `app/lib/shared/`. Whichever area is built first creates them as that design describes; this design does not redefine them.

## Sequence

### UC-TOUR-view-gallery-map: viewing the gallery map

```mermaid
sequenceDiagram
    actor V as Visitor
    participant M as GalleryMapScreen
    participant R as GalleryRepository
    participant RS as RoomScreen
    participant S as SectionScreen
    V->>M: Select the Map tab (step 1)
    M->>R: getMap() and getRooms() (step 2)
    alt cannot be loaded (3a)
        R-->>M: ContentLoadException
        M-->>V: ContentErrorView with try again (3a1)
    else no rooms (3c)
        R-->>M: an empty list
        M-->>V: The gallery map is not available (3c1)
    else loaded
        R-->>M: the map and the rooms (step 3)
        alt the picture can be shown
            M-->>V: Picture, names, room buttons, room list (steps 4, 4a1)
        else the picture cannot be shown (3b)
            M-->>V: Message, and the room list only (3b1)
        end
        alt a room button or a list row (step 5)
            V->>M: Tap a room
            M->>RS: Open the room (step 6)
            V->>RS: Select a section (step 7)
            RS->>S: Open the section (step 8)
        else a section on the map (5b)
            V->>M: Tap a section
            M->>S: Open the section (5b1)
        end
    end
```

Back always pops to the screen the visitor came from (5b2, 6d, 8a). Each screen stays mounted under the one it opened, so nothing reloads. `HomeShell` keeps each tab alive in an `IndexedStack` ([`home_shell.dart`](../../app/lib/app/home_shell.dart)), so switching tabs and coming back finds the Map tab as it was (\*a).

The app loads the Map tab as soon as the tabs open, because it is the first tab. Step 1 is then selecting a tab that is already loaded or loading.

### UC-TOUR-browse-gallery-section: browsing a section

```mermaid
sequenceDiagram
    actor V as Visitor
    participant S as SectionScreen, SectionDetails
    participant M as MeteoriteRepository
    participant E as ExhibitScreen
    participant D as MeteoriteDetailScreen
    V->>S: Select a section on a room screen or the map (step 1)
    Note over S: The section itself arrived with the map
    opt a display lists a meteorite with a monnigNumber
        S->>M: getByMonnigNumber for each one (step 2)
    end
    alt the meteorites cannot be loaded (3a)
        M-->>S: ContentLoadException
        S-->>V: ContentErrorView with try again (3a1)
        V->>S: Try again, back to step 2 (3a2)
    else
        M-->>S: Each record, or null (step 3)
        S-->>V: Name, room, description, displays and meteorites (step 4, 4a to 4d)
        alt a display
            V->>S: Select a display (step 5)
            S->>E: Open the display (step 6)
        else a meteorite (5a)
            V->>S: Select a meteorite
            S->>D: Open the returned record (5a1)
        end
    end
```

Back pops to the room screen or the map, whichever opened the section (\*a). The section screen stays mounted under the screen it opens, so coming back keeps its place and loads nothing (6a).

## API contract

Release 1.0 calls no API (§8.2.3). These are the on-device contracts. The only error shape is `ContentLoadException` (§8.2.1).

| Operation | Caller (who may) | Request | Success | Errors, by extension |
|---|---|---|---|---|
| `GalleryRepository.getMap()` | `GalleryMapScreen` (any visitor, read only) | None | The picture's asset path, its size in map units, and the landmarks | 3a: `ContentLoadException`. A missing picture is **not** an error here: the map and rooms still return, and the image widget reports it (3b). If the file's map part, picture path or size is missing or malformed, the map returns with no picture, which is also 3b |
| `GalleryRepository.getRooms()` | Tour screens (any visitor, read only) | None | Every room in walking order, each with its sections in walking order. May be empty (3c) | 3a: `ContentLoadException` |
| `assets/content/rooms.json` | Edited by the team; read by `BundledGalleryRepository` only | None | See the file rules below | 3a: the file is missing, is not valid JSON, is not an object, has no list of rooms, or has rooms but none is readable. 3c: the list of rooms is there and empty |
| `MeteoriteRepository.getByMonnigNumber(monnigNumber)` (reused from `DAT`; browse section) | `SectionDetails` (any visitor, read only) | A `monnigNumber` that a display lists | The record. The meteorite view is always opened with this record, as the `DAT` contract asks | Browse section 3a: `ContentLoadException`. Browse section 4d: `null` means the meteorite is hidden |

**File rules for `rooms.json`.** Field names are camelCase (§8.2.3) and follow `sections.json` and the model classes: `name`, not the use case's `roomName`. Text "per language" is an object keyed by language code, as in the `DAT` design.

- **Map:** the picture's asset path, its size (1470 × 830 units), and three landmarks (`entry`, `exit`, `theater`), each with a label box. The theater also has an area. Landmark words come from Localization. A malformed landmark is not drawn.
- **Room:** `id`, `name` per language, `order`, an optional `description` per language, a button area, and its `sections`.
- **Section:** `id`, `name`, `order`, an optional `description` per language, its `displays` in walking order, a region, and a label box. The name is one English text in release 1.0.
- **Display:** `number` (the case number on the floor plan), an optional `name`, and its `meteorites` in order. One with no readable number is left out. A missing or malformed list of displays or meteorites counts as empty (browse section 4b, 4c).
- **Meteorite in a display:** `name`, and `monnigNumber` **only if the meteorite is in the database**. An entry with neither is left out. When the record is found, its own name is shown, so the two cannot disagree on screen.
- A room or section with no `id` is left out. One with no `name` shows the missing-field text. One with a missing or malformed area is not drawn and cannot be tapped on the map, but stays in the lists. Blank text counts as missing.
- A room name, or a room or section description, is the selected language's text, else the English text, else missing. It is chosen when the screen is drawn, not when the file loads, because the Map tab stays open while the language changes (`FR-PREF-apply-everywhere`).
- The starting ids, names, orders and display numbers are those of [`sections.json`](../data/sections.json). Room names start **in English only**. A Spanish name is added when the gallery supplies one (`OI-61`).

**Areas** are polygons in the picture's own 1470 × 830 units, so one set of numbers holds at every screen size.

- **Section regions** follow the colored rectangles in the SVG and do not overlap. Stony Irons owns the strip it shares with History. The theater lies over parts of Stones, Irons and History, so it is tested first and opens nothing (5a).
- **Room buttons** sit in the empty space outside the walls, next to their room. At 328 logical pixels of map width (a 360-wide phone with 16 on each side), each is about 50 tall. The button's name fills its area, less a margin of 10 units.
- **Label boxes** keep each name inside its region and clear of the theater and the other shapes. Names are centered in their box, except Entry (left) and Exit (right), which sit against their arrows.

The starting numbers, checked against the SVG. Rectangles are left, top – right, bottom:

| Item | Area | Label box |
|---|---|---|
| Asteroids | 545, 410 – 757, 750 | 550, 420 – 752, 740 |
| History | polygon (22, 330) (525, 330) (525, 410) (545, 410) (545, 585) (22, 585) | 32, 480 – 535, 575 |
| Stones | 22, 38 – 440, 330 | 32, 48 – 430, 205 |
| Irons | 440, 38 – 757, 262 | 450, 48 – 747, 205 |
| Stony Irons | 525, 262 – 757, 410 | 535, 270 – 747, 400 |
| Impacts | 757, 262 – 1105, 562 | 767, 272 – 1095, 410 |
| Collisions | 757, 562 – 1105, 750 | 767, 572 – 1095, 740 |
| Texas Meteorites | 1105, 262 – 1435, 750 | 1115, 272 – 1425, 436 |
| Theater | 262, 215 – 525, 470 | 290, 240 – 497, 330 |
| Entry | None | 700, 760 – 1020, 830 |
| Exit | None | 1030, 760 – 1345, 830 |
| Room 1 button | 22, 605 – 530, 830 | Its area |
| Room 2 button | 783, 30 – 1095, 254 | Its area |
| Room 3 button | 1115, 30 – 1435, 254 | Its area |

## Key decisions

**Rooms open from buttons beside the floor plan; taps inside a room open its section.** The sections fill every room, so there is no bare room area to tap for step 5. Rejected: opening rooms only from the list, which drops step 5 from the map; and opening rooms from any tap, which reverses `OI-30`.

**The picture has no text; the app draws the names.** Rejected: showing the SVG as it is, because its labels shrink to 3 or 4 logical pixels on a phone and are English only; and drawing the SVG with `flutter_svg`, which is one more package for the maintainer (`CO-maintainer-stack`).

**Map labels shrink to fit their area and do not follow the text size. The list under the map does.** Labels that grew would overlap on a fixed picture (`USE-text-scaling`). A label wraps between words first, then shrinks from 14 logical pixels until it fits its box. It has no smallest size, because a minimum could cut a name off. On a 360-wide phone, the smallest is Asteroids, at about 10. Rejected: scaling both.

**Map labels use one dark color in light and dark mode.** It comes from the theme (§8.2.4). The picture is white or pale in both modes, under the room buttons too, so the usual dark-mode text color would be unreadable. Rejected: a second, dark picture.

**Room names ship in English until the gallery supplies Spanish ones.** Visitors using Spanish see the English name, unmarked, as the use case's *Language* note says. Rejected: translating them ourselves, because room names are gallery content (`BR-only-admin-can-edit-database`) and are not confirmed even in English (`OI-61`).

**Back goes to the screen the visitor came from.** Rejected: always showing the room screen, which a visitor who tapped a section on the map never opened.

**The room screen is given the loaded room.** Rooms arrive with the map, so there is no second load. 6c therefore cannot happen in release 1.0, nor in the Spring while the app reads each collection once per launch (`KD-firestore`). Rejected: reading the room again, which adds a failure state nothing can trigger.

**Sections are nested in their room, in one file.** Each section is in exactly one room. Rejected: separate files joined by id, which can disagree.

**Displays are nested in their section, in `rooms.json`.** Each display is in exactly one section, and one file cannot disagree with itself. Rejected: a separate `displays.json`, which adds a join and a second file that can fail.

**A meteorite in a display has a `monnigNumber` only when it is in the database.** A listed number that returns `null` is therefore hidden, and is not shown. An entry with no number shows its name and cannot be selected (4d). Rejected: a list of numbers only. A hidden record is never sent to visitors (`UC-ADM-update-content`), so the app could not tell a hidden meteorite from a missing one, and would have no name for the missing one.

**If the meteorites cannot be loaded, the whole section shows 3a.** The section itself arrived with the map, so this is the only way 3a can happen. Rejected: showing the names without links, which looks like 4d and hides the failure (`FR-DATA-load-failure` covers a partial load).

**A section whose displays list no numbers never asks for meteorites.** That is every section until the gallery supplies the lists (`OI-24`). Rejected: always loading them, because a damaged meteorite file would then break sections that do not need it.

**A display with no name is called "Display 13", from Localization.** Rejected: the missing-field text, which would make every row the same.

**The section's content is its own widget.** Rejected: giving `SectionScreen` tour controls that it does not need outside a tour.

## Data model

This is the first bundled gallery content. It adds **Section** between Room and Display, a room description, and the map picture and areas. `UC-TOUR-browse-gallery-section` adds a section description, and each display's optional name and ordered list of meteorites. The starting displays are the `displayNumbers` in `sections.json`. The domain model in the [specification](../requirements/software-requirements-specification.md) §7.1 now shows Section; the areas are drawing data and stay out of it. Nothing is stored on the device.

[`docs/data/sections.json`](../data/sections.json) stays as the record behind `OI-23`. The app never reads it. From now on, gallery content is edited in `rooms.json`.

## Reuse & cross-cutting

- **Error handling (§8.2.1):** the typed failure, the shared error view and the missing-field formatter. The map passes its own message to the error view.
- **Code conventions (§8.2.4), validation (§8.2.5), logging (§8.2.7), persistence (§8.2.8), testing (§8.2.10).** The 8.2 rules are still marked Draft in the architecture-of-record.
- **Screen reader:** the picture has one label, "Gallery floor plan" (§8.2.4, `USE-screen-reader`). After it, each room button and section area is a labeled button, read in walking order: a room, then its sections, then the next room. Entry, Theater and Exit follow as plain text, not buttons. Each drawn name is read once, not again as text. The room list repeats the rooms, as 4a1 asks. The loading indicator has a label.
- **Not translated:** marks a description shown in English while another language is selected. The marker is words, above the description, in the selected language, as in the `DAT` design. Names are never marked.
- **Section screen:** a row that can be selected is a labeled button. A meteorite that cannot be selected (4d) is plain text, not a disabled button. A missing section or meteorite name shows the missing-field text. There is no Listen (the use case's *No Listen* note).

## Tests

"Largest text" means the largest size the app offers, with a device text scale of 2.0.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-TOUR-view-gallery-map main | widget | The eight section names and three room buttons are shown. A room button opens its room screen, whose sections are in walking order. Selecting one opens that section |
| 2a | none in 1.0 | Cannot happen until `KD-firestore` |
| 3a (repository) | unit | A missing file, invalid JSON, a top level that is not an object, no list of rooms, and a non-empty list with no readable room each throw `ContentLoadException`. The next call reads again, and a successful load is read only once. The retry is tested with a `CachingAssetBundle`, which is what the app uses |
| 3a (screen) | widget | Message and try again are shown. A retry that works shows the map. The other tabs still open |
| 3b (repository) | unit | With readable rooms, a missing or malformed map part, picture path or size returns the rooms and a map with no picture, and throws nothing |
| 3b (screen) | widget | With no picture in the map, and with a picture that fails to load, the message and the room list are shown, no room button or map label is left, and a row opens its room |
| 3c | widget | With no rooms, the "not available" message is shown and no map |
| 4a, labels | widget | The picture has its label. Each room button and section area has one label, in walking order (room, its sections, next room). Entry, Theater and Exit are read and are not buttons |
| 4a, text size | widget | The room list and room screen do not overflow at the largest text, in both languages. A long room name wraps and is not cut off. The map labels stay inside their label boxes |
| 5a | widget | Tapping the theater, or outside the walls and buttons, opens nothing |
| 5b | widget | Tapping inside each of the eight sections opens that section. Back returns to the map |
| 6a | widget | No description shows the missing-field text. English only, with Spanish selected, shows the English text and the "Not translated" marker |
| 6b | widget | A room with no sections shows its name, description and the message |
| 6c | none in 1.0 | Cannot happen (see Key decisions) |
| 6d, 8a | widget | Back from the room shows the map at the same place. Back from the section shows the same room. Neither loads again |
| \*a | widget | Switching tabs and back keeps the Map tab's place |
| Language | widget | In Spanish, messages and landmark labels are Spanish. A room name with a Spanish text (from the fake) shows it, and one without shows the English name with no marker. Section names are the stored English names with no marker. Changing the language with the map already loaded changes all of these |
| Dark mode | widget | Map labels, including the room buttons, use the theme's map label color in both modes |
| `ROB-no-crash-on-bad-data` | unit | Missing and wrongly typed fields never throw. An item with a bad area stays in its list |
| Bundled content | unit | The real `rooms.json` has three rooms and eight sections, each with an area, and each section with a label box inside its region. Orders are unique among the rooms and within each room. No section regions or room buttons overlap. The picture exists and its corner pixels are opaque white |
| Tap size | manual | On a 360-wide phone, each room button is at least 48 logical pixels tall |
| Map in dark mode | manual | Every room button, Entry and Exit can be read in dark mode |
| `USE-screen-reader` | manual | A VoiceOver and a TalkBack pass over the map and a room screen |

The rows below are for `UC-TOUR-browse-gallery-section`.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-TOUR-browse-gallery-section main | widget | The name, room, description and displays are shown, the displays in file order, each with its meteorites. Selecting a display opens that display |
| 2a | none in 1.0 | Cannot happen until `KD-firestore` |
| 3a | widget | A failing meteorite load shows the section message and try again. A retry that works shows the details. The other tabs still open. A result that arrives after Back throws nothing |
| No listed numbers | widget | The meteorite repository is never called, and the section is shown even if a call would fail |
| 4a, language | widget | No description shows the missing-field text. English only, with Spanish selected, shows the English text and the "Not translated" marker |
| 4b | widget | With no displays, the name, room, description and message are shown |
| 4c | widget | A display with no meteorites is listed and opens |
| 4d | widget | A listed number that returns `null` is not shown. An entry with no number shows its name and opens nothing |
| 5a | widget | Selecting a meteorite opens View a Meteorite with the returned record |
| 6a | widget | Back from a display or a meteorite keeps the place, and nothing loads again |
| \*a | widget | Back goes to the room screen, or to the map if the section was opened there |
| \*b | widget | Switching tabs and back keeps the section screen's place |
| Display names | widget | A display with no name shows "Display" and its number, in both languages. One with a name shows it |
| Text size, screen reader | widget | With long names, nothing overflows at the largest text in both languages. Each row that can be selected has one label |
| `ROB-no-crash-on-bad-data` | unit | Missing and wrongly typed displays, meteorites and descriptions never throw |
| Bundled content | unit | Every `monnigNumber` in `rooms.json` is in `meteorites.json`. Display numbers are unique across the gallery |
| `USE-screen-reader` | manual | A VoiceOver and a TalkBack pass over a section screen |

## Changes to the architecture-of-record

- §8.2.3: rooms, their sections and the displays in them share one content file, `rooms.json`, instead of one file each.

## Open questions & risks

- **Room descriptions do not exist** (`OI-24`). All three room screens show "[NOT INDICATED]" until the gallery supplies text.
- **Room names (English and Spanish), the theater's section, and the order in Room 2 are not confirmed** (`OI-61`). Names and order are content edits. A long name shrinks on the Room 2 and Room 3 buttons, which are about 70 logical pixels wide on a 360-wide phone. If the theater becomes a section, it also needs a region.
- **Small targets.** No accessibility standard is chosen (`OI-3`). Stony Irons is about 33 logical pixels tall on a 360-wide phone, and on a 320-wide phone the room buttons are about 44. The room list and the room screens are the larger way in.
- **No section descriptions, display names or lists of meteorites in a display exist** (`OI-24`, `OI-56`). Until the gallery supplies them, every section shows "[NOT INDICATED]" and rows such as "Display 13" with no meteorites. They are not guessed from the old data's `ON_DISPLAY` column, which names no case.
- **The admin portal stores the link the other way round** (`OI-62`): `UC-ADM-update-content` puts the display on the meteorite. This has no effect in 1.0 and must be settled before the Spring.
- **One record per sample.** A display with three samples of Toluca lists "Toluca" three times.
- **Order of work.** The `DAT` design is not merged yet. If it changes the shared pieces, this design follows it. The bundled content test for sections needs its `meteorites.json`.
- **The new Spanish strings need review** (`OI-9`).
- **The picture is exported by hand.** If the SVG changes, the PNG, the areas and the label boxes must be updated together.
