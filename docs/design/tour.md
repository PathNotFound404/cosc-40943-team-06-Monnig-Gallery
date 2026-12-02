# Gallery Tour Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `TOUR`

> **Realizes:** `UC-TOUR-view-gallery-map`, `UI-room-selection`
> **Depends on:** `BR-permanent-exhibit`, `BR-only-admin-can-edit-database`, `BR-accessibility-standard`, `FR-CONTENT-visitor-read-only`, `FR-DATA-load-failure`, `FR-DATA-missing-field`, `FR-LANG-interface-text`, `FR-LANG-content-fallback` (Proposed), `USE-screen-reader`, `USE-text-scaling`, `ROB-no-crash-on-bad-data`, `OE-remote-use`, `CO-monnig-branding`, `KD-bundled-content`, `KD-firestore`, `KD-state-provider`
> **See:** [use cases](../requirements/use-cases.md#tour-gallery-tour), [specification](../requirements/software-requirements-specification.md), [business rules](../requirements/business-rules.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `b4d1488`

---

_**How to use this document.** It follows the team's [design-of-record template](design-of-record.md), whose instructions apply to every section. One document for the `TOUR` area: the overview, class diagram and data model are **revised in place** as use cases are added, and the sequence diagrams, API contract rows and test rows are **appended**, one set per use case._

---

## Overview

The `TOUR` area is the **Tour** component ([use case areas](architectural-design.md#52-use-case-areas-and-components)) inside the Visitor App ([containers](architectural-design.md#51-containers)). It reads rooms and sections only through the **Content Repository**, here `GalleryRepository`. In release 1.0 that reads `assets/content/rooms.json` from the Bundled Content (`KD-bundled-content`); in the Spring it will read Firestore (`KD-firestore`), and no screen changes.

The **gallery map** (`UC-TOUR-view-gallery-map`) is the Map tab. It shows the floor plan picture with the names drawn over it by the app, and the same rooms as a list below. The app has no separate Home screen: "Home" in the use case is the tab bar, and the Map tab is its Gallery Map entry.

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
        +onSection(section)
    }
    class RoomScreen {
        <<changed>>
    }
    class SectionScreen {
        <<reused>>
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
        region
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
```

- [`app/lib/tour/screens/gallery_map_screen.dart`](../../app/lib/tour/screens/gallery_map_screen.dart) (changed): stops using `PlaceholderPage`. It is one scroll view. The self-guided tour tile and the visitor information button stay as they are in **every** state; their own use cases design them. Below them is exactly one of four states: loading, load failed (3a), no rooms (3c), or the map with the room list under it. The state lives in the screen's own `State` (`KD-state-provider`).
- `app/lib/tour/screens/gallery_map_view.dart` (new): the picture, scaled to the screen's width, with the room buttons, section areas and labels over it. It converts a tap to map units and reports the room or section it hit, or nothing (5a).
- [`app/lib/tour/screens/room_screen.dart`](../../app/lib/tour/screens/room_screen.dart) (changed): stops using `PlaceholderPage`. Shows the room's name, its description, and its sections by name in walking order, or the "no sections" message (6b).
- [`app/lib/tour/screens/section_screen.dart`](../../app/lib/tour/screens/section_screen.dart) (reused): opened with the selected section. `UC-TOUR-browse-gallery-section` designs it.
- [`app/lib/tour/gallery.dart`](../../app/lib/tour/gallery.dart) (changed): adds `GalleryMap`, the map areas on `Room` and `Section`, and the room's name and description per language. Parsing never throws (§8.2.5).
- [`app/lib/tour/gallery_repository.dart`](../../app/lib/tour/gallery_repository.dart) (changed): adds `getMap()` to the interface and the fake. `getRoom` and `getSection` are reused unchanged.
- `app/lib/tour/bundled_gallery_repository.dart` (new): reads `rooms.json` through an injected `AssetBundle`, so tests can feed it bad files. It loads once per launch (§8.2.8), keeps **only a successful load**, and shares a load that is already running.
- `app/assets/content/rooms.json` (new): the rooms, their sections and the map areas. See the API contract.
- `app/assets/content/gallery-map.png` (new): [`modern-monning-map.svg`](../data/modern-monning-map.svg) exported at 2940 × 1660 with every `<text>` element removed. The walls, colors, theater, arrows and other shapes stay.
- [`app/lib/app/theme.dart`](../../app/lib/app/theme.dart) (changed): the map label color. [`app/lib/main.dart`](../../app/lib/main.dart) (changed): provides `BundledGalleryRepository`. [`app/pubspec.yaml`](../../app/pubspec.yaml) (changed): the two assets.
- `app/lib/l10n/app_en.arb` and `app_es.arb` (changed): the map load failure, "map could not be shown", "map is not available" and "no sections" messages; the Entry, Exit and Theater labels; the "Not translated" marker, if the `DAT` area has not added it yet.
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

## API contract

Release 1.0 calls no API (§8.2.3). These are the on-device contracts. The only error shape is `ContentLoadException` (§8.2.1).

| Operation | Caller (who may) | Request | Success | Errors, by extension |
|---|---|---|---|---|
| `GalleryRepository.getMap()` | `GalleryMapScreen` (any visitor, read only) | None | The picture's asset path, its size in map units, and the landmarks | 3a: `ContentLoadException`. A missing picture is **not** an error here: the map and rooms still return, and the image widget reports it (3b) |
| `GalleryRepository.getRooms()` | Tour screens (any visitor, read only) | None | Every room in walking order, each with its sections in walking order. May be empty (3c) | 3a: `ContentLoadException` |
| `assets/content/rooms.json` | Edited by the team; read by `BundledGalleryRepository` only | None | See the file rules below | 3a: the file is missing, is not valid JSON, or has rooms but none is readable. 3c: the list of rooms is empty |

**File rules for `rooms.json`.** Field names are camelCase (§8.2.3).

- **Map:** the picture's asset path, its size (1470 × 830 units), and three landmarks (`entry`, `exit`, `theater`), each with a label position. The theater also has an area. Landmark words come from Localization.
- **Room:** `id`, `name` per language, `order`, an optional `description` per language, a button area, and its `sections`.
- **Section:** `id`, `name`, `order`, `displayNumbers`, and a region. The name is one English text in release 1.0.
- A room or section with no `id` is left out. One with no `name` shows the missing-field text. One with a missing or malformed area cannot be tapped on the map but stays in the lists.
- The starting ids, names, orders and display numbers are those of [`sections.json`](../data/sections.json).

**Areas** are polygons in the picture's own 1470 × 830 units, so one set of numbers holds at every screen size.

- **Section regions** follow the colored rectangles in the SVG and do not overlap. Stony Irons owns the strip it shares with History. The theater is tested first and opens nothing (5a).
- **Room buttons** sit in the empty space outside the walls, next to their room: Room 1 below it (about x 22–545, y 600–830), Room 2 and Room 3 above them (about x 783–1095 and x 1115–1435, y 30–254). At 328 logical pixels of map width, each is about 50 tall.

## Key decisions

**Rooms open from buttons beside the floor plan; taps inside a room open its section.** The sections fill every room, so there is no bare room area to tap for step 5. Rejected: opening rooms only from the list, which drops step 5 from the map; and opening rooms from any tap, which reverses `OI-30`.

**The picture has no text; the app draws the names.** Rejected: showing the SVG as it is, because its labels shrink to 3 or 4 logical pixels on a phone and are English only; and drawing the SVG with `flutter_svg`, which is one more package for the maintainer (`CO-maintainer-stack`).

**Map labels shrink to fit their area and do not follow the text size. The list under the map does.** Labels that grew would overlap on a fixed picture (`USE-text-scaling`). Rejected: scaling both.

**Map labels use one dark color in light and dark mode.** It comes from the theme (§8.2.4). The picture's rooms are pale in both modes, so the usual dark-mode text color would be unreadable. Rejected: a second, dark picture.

**Back goes to the screen the visitor came from.** Rejected: always showing the room screen, which a visitor who tapped a section on the map never opened.

**The room screen is given the loaded room.** Rooms arrive with the map, so there is no second load. 6c therefore cannot happen in release 1.0, nor in the Spring while the app reads each collection once per launch (`KD-firestore`). Rejected: reading the room again, which adds a failure state nothing can trigger.

**Sections are nested in their room, in one file.** Each section is in exactly one room. Rejected: separate files joined by id, which can disagree.

## Data model

This is the first bundled gallery content. It adds **Section** between Room and Display, a room description, and the map picture and areas. The domain model in the [specification](../requirements/software-requirements-specification.md) §7.1 now shows Section; the areas are drawing data and stay out of it. Nothing is stored on the device.

[`docs/data/sections.json`](../data/sections.json) stays as the record behind `OI-23`. The app never reads it. From now on, gallery content is edited in `rooms.json`.

## Reuse & cross-cutting

- **Error handling (§8.2.1):** the typed failure, the shared error view and the missing-field formatter. The map passes its own message to the error view.
- **Code conventions (§8.2.4), validation (§8.2.5), logging (§8.2.7), persistence (§8.2.8), testing (§8.2.10).** The 8.2 rules are still marked Draft in the architecture-of-record.
- **Screen reader:** the picture itself is hidden from the screen reader. Each room button and section area is a labeled button, read in walking order. The room list repeats the rooms, as 4a1 asks.
- **Not translated:** marks a description shown in English while another language is selected. Names are never marked.

## Tests

"Largest text" means the largest size the app offers, with a device text scale of 2.0.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-TOUR-view-gallery-map main | widget | The eight section names and three room buttons are shown. A room button opens its room screen, whose sections are in walking order. Selecting one opens that section |
| 2a | none in 1.0 | Cannot happen until `KD-firestore` |
| 3a (repository) | unit | A missing file, invalid JSON, and a non-empty list with no readable room each throw `ContentLoadException`. The next call reads again, and a successful load is read only once |
| 3a (screen) | widget | Message and try again are shown. A retry that works shows the map. The other tabs still open |
| 3b | widget | With the picture missing, the message and the room list are shown, and a row opens its room |
| 3c | widget | With no rooms, the "not available" message is shown and no map |
| 4a, labels | widget | Each room button and section area has one label, in walking order |
| 4a, text size | widget | The room list and room screen do not overflow at the largest text, in both languages. The map labels stay inside their areas |
| 5a | widget | Tapping the theater, or outside the walls and buttons, opens nothing |
| 5b | widget | Tapping inside each of the eight sections opens that section. Back returns to the map |
| 6a | widget | No description shows the missing-field text. English only, with Spanish selected, shows the English text and the "Not translated" marker |
| 6b | widget | A room with no sections shows its name, description and the message |
| 6c | none in 1.0 | Cannot happen (see Key decisions) |
| 6d, 8a | widget | Back from the room shows the map at the same place. Back from the section shows the same room. Neither loads again |
| \*a | widget | Switching tabs and back keeps the Map tab's place |
| Language | widget | In Spanish, room names, messages and landmark labels are Spanish, and section names are the stored English names with no marker |
| Dark mode | widget | Map labels use the theme's map label color in both modes |
| `ROB-no-crash-on-bad-data` | unit | Missing and wrongly typed fields never throw. An item with a bad area stays in its list |
| Bundled content | unit | The real `rooms.json` has three rooms and eight sections, each with an area. No section regions overlap, and the picture exists |
| Tap size | manual | On a 360-wide phone, each room button is at least 48 logical pixels tall |
| `USE-screen-reader` | manual | A VoiceOver and a TalkBack pass over the map and a room screen |

## Changes to the architecture-of-record

- §8.2.3: rooms and their sections share one content file, `rooms.json`, instead of one file each.

## Open questions & risks

- **Room descriptions do not exist** (`OI-24`). All three room screens show "[NOT INDICATED]" until the gallery supplies text.
- **Room names, the theater's section, and the order in Room 2 are not confirmed** (`OI-61`). Names and order are content edits. If the theater becomes a section, it also needs a region.
- **Small targets.** No accessibility standard is chosen (`OI-3`). Stony Irons is about 33 logical pixels tall on a 360-wide phone. Its room screen is the larger way in.
- **Order of work.** The `DAT` design is not merged yet. If it changes the shared pieces, this design follows it.
- **The new Spanish strings need review** (`OI-9`).
- **The picture is exported by hand.** If the SVG changes, the PNG and the areas must be updated together.
