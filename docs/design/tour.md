# Gallery Tour Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `TOUR`

> **Realizes:** `UC-TOUR-view-gallery-map`, `UC-TOUR-browse-gallery-section`, `UC-TOUR-view-exhibit`, `UC-TOUR-take-self-guided-tour`, `UC-TOUR-view-visitor-info`, `UI-room-selection`, `FR-PLAN-contact-link`, `FR-PLAN-visitor-info`
> **Depends on:** `BR-permanent-exhibit`, `BR-only-admin-can-edit-database`, `BR-accessibility-standard`, `FR-CONTENT-visitor-read-only`, `FR-DATA-load-failure`, `FR-DATA-missing-field`, `FR-LANG-interface-text`, `FR-PREF-apply-everywhere`, `FR-LANG-content-fallback` (Proposed), `USE-screen-reader`, `USE-text-scaling`, `ROB-no-crash-on-bad-data`, `SCA-full-collection`, `FR-TTS-read-description`, `FR-TTS-stop-on-leave`, `KD-flutter-tts`, `BO-tour`, `DI-no-personal-data`, `SI-gallery-website`, `SI-device-maps`, `SEC-https-only`, `BR-no-tcu-affiliation`, `OE-remote-use`, `CO-monnig-branding`, `KD-bundled-content`, `KD-firestore`, `KD-state-provider`
> **See:** [use cases](../requirements/use-cases.md#tour-gallery-tour), [specification](../requirements/software-requirements-specification.md), [business rules](../requirements/business-rules.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `88e94f8`

---

_**How to use this document.** It follows the team's [design-of-record template](design-of-record.md), whose instructions apply to every section. One document for the `TOUR` area: the overview, class diagram and data model are **revised in place** as use cases are added, and the sequence diagrams, API contract rows and test rows are **appended**, one set per use case._

---

## Overview

The `TOUR` area is the **Tour** component ([use case areas](architectural-design.md#52-use-case-areas-and-components)) inside the Visitor App ([containers](architectural-design.md#51-containers)). It reads rooms and sections only through the **Content Repository**, here `GalleryRepository`. In release 1.0 that reads `rooms.json`, `sections.json`, `gallery-map.json` and `visitor-info.json`, under `assets/content/`, from the Bundled Content (`KD-bundled-content`); in the Spring it will read Firestore (`KD-firestore`), and no screen changes.

The **gallery map** (`UC-TOUR-view-gallery-map`) is the Map tab. It shows the floor plan picture with the names drawn over it by the app, and the same rooms as a list below. The app has no separate Home screen. In every `TOUR` use case, "Home" is the tab bar, and Gallery Map, the self-guided tour and Visitor Info are all reached from the Map tab. "Return Home" shows the Map tab's first screen. `HomeShell` already gives each tab its own navigator, so the tab bar stays visible on every screen here, and selecting the Map tab while on it returns to its first screen.

The **section screen** (`UC-TOUR-browse-gallery-section`) shows one section: its name, room, description and displays, with the meteorites in each display. It is opened with the section that arrived with the map, and looks up the listed meteorites through the `DAT` area's `MeteoriteRepository`. The map and room screens never open a display or a meteorite directly.

The **exhibit screen** (`UC-TOUR-view-exhibit`) shows one display: its name, room, section, description and meteorites. It uses Speech (`ListenButton`) for Listen.

The **self-guided tour** (`UC-TOUR-take-self-guided-tour`) is one screen that shows the same section content, one section at a time, in walking order.

**Visitor information** (`UC-TOUR-view-visitor-info`) shows where the gallery is, when it is open and what it costs, from its own content file. It opens the gallery's contact page in the browser and the gallery's address in the maps app.

This design changes the architecture-of-record (see the end).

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
        -load()
    }
    class SelfGuidedTourScreen {
        <<changed>>
        -load()
    }
    class WalkingOrder {
        <<new>>
        +of(rooms)$ List~TourPlace~
    }
    class TourSectionList {
        <<new>>
    }
    class VisitorInfoScreen {
        <<changed>>
        -load()
    }
    class VisitorInfo {
        <<new>>
        building, address, publicHours, closures, admission, contactPage
    }
    class LinkOpener {
        <<new, interface>>
        +openWebPage(url) bool
        +openDirections(address) bool
    }
    class DeviceLinkOpener {
        <<new>>
    }
    class DisplayContents {
        <<new>>
        +resolveSection(section, repository)$
        +resolve(section, display, repository)$
    }
    class MeteoriteListItem {
        <<reused, DAT>>
    }
    class ListenButton {
        <<reused, speech>>
    }
    class MeteoriteRepository {
        <<reused, DAT>>
        +getOnDisplay() List~Meteorite~
    }
    class MeteoriteDetailScreen {
        <<reused, DAT>>
    }
    class GalleryRepository {
        <<changed, interface>>
        +getMap() GalleryMap
        +getRooms() List~Room~
        +getVisitorInfo() VisitorInfo
    }
    class BundledGalleryRepository {
        <<changed>>
    }
    class FakeGalleryRepository {
        <<changed>>
    }
    class GalleryMap {
        <<new>>
        picture, darkPicture, size, landmarks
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
        number, name, descriptions, meteorites
    }
    class DisplayedMeteorite {
        <<new>>
        name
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
    SectionDetails --> DisplayContents
    DisplayContents --> MeteoriteRepository
    SectionDetails --> ExhibitScreen
    SectionDetails --> MeteoriteDetailScreen
    SectionDetails --> ContentErrorView
    SectionDetails --> NotIndicated
    Section --> Display
    Display --> DisplayedMeteorite
    ExhibitScreen --> DisplayContents
    ExhibitScreen --> MeteoriteListItem
    MeteoriteListItem --> MeteoriteDetailScreen
    ExhibitScreen --> ListenButton
    ExhibitScreen --> ContentErrorView
    ExhibitScreen --> NotIndicated
    GalleryMapScreen --> SelfGuidedTourScreen
    SelfGuidedTourScreen --> GalleryRepository
    SelfGuidedTourScreen --> WalkingOrder
    SelfGuidedTourScreen --> SectionDetails
    SelfGuidedTourScreen --> TourSectionList
    SelfGuidedTourScreen --> ContentErrorView
    GalleryMapScreen --> VisitorInfoScreen
    VisitorInfoScreen --> GalleryRepository
    VisitorInfoScreen --> LinkOpener
    VisitorInfoScreen --> ContentErrorView
    VisitorInfoScreen --> NotIndicated
    GalleryRepository --> VisitorInfo
    LinkOpener <|.. DeviceLinkOpener
```

- [`app/lib/tour/screens/gallery_map_screen.dart`](../../app/lib/tour/screens/gallery_map_screen.dart) (changed): stops using `PlaceholderPage`. It is one scroll view. The self-guided tour tile and the visitor information button stay as they are in **every** state, and open the screens designed below. Below them is exactly one of four states: loading, load failed (3a), no rooms (3c), or the map with the room list under it. The state lives in the screen's own `State` (`KD-state-provider`).
- `app/lib/tour/screens/gallery_map_view.dart` (new): the picture, scaled to the screen's width and decoded at that width rather than the file's, with the room buttons, section areas and labels over it. It converts a tap to map units and reports the room or section it hit, or nothing (5a). If the picture cannot be shown, the whole view, buttons and labels included, is replaced by the 3b message. The room list below it stays.
- [`app/lib/tour/screens/room_screen.dart`](../../app/lib/tour/screens/room_screen.dart) (changed): stops using `PlaceholderPage`. Shows the room's name, its description, and its sections by name in walking order, or the "no sections" message (6b). The name is a wrapping heading in the body, not the app bar title, which would cut a long name off at the largest text (`USE-text-scaling`). There is no Listen here or on the map (`UC-TTS-listen-to-content`, *Where Listen appears*).
- [`app/lib/tour/screens/section_screen.dart`](../../app/lib/tour/screens/section_screen.dart) (changed): stops using `PlaceholderPage`. It is given the **room and the section**, so the map and the room screen pass both. It holds only the scaffold, the Back button and `SectionDetails`.
- `app/lib/tour/screens/section_details.dart` (new): the section's content. In order: the section's name as a wrapping heading, its room's name, its description, then its displays, each with its meteorites under it. The self-guided tour shows the same widget with its own controls (`UC-TOUR-take-self-guided-tour` step 3). The section's name and its room's name are always shown. Below them is exactly one of three states: loading, load failed (3a), or the details. With no listed numbers, the details show at once. It does not scroll itself: the screen that holds it owns one scroll view. The state lives in the widget's own `State` (`KD-state-provider`), and a result that arrives after the screen closes is dropped.
- [`app/lib/tour/screens/exhibit_screen.dart`](../../app/lib/tour/screens/exhibit_screen.dart) (changed): stops using `PlaceholderPage`. It is given the room, section and display. It shows, in order: the display's name as a wrapping heading, its room and section names, its description, Listen, and its meteorites. The part below the names is exactly one of three states: loading, load failed (exhibit 2a), or the details. The state lives in the screen's own `State` (`KD-state-provider`), and a result that arrives after the screen closes is dropped.
- `app/lib/tour/display_contents.dart` (new): decides which meteorites a display shows, in order. First come the meteorites in the database: every on-display record whose `section` is the section's id and whose `displayNumber` is the display's number, in the order of every meteorite list. Then come the display's meteorites that are not in the database, by name, as `sections.json` lists them. As built, `build_content.dart` writes `displays` from `docs/data/sections.json`, which may list a section's displays in full or, as today, only as `displayNumbers`, which become displays with no name. The section and exhibit screens both use it. A section is resolved from one request, and a display with no number asks the repository for nothing.
- [`app/lib/collection/meteorite.dart`](../../app/lib/collection/meteorite.dart) (changed, `DAT` model): reads `section` and `displayNumber` from each record, the place `meteorites.json` gives an on-display meteorite. A number given as text is read as a whole number, and anything else is missing: the same rule, `wholeNumberFromJson` in `app/lib/shared/whole_number.dart`, reads a display's own number. No `DAT` screen uses them.
- `MeteoriteListItem` (reused, `DAT` design): the exhibit's row for a meteorite in the database. It opens the meteorite itself. **As built:** it did not exist yet, so the exhibit added `app/lib/collection/screens/meteorite_list_item.dart`, taking the `DAT` area's version of it from `UC-DAT-browse-database` so the two areas share one row.
- [`app/lib/speech/listen_button.dart`](../../app/lib/speech/listen_button.dart) (reused from the `TTS` design, [tts.md](tts.md)): Listen. It is shown whenever the description is in the selected language, with or without meteorites (exhibit 4a). In that design it stops reading by itself when its screen is covered or hidden, so the exhibit has no code for that: Back, opening a meteorite and a tab switch all stop it. Interruptions are also its job (`UC-TTS-control-playback` \*b). Build the exhibit after `UC-TTS-listen-to-content`.
- [`app/lib/tour/screens/self_guided_tour_screen.dart`](../../app/lib/tour/screens/self_guided_tour_screen.dart) (changed): stops using `PlaceholderPage`. One screen for the whole tour. It shows exactly one of six states: loading, load failed (tour 2a), no sections (2b), the resume offer (\*a), a section, or the end (step 8). A section is the place line, the "You are entering" line when there is one, `SectionDetails`, then Previous and Next. Everything scrolls together except Previous and Next, which stay on screen, stay enabled while a section loads, and stack if they do not fit side by side. If they would take more than a third of the screen's height, they go at the end of the scrolled content instead. A result that arrives after the tour closes is dropped. Each section gets a fresh `SectionDetails`, so it loads its own meteorites and starts at the top. If that load fails, the error shows inside the section, and Previous and Next still work.
- **As built, for the tour:** announcements use `SemanticsService.sendAnnouncement`. Whether Previous and Next fit side by side, and how tall they are, is worked out from the width of their labels at the current text size; when they would take more than a third of the height, they go at the end of the content.
- `app/lib/tour/walking_order.dart` (new): pure Dart. Turns the rooms into one list of places in walking order. A place holds the room, the section, its position in the room and the number of sections there ("section 2 of 5"). The place line uses the room's own name. A room with no sections is skipped.
- `app/lib/tour/screens/tour_section_list.dart` (new): the tour's list of rooms and sections (5b), built from `WalkingOrder`. It is a screen on the Map tab's navigator, opened by a labeled app bar button that is there only while a section is shown, and it returns the choice. The current section is marked in words, not by color alone.
- `GalleryMapScreen` (changed, for the tour): keeps the id of the last section viewed in the tour, and gives the tour screen that id and a callback to update it. The tour screen decides whether to offer to resume. It makes no offer for the first section or for an id that is not in the list. Leaving while the offer is shown keeps the id.
- [`app/lib/tour/screens/visitor_info_screen.dart`](../../app/lib/tour/screens/visitor_info_screen.dart) (changed): stops using `PlaceholderPage`. It is opened from the info button already on the Map tab. One scroll view: building and address, hours, closures, admission, then **Directions** and **Plan a visit**. It shows exactly one of three states: loading, load failed (visitor info 2b), or the details. A result that arrives after the screen closes is dropped.
- `app/lib/tour/visitor_info.dart` (new): the model. Parsing never throws (§8.2.5).
- `GalleryRepository` and its two implementations (changed, for visitor information): `getVisitorInfo()`. It follows the same loading rules as the rooms (only a successful load is kept, a running load is shared, `cache: false`), separately from them, so one damaged file does not break the other.
- `app/lib/shared/link_opener.dart` (new): `LinkOpener`, the only code that opens another app, and `DeviceLinkOpener`, which uses the `url_launcher` package. [`MonnigApp`](../../app/lib/app/app.dart) (changed) provides it, with `DeviceLinkOpener` as the default, so other areas' tests do not change. Tests pass a fake.
- `app/assets/content/visitor-info.json` (new, generated), and `url_launcher` in [`app/pubspec.yaml`](../../app/pubspec.yaml) (changed).
- [`app/lib/tour/gallery.dart`](../../app/lib/tour/gallery.dart) (changed): adds `GalleryMap`, the map areas on `Room` and `Section`, and the room's name and description per language. Adds `Display` and `DisplayedMeteorite`. On `Section`, `displays` replaces `displayNumbers`. `Section` and `Display` each get a description per language. Parsing never throws (§8.2.5).
- [`app/lib/tour/gallery_repository.dart`](../../app/lib/tour/gallery_repository.dart) (changed): adds `getMap()` to the interface, the fake and `BundledGalleryRepository`, which already reads the generated `rooms.json` and `sections.json` and joins them by `roomId`. `getRoom` and `getSection` are reused unchanged, and return null for an unknown id. `BundledGalleryRepository` changes how it loads:
  - A load failure is a `ContentLoadException` (§8.2.1). Today it is caught and returned as no rooms, which would show 3c and never 3a.
  - It keeps **only a successful load** and shares a load that is already running. Today it keeps the `Future`, so a failure would be kept too.
  - It calls `loadString` with `cache: false`. Flutter's own asset cache keeps a failed load, so try again (3a2) would fail forever.
- [`app/tool/build_content.dart`](../../app/tool/build_content.dart) (changed): the content files are generated and are never edited by hand. The team edits [`docs/data/sections.json`](../data/sections.json) (rooms, sections, displays and the map) and `docs/data/visitor-info.json` (new), and runs the tool. It copies the new fields into `rooms.json` and `sections.json`, and writes `gallery-map.json` and `visitor-info.json`. [`bundled_content_test.dart`](../../app/test/bundled_content_test.dart) (changed): "a broken file gives no rooms" becomes a thrown `ContentLoadException`.
- `app/assets/content/gallery-map.png` (new): [`modern-monning-map.svg`](../data/modern-monning-map.svg) exported at 2940 × 1660 with every `<text>` element removed, on an **opaque white** background. The walls, colors, theater, arrows and other shapes stay. The SVG is transparent outside the walls, where the room buttons, Entry and Exit sit, so a transparent export would hide them in dark mode.
- `app/assets/content/gallery-map-dark.png` (new): the same picture in dark mode's colors, made from `gallery-map.png` by [`app/tool/build_dark_map.dart`](../../app/tool/build_dark_map.dart) (new), never by hand. The tool keeps every pixel's hue and turns its lightness around (in OKLab): the white becomes the dark theme's background, `#151218`, so the picture shows no box; the walls become light; the rooms become dark rooms of the same colors; and the purple marks a lighter purple. `docs/data/sections.json` names it as the map's `darkPicture`, which `GalleryMap.pictureFor` gives in dark mode. A map with no `darkPicture` shows the light picture in both modes. Run the tool again when `gallery-map.png` or the dark theme's background changes.
- [`app/lib/app/theme.dart`](../../app/lib/app/theme.dart) (changed): the map colors as the theme extension `GalleryMapColors`, one set for each mode's picture. Light mode uses the drawing's own ink, `#2A2438`, on white room buttons. Dark mode uses the same ink as the tool turns it, `#E7DFFF`, on room buttons in the dark background, `#151218`. `app/lib/main.dart` already provides `BundledGalleryRepository`, and `app/pubspec.yaml` already includes everything in `assets/content/`.
- `app/lib/l10n/app_en.arb` and `app_es.arb` (changed): the map load failure, "map could not be shown", "map is not available", "no sections", "section could not be loaded", "no displays" and "exhibit could not be loaded" messages; a "Meteorites" heading; for the tour, the place line, "You are entering" and the room, the resume offer and its two choices, "tour is complete", "Return Home", Previous, the list's title and button label, "current section" (`next` and `finish` exist already), "tour could not be loaded" and "tour is not available"; for visitor information, the field labels, "Plan a visit", "Directions", "Contact", Copy and its confirmation, and the messages for 2b, 3b and 4a; the Entry, Exit and Theater labels; the picture's screen reader label ("Gallery floor plan"); and, if the `DAT` area has not added them yet, the loading indicator's label and the "Not translated" marker.
- **Shared pieces from the `DAT` design** ([dat.md](dat.md)): `ContentLoadException`, `ContentErrorView` and `NotIndicated`, under `app/lib/shared/`. Whichever area is built first creates them as that design describes; this design does not redefine them. **Built with the map:** `content_load_exception.dart`; `content_error_view.dart`, which also holds `ContentLoadingView`, the labeled loading state; and `not_indicated.dart`, which also holds `NotTranslatedMarker`.
- `app/lib/shared/localized_text.dart` and `localized_text_view.dart` (new, built with the map): `LocalizedText`, the per-language text of the content rules, and `localizedName` and `LocalizedDescription`, which pick the text when the screen is drawn and mark English fallback. The visitor information and the meteorite view can use them too.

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
    opt a display has a case number
        S->>M: getOnDisplay, once for the section (step 2)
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

### UC-TOUR-view-exhibit: viewing an exhibit

```mermaid
sequenceDiagram
    actor V as Visitor
    participant E as ExhibitScreen
    participant M as MeteoriteRepository
    participant L as ListenButton
    participant D as MeteoriteDetailScreen
    V->>E: Select a display on the section screen (step 1)
    Note over E: The display itself arrived with the map
    opt the display has a case number
        E->>M: getOnDisplay (step 2)
    end
    alt the meteorites cannot be loaded (2a)
        M-->>E: ContentLoadException
        E-->>V: ContentErrorView with try again (2a1)
        V->>E: Try again, back to step 2 (2a2)
    else
        M-->>E: Each record, or null (step 2)
        E-->>V: Description, under the name, room and section (step 3, 3a)
        E-->>V: Meteorites with name and picture (step 4, 4a to 4c)
        opt Listen (5a)
            V->>L: Select Listen
            L-->>V: Reads the description (5a1)
        end
        V->>E: Select a meteorite (step 5)
        E->>D: Open the returned record, through MeteoriteListItem (step 6)
    end
```

The exhibit stays mounted under the meteorite view, so coming back keeps its place and loads nothing (6a). Back pops to the screen that opened it, the section screen or the tour (\*a). The name, room and section stay on screen while it loads and if it fails.

### UC-TOUR-take-self-guided-tour: taking the tour

```mermaid
sequenceDiagram
    actor V as Visitor
    participant M as GalleryMapScreen
    participant T as SelfGuidedTourScreen
    participant R as GalleryRepository
    participant S as SectionDetails
    V->>M: Start the tour (step 1)
    M->>T: Open, with the last section viewed if any (step 1, *a1)
    T->>R: getRooms() (step 2)
    alt cannot be loaded (2a)
        R-->>T: ContentLoadException
        T-->>V: ContentErrorView with try again (2a1)
        V->>T: Try again, back to step 2 (2a2)
    else no sections (2b)
        T-->>V: The tour is not available (2b1)
    else loaded
        opt a section other than the first was the last viewed in this session (*a1)
            T-->>V: Resume there, or start from the beginning
        end
        loop until the last section (step 7)
            T->>S: Show the section and the place line (steps 3 and 6)
            T->>M: Remember the section (*a1)
            V->>T: Next (step 5), Previous (5a), or a section from the list (5b)
        end
        V->>T: Finish, on the last section (step 7)
        T->>M: Forget the section (step 8)
        T-->>V: Tour complete, Return Home (step 8)
    end
```

Opening a display or a meteorite (4a) is the behavior of `SectionDetails`. The tour stays mounted underneath, so coming back finds the same section at the same place.

### UC-TOUR-view-visitor-info: viewing visitor information

```mermaid
sequenceDiagram
    actor V as Visitor
    participant S as VisitorInfoScreen
    participant R as GalleryRepository
    participant L as LinkOpener
    V->>S: Choose Visitor Info (step 1)
    S->>R: getVisitorInfo() (step 2)
    alt cannot be loaded (2b)
        R-->>S: ContentLoadException
        S-->>V: ContentErrorView with try again (2b1)
        V->>S: Try again, back to step 2 (2b2)
    else
        R-->>S: The visitor information (step 2)
        S-->>V: Building, address, hours, closures, admission (step 2, 2c)
        alt plan a visit
            V->>S: Plan a visit (step 3)
            S->>L: openWebPage(contact page) (step 4)
            opt false (4a)
                S-->>V: The contact page address, to copy (4a1)
            end
        else directions
            V->>S: Directions (3a)
            S->>L: openDirections(address) (3a1)
            opt false (3b)
                S-->>V: A message, with the address still on screen (3b1)
            end
        end
    end
```

With no network, the browser opens and shows its own error. That is not 4a.

## API contract

Release 1.0 calls no API (§8.2.3). These are the on-device contracts. The only error shape for content is `ContentLoadException` (§8.2.1), as in the `DAT` design. `LinkOpener` reads no content and answers `false`.

| Operation | Caller (who may) | Request | Success | Errors, by extension |
|---|---|---|---|---|
| `GalleryRepository.getMap()` | `GalleryMapScreen` (any visitor, read only) | None | The picture's asset path (and the dark mode one, if any), its size in map units, and the landmarks | 3a: `ContentLoadException`. A missing picture is **not** an error here: the map and rooms still return, and the image widget reports it (3b). If `gallery-map.json`, its picture path or its size is missing or malformed, the map returns with no picture, which is also 3b |
| `GalleryRepository.getRooms()` | Tour screens (any visitor, read only) | None | Every room in walking order, each with its sections in walking order. May be empty (3c) | 3a: `ContentLoadException` |
| `assets/content/rooms.json` and `sections.json` | Written by `build_content.dart`; read by `BundledGalleryRepository` only | None | See the content rules below | 3a: either file is missing, is not valid JSON or is not a list, or there are rooms but none is readable. 3c: the list of rooms is there and empty |
| `assets/content/gallery-map.json` | Written by `build_content.dart`; read by `BundledGalleryRepository` only | None | See the content rules below | 3b: the file is missing or damaged. The rooms still return |
| `GalleryRepository.getRooms()` (reused; tour) | `SelfGuidedTourScreen` (any visitor, read only) | None | Rooms and sections in walking order, from the list already in memory | Tour 2a: `ContentLoadException`, and the next call reads again. Tour 2b: no room has a section |
| `MeteoriteRepository.getOnDisplay()` (reused from `DAT`; browse section, view exhibit) | `SectionDetails` and `ExhibitScreen`, through `DisplayContents` (any visitor, read only) | Nothing | Every on-display record. `DisplayContents` keeps the ones whose `section` and `displayNumber` are the display's, and the meteorite view is opened with that record, as the `DAT` contract asks | Browse section 3a, exhibit 2a: `ContentLoadException`. Browse section 4d, exhibit 4c: a hidden record is never returned, so it is never listed |
| `GalleryRepository.getVisitorInfo()` (visitor info) | `VisitorInfoScreen` (any visitor, read only) | None | The visitor information. Any field may be missing (2c) | 2b: `ContentLoadException`, when the file is missing, is not valid JSON, or is not an object. The next call reads again |
| `LinkOpener.openWebPage(url)` (visitor info) | `VisitorInfoScreen` | An `https` address | `true`: the device's browser opened | 4a: `false`, also for an error from the device or an address that is not `https` (`SEC-https-only`). Never throws |
| `LinkOpener.openDirections(address)` (visitor info) | `VisitorInfoScreen` | The gallery's street address | `true`: the maps app opened | 3b: `false`, also for an error from the device. Never throws |
| `assets/content/visitor-info.json` (visitor info) | Written by `build_content.dart` from `docs/data/visitor-info.json`; read by `BundledGalleryRepository` only | None | See the visitor information content below. `address` and `contactPage` are plain text, and the other four are per language | 2b, as above |

**Content rules.** Field names are camelCase (§8.2.3) and follow `docs/data/sections.json` and the model classes: `name`, not the use case's `roomName`. Text "per language" is an object keyed by language code, as in the `DAT` design. A plain text there counts as English, so the names already in the files still work.

- **Map** (`gallery-map.json`)**:** the picture's asset path, its size (1470 × 830 units), and three landmarks (`entry`, `exit`, `theater`), each with a label box. The theater also has an area. Landmark words come from Localization. A malformed landmark is not drawn.
- **Room** (`rooms.json`)**:** `id`, `name` per language, `order`, an optional `description` per language, and a button area.
- **Section** (`sections.json`)**:** `id`, `roomId`, `name`, `order`, an optional `description` per language, its `displays` in walking order, a region, and a label box. The name is one English text in release 1.0. A section whose `roomId` is not a room is left out, as today.
- **Display:** `number` (the case number on the floor plan), `name`, an optional `description` per language, and its `meteorites` in order. `number` is a whole number, read with the same rule as a meteorite record's `displayNumber` (`wholeNumberFromJson`: `6`, `6.0` and `"6"` are all 6), so the two cannot disagree. `name` is one English text in release 1.0, like a section's. It needs a number **or** a name, because a display such as the theater area has no case number. One with neither is left out. A missing or malformed list of displays or meteorites counts as empty (browse section 4b, 4c).
- **Meteorite in a display:** a meteorite **in the database** is placed by its own record in `meteorites.json`: `section` (the section's `id`) and `displayNumber`. A meteorite **not in the database** is listed in its display in `sections.json` by `name` only. An entry there with no name, or with a `monnigNumber` of any type, is left out, so a meteorite is never listed twice and a hidden one is never shown by name.
- A room or section with no `id` is left out. One with no `name` shows the missing-field text. One with a missing or malformed area is not drawn and cannot be tapped on the map, but stays in the lists. Blank text counts as missing, in `visitor-info.json` too.
- A missing or malformed `order` goes last, and equal orders keep the order of the file.
- A room name, or a room, section or display description, is the selected language's text, else the English text, else missing. It is chosen when the screen is drawn, not when the file loads, because the Map tab stays open while the language changes (`FR-PREF-apply-everywhere`).
- The starting ids, names, orders and display numbers are those of [`sections.json`](../data/sections.json). Room names start **in English only**. A Spanish name is added when the gallery supplies one (`OI-61`).

**Areas** are polygons in the picture's own 1470 × 830 units, so one set of numbers holds at every screen size. As built, an area is a list of `[x, y]` corners and a label box is `[left, top, right, bottom]`; `gallery-map.json` holds `picture`, `width`, `height` and `landmarks`, and the areas are `buttonArea` on a room and `region` and `labelBox` on a section.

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

**Visitor information content.** The starting text of `visitor-info.json`, from [monnigmuseum.tcu.edu](https://monnigmuseum.tcu.edu/visitor-info/), read on 2026-12-02. The client has not confirmed it (`OI-51`). The Spanish is the team's draft and goes to the reviewer (`OI-9`).

| Field | English | Spanish draft |
|---|---|---|
| `building` | Sid Richardson Science Building, on the TCU campus | Edificio Sid Richardson Science, en el campus de TCU |
| `address` | 2950 West Bowie Street, Fort Worth, Texas 76109 | One text for both languages |
| `publicHours` | Monday to Saturday, 1:00–4:00 p.m. | De lunes a sábado, de 1:00 a 4:00 p. m. |
| `closures` | Closed on university holidays | Cerrado los días festivos de la universidad |
| `admission` | Always free | Siempre gratis |
| `contactPage` | `https://monnigmuseum.tcu.edu/contact-us/` | One address for both languages |

## Key decisions

**Rooms open from buttons beside the floor plan; taps inside a room open its section.** The sections fill every room, so there is no bare room area to tap for step 5. Rejected: opening rooms only from the list, which drops step 5 from the map; and opening rooms from any tap, which reverses `OI-30`.

**The picture has no text; the app draws the names.** Rejected: showing the SVG as it is, because its labels shrink to 3 or 4 logical pixels on a phone and are English only; and drawing the SVG with `flutter_svg`, which is one more package for the maintainer (`CO-maintainer-stack`).

**Map labels shrink to fit their area and do not follow the text size. The list under the map does.** Labels that grew would overlap on a fixed picture (`USE-text-scaling`). A label wraps between words first, then shrinks from 14 logical pixels until it fits its box. It has no smallest size, because a minimum could cut a name off. On a 360-wide phone, the smallest is Asteroids, at about 10. Rejected: scaling both.

**The floor plan has a dark mode picture.** In dark mode the white picture was a bright box on a dark screen. A second picture, made from the first by a tool, follows the dark theme, and the labels' colors come from the theme for each mode (§8.2.4), so names always match the walls they sit between. Making it with a tool keeps the two pictures the same drawing: a test fails if the bundled dark picture is not what the tool makes from the light one, or if the dark theme's background no longer matches it. Rejected: one picture and one dark label color in both modes (the first design), which left the bright box; dimming the picture with a color filter in the app, which would also dim the purple marks and grey the rooms; and drawing a dark picture by hand, which would drift from the light one.

**Room names ship in English until the gallery supplies Spanish ones.** Visitors using Spanish see the English name, unmarked, as the use case's *Language* note says. Rejected: translating them ourselves, because room names are gallery content (`BR-only-admin-can-edit-database`) and are not confirmed even in English (`OI-61`).

**Back goes to the screen the visitor came from.** Rejected: always showing the room screen, which a visitor who tapped a section on the map never opened.

**The room screen is given the loaded room.** Rooms arrive with the map, so there is no second load. 6c therefore cannot happen in release 1.0, nor in the Spring while the app reads each collection once per launch (`KD-firestore`). Rejected: reading the room again, which adds a failure state nothing can trigger.

**Rooms and sections stay in the two generated files that are already merged,** joined by `roomId`, as Firestore documents will be. Rejected: one nested, hand-edited file, which would replace working code and tests.

**The map has its own file.** A damaged map then costs only the picture (3b), not the rooms. Rejected: putting it in `rooms.json`, which is a list of rooms.

**Displays are nested in their section, in `sections.json`.** Each display is in exactly one section, and one file cannot disagree with itself. `displays` replaces `displayNumbers` in the generated file, the model and the tool. Rejected: a separate `displays.json`, which adds another join and another file that can fail.

**A meteorite's display comes from its own record.** Each record in `meteorites.json` names its `section` and `displayNumber`, and a display lists every on-display record placed in it. There is one source, so the database's On Display list and the tour cannot disagree, and the admin portal already stores the link this way (`OI-64`). Rejected: listing each display's `monnigNumber`s in `sections.json`, which had to be kept in step with the catalog by hand and was still empty after the catalog placed 26 meteorites. `sections.json` lists only the meteorites that are not in the database, by name (4d). An entry there with a `monnigNumber` is left out, and the bundled content test fails on it. A hidden record is never sent to visitors (`UC-ADM-update-content`), so it cannot be listed.

**In a display, the meteorites in the database come first, A to Z, then the others by name.** The order a visitor sees them in a case is not recorded. Rejected: an order of their own in `sections.json`, which would bring back the second source.

**If the meteorites cannot be loaded, the whole section shows 3a.** The section itself arrived with the map, so this is the only way 3a can happen. Rejected: showing the names without links, which looks like 4d and hides the failure (`FR-DATA-load-failure` covers a partial load).

**A section whose displays have no case number never asks for meteorites.** Only a display with a number can be named by a record, so such a section shows at once. Rejected: always loading them, because a damaged meteorite file would then break sections that do not need it.

**A display with no name is called "Display 13", from Localization** (the existing `exhibitTitle`). Rejected: the missing-field text, which would make every row the same.

**The section's content is its own widget.** Rejected: giving `SectionScreen` tour controls that it does not need outside a tour.

**The exhibit looks its meteorites up again.** It is a lookup in the list already in memory. Rejected: passing the section screen's records, which every later caller would then have to load first.

**One shared rule decides which meteorites a display shows (`DisplayContents`).** Rejected: writing it in both screens, which could then disagree about hidden meteorites.

**A meteorite with no picture shows the placeholder in the exhibit.** The row is the `DAT` design's `MeteoriteListItem`, so every list with pictures looks the same. Rejected: a second kind of row. A meteorite that is not in the database (exhibit 4b) is plain text.

**Listen shows only when the description is in the selected language,** as in the `DAT` design. Rejected for now: showing Listen for English fallback text and answering with a message, which is what `UC-TTS-listen-to-content` 2a says and the `TTS` design supports (`notTranslated`). The meteorite view hides it, and the two screens should change together.


**A display may have a name and no case number.** Rejected: a made-up case number for a display such as the theater area.

**The tour is one screen that changes section.** Rejected: opening a new screen for each Next. Back would then walk through every section, and leaving the tour could take eight taps.

**Back leaves the tour.** It returns to the Map tab, and the next start offers to resume. Rejected: Back as Previous, because the screen has a Previous control and Back leaves every other screen.

**The last section viewed is kept in `GalleryMapScreen`'s state.** That screen stays mounted for the whole session, and nothing is saved (`DI-no-personal-data`). Rejected: a provided `ChangeNotifier`, because only one widget keeps it (`KD-state-provider`); and saving it on the device, because the use case says "during this session".

**Switching tabs does not leave the tour.** `HomeShell` keeps it mounted. Rejected: ending the tour when a visitor looks at Settings.

**Finishing the tour forgets the last section.** Rejected: offering to resume a completed tour at its last section.

**"You are entering" shows only after Next into a new room** (step 6). Rejected: showing it after Previous or a jump too, which the use case does not ask for. The place line always names the room.

**The tour and the map share one walking order.** Rejected: a separate tour order, which the 2026-11-20 decision rules out (no "stops"). If the gallery corrects the order (`OI-61`), it is a content edit.

**Other apps are opened only through `LinkOpener`, built on `url_launcher`,** the Flutter team's own package. Rejected: calling the package from the screen, which tests could not fake; and writing platform code, which is more for the maintainer (`CO-maintainer-stack`).

**The contact page opens in the device's browser** (`SI-gallery-website`). Rejected: a browser inside the app.

**The app tries to open the link, and treats `false` or an error as 4a or 3b.** Rejected: asking the device first whether it can. On Android that needs extra manifest entries, and without them it wrongly answers no.

**Directions uses the platform's own maps:** `https://maps.apple.com/?q=<address>` on iOS and `geo:0,0?q=<address>` on Android, with the address percent-encoded, opened outside the app. It shows the place, not a route, because a route would use the visitor's location. Rejected: one Google Maps link for both, which opens a browser on every iPhone without Google Maps. If a visitor has removed Apple Maps, the link may open elsewhere. That is accepted. Only the gallery's address is passed, never the visitor's location (`DI-no-personal-data`).

**Visitor information is its own content file,** as §8.2.3 says. Rejected: the localization files, because in the Spring the hours must be able to change without a release (`KD-firestore`).

**Hours are text and are never calculated** (§8.2.2). Rejected: an "Open now" label, which no requirement asks for.

## Data model

This is the first bundled gallery content. It adds **Section** between Room and Display, a room description, and the map picture and areas. `UC-TOUR-browse-gallery-section` adds a section description, each display's optional name and the meteorites in it that are not in the database, and, on each meteorite record, the `section` and `displayNumber` that place it. `UC-TOUR-view-exhibit` adds a description to each display. `UC-TOUR-take-self-guided-tour` changes no data: its progress is held in memory only. `UC-TOUR-view-visitor-info` adds `visitor-info.json`. The specification's Gallery has `address`, `publicHours` and `contactPage`, and the file adds the building, closures and admission as text. The starting displays are the `displayNumbers` in `sections.json`. The domain model in the [specification](../requirements/software-requirements-specification.md) §7.1 now shows Section; the areas are drawing data and stay out of it. Nothing is stored on the device.

[`docs/data/sections.json`](../data/sections.json) stays the record behind `OI-23` and the source of the generated files. The app never reads it.

## Reuse & cross-cutting

- **Error handling (§8.2.1):** the typed failure, the shared error view and the missing-field formatter. The map passes its own message to the error view.
- **Code conventions (§8.2.4), validation (§8.2.5), logging (§8.2.7), persistence (§8.2.8), testing (§8.2.10).** The 8.2 rules are still marked Draft in the architecture-of-record.
- **Screen reader:** the picture has one label, "Gallery floor plan" (§8.2.4, `USE-screen-reader`). After it, each room button and section area is a labeled button, read in walking order: a room, then its sections, then the next room. Entry, Theater and Exit follow as plain text, not buttons. Each drawn name is read once, not again as text. The room list repeats the rooms, as 4a1 asks. The loading indicator has a label.
- **Not translated:** marks a description shown in English while another language is selected. The marker is words, above the description, in the selected language, as in the `DAT` design. Names are never marked.
- **Section screen:** a row that can be selected is a labeled button. A display and each of its meteorites are separate buttons, never one merged row, and the section's name is a heading. A meteorite that cannot be selected (4d) is plain text, not a disabled button. A missing section or meteorite name shows the missing-field text. There is no Listen (the use case's *No Listen* note).
- **Exhibit screen:** the description follows the same language rule and marker as a room or section description, and is the gallery's text, word for word. Rows follow the section screen's rules above. Listen reads the description only (`UC-TTS-listen-to-content`). A meteorite row is one button labeled with its name, and its picture adds no second label.
- **Tour screen:** section content follows the section screen's rules. Each time a section is shown, the first one included, the screen reader gets one announcement: the "You are entering" line if there is one, the place line and the section's name. Focus stays where it was. The resume offer and "tour is complete" are announced too. There is no Listen and no location detection.
- **Visitor information:** the four texts that are per language follow the same language rule as a description, each with its own marker. The address and the contact page are never marked. The address can be selected. The 3b and 4a messages appear under their button, are announced by the screen reader, and stay until the next attempt. The 3b message repeats the address, which can be selected. The 4a message shows the contact page address, which can be selected, with a Copy control that confirms the copy in words. With no contact page address, the missing-field text is shown under a "Contact" label in place of Plan a visit (2c). The spoken labels of Plan a visit and Directions also say that another app opens. A result from `LinkOpener` after the screen closes is dropped. There is no Listen.

## Tests

"Largest text" means the largest size the app offers, with a device text scale of 2.0.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-TOUR-view-gallery-map main | widget | The eight section names and three room buttons are shown. A room button opens its room screen, whose sections are in walking order. Selecting one opens that section |
| 2a | none in 1.0 | Cannot happen until `KD-firestore` |
| 3a (repository) | unit | For each of `rooms.json` and `sections.json`: a missing file, invalid JSON, and a top level that is not a list each throw `ContentLoadException`. So does a non-empty list with no readable room. The next call reads again, and a successful load is read only once. The retry is tested with a `CachingAssetBundle`, which is what the app uses |
| 3a (screen) | widget | Message and try again are shown. A retry that works shows the map. The other tabs still open |
| 3b (repository) | unit | With readable rooms, a missing or damaged `gallery-map.json`, or a missing or malformed picture path or size, returns the rooms and a map with no picture, and throws nothing |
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
| Dark mode | widget | Each mode shows its own picture, and map labels, including the room buttons, use that mode's map label color. A dark picture that fails to load leaves only the 3b message |
| `ROB-no-crash-on-bad-data` | unit | Missing and wrongly typed fields never throw. An item with a bad area stays in its list |
| Bundled content | unit | The generated files have three rooms and eight sections, each with an area, and each section with a label box inside its region. Orders are unique among the rooms and within each room. No section regions or room buttons overlap. The picture exists and its corner pixels are opaque white. The dark picture is exactly what `build_dark_map.dart` makes from the light one, its background is the dark theme's background, and the dark label color is the light one as the tool turns it |
| Tap size | manual | On a 360-wide phone, each room button is at least 48 logical pixels tall |
| Map in dark mode | manual | The floor plan is dark, with no bright box, and every room button, Entry and Exit can be read in dark mode |
| `USE-screen-reader` | manual | A VoiceOver and a TalkBack pass over the map and a room screen |

The rows below are for `UC-TOUR-browse-gallery-section`.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-TOUR-browse-gallery-section main | widget | The name, room, description and displays are shown, the displays in file order, each with its meteorites. Selecting a display opens that display |
| 2a | none in 1.0 | Cannot happen until `KD-firestore` |
| 3a | widget | A failing meteorite load shows the section and room names, the section message and try again. A retry that works shows the details. The other tabs still open. A result that arrives after Back throws nothing |
| No listed numbers | widget | The meteorite repository is never called, and the section is shown even if a call would fail |
| 4a, language | widget | No description, or a blank one, shows the missing-field text. English only, with Spanish selected, shows the English text and the "Not translated" marker. There is no Listen |
| 4b | widget | With no displays, the name, room, description and message are shown |
| 4c | widget | A display with no meteorites is listed and opens |
| 4d | widget | A record placed in the display but not on display is not shown. A meteorite not in the database shows its name and opens nothing |
| 5a | widget | Selecting a meteorite opens View a Meteorite with the returned record |
| 6a | widget | Back from a display or a meteorite keeps the place, and nothing loads again |
| \*a | widget | Back goes to the room screen, or to the map if the section was opened there |
| \*b | widget | Switching tabs and back keeps the section screen's place |
| Display names | widget | A display with no name shows "Display" and its number, in both languages. One with a name shows it |
| Text size, screen reader | widget | With long names, nothing overflows at the largest text in both languages. Each row that can be selected has one label |
| `ROB-no-crash-on-bad-data` | unit | Missing and wrongly typed displays, meteorites and descriptions never throw. An entry in `sections.json` with a `monnigNumber`, of any type, is left out. A display's `number` and a record's `displayNumber` given as text or as a whole decimal are read as the same whole number. A missing `order` goes last, and ties keep the file's order |
| Bundled content | unit | Every on-display meteorite's section and display are in `sections.json`, and `sections.json` has no `monnigNumber`. Display numbers and section ids are unique across the gallery |
| `USE-screen-reader` | manual | A VoiceOver and a TalkBack pass over a section screen |

The rows below are for `UC-TOUR-view-exhibit`.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-TOUR-view-exhibit main | widget | The name, room, section, description and meteorites (in order, with pictures) are shown. Selecting a meteorite opens View a Meteorite with the returned record |
| 2a | widget | A failing load shows the exhibit message and try again. A retry that works shows the details. The other tabs still open. A result that arrives after Back throws nothing |
| 3a | widget | No description, or a blank one, shows the missing-field text and no Listen. English only, with Spanish selected, shows the English text and the marker, and no Listen |
| 4a | widget | With no meteorites, the description and Listen are shown with no "Meteorites" heading. A display with no number never calls the repository |
| 4b | widget | A meteorite not in the database shows its name and opens nothing |
| 4c | widget | A record placed in the display but not on display is not shown. If none is left, the screen looks like 4a |
| 5a | widget | Listen asks the fake `SpeechService` to read exactly the description, in the selected language |
| 5a, leaving | widget | While the fake is reading, each of these stops it: Back, a tab switch, opening a meteorite. The exhibit relies on `ListenButton` for all three |
| 6a | widget | Back from a meteorite keeps the place, and nothing loads again |
| \*a | widget | Back returns to the section screen, or to the tour if it was opened there, at the same place |
| Displays with no number | unit | A display with a name and no number is kept. One with neither is left out |
| `DisplayContents` | unit | The on-display records placed in the display come first, A to Z, then the ones not in the database, by name. A record in another section, or not on display, is not shown. A section is resolved from one request, and a display with no number asks for nothing |
| Text size, screen reader | widget | With long names and text, nothing overflows at the largest text in both languages. Every control and picture has one label |
| `ROB-no-crash-on-bad-data` | unit | A missing or wrongly typed display description never throws |
| `USE-screen-reader` | manual | A VoiceOver and a TalkBack pass over an exhibit screen |

The rows below are for `UC-TOUR-take-self-guided-tour`.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-TOUR-take-self-guided-tour main | widget | Start shows the first section with "Room 1, section 1 of 5". Next visits all eight in walking order. On the last one the control is Finish, then the end is shown, and Return Home shows the Map tab's first screen |
| Step 6 | widget | Next into Room 2 shows "You are entering Room 2". Next within a room, Previous, and a jump do not |
| 2a | widget | A failing load shows the message and try again. A retry that works starts the tour. The other tabs still open |
| 2b | widget | No rooms, or rooms with no sections, show the message and no Previous or Next |
| 4a | widget | A display and a meteorite open from a section. Back finds the same section at the same place |
| 5a | widget | Previous shows the section before, across rooms too. At the first section it is disabled |
| 5b | widget | The list shows every room that has sections, and its sections, in order, and marks the current one. A choice shows that section |
| \*a | widget | Leaving by Back and starting again offers to resume. Resume shows that section, and starting over shows the first. A new app session makes no offer |
| \*a, no offer | widget | There is no offer after a finished tour, or when the last section viewed was the first. Leaving while the offer is shown makes the same offer next time |
| \*a, tabs | widget | Switching tabs and back keeps the tour where it was. Selecting the Map tab while on it leaves the tour |
| Section load failure | widget | The section's error is shown inside the tour, and Next still works |
| `WalkingOrder` | unit | Rooms, then sections, by order. Rooms with no sections are skipped. Positions are right |
| Language | widget | In Spanish, the controls, place line and messages are Spanish |
| Text size, screen reader | widget | Previous and Next do not overflow at the largest text in both languages. On a short screen they scroll with the content. Each has one label. Each section, the resume offer and the end are announced |
| `USE-screen-reader` | manual | A VoiceOver and a TalkBack pass through a whole tour |

The rows below are for `UC-TOUR-view-visitor-info`, `FR-PLAN-contact-link` and `FR-PLAN-visitor-info`.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-TOUR-view-visitor-info main | widget | The info button opens the screen with the building, address, hours, closures and admission. Plan a visit asks the fake opener for the contact page |
| 2a | none in 1.0 | Cannot happen until `KD-firestore` |
| 2b | widget | A failing load shows the message and try again. A retry that works shows the details. The other tabs still open |
| 2c | widget | A missing field shows the missing-field text, and the others are still shown. With no address there is no Directions. With no contact page address there is the missing-field text under "Contact", and no Plan a visit |
| 3a | widget | Directions asks the fake opener for the gallery's address |
| 3b | widget | When maps cannot be opened, the message and the address are shown under Directions, and are announced |
| 4a | widget | When the browser cannot be opened, the contact page address is shown, Copy puts it on the clipboard, and the copy is confirmed. The message is announced |
| \*a | widget | Back returns to the Map tab at the same place |
| Language | widget | In Spanish, labels and content are Spanish. A missing Spanish text shows the English text and the marker. The address is never marked |
| Text size, screen reader | widget | Nothing overflows at the largest text in both languages. Every control has one label |
| Repository | unit | A missing file, invalid JSON, and a top level that is not an object each throw `ContentLoadException`, and the next call reads again. Wrong field types never throw |
| `LinkOpener` | unit | An error from the device, or a page that is not `https`, gives `false`. The directions link is the one in Key decisions on each platform, with spaces and commas encoded |
| Bundled content | unit | The real file has every field, in both languages where the table above has two, and an `https` contact page address |
| Links | manual | On one iPhone and one Android phone, Plan a visit opens the contact page in the browser, and Directions opens maps at the gallery |
| `USE-screen-reader` | manual | A VoiceOver and a TalkBack pass over the visitor information screen |

## Changes to the architecture-of-record

- §8.2.3: displays share `sections.json` with their sections, instead of having a file of their own, and the gallery map has its own file.
- §3 and §5.1: the device maps app is a new external system (`SI-device-maps`).
- §5.2: Tour also depends on the device maps app.
- §8.1: three things leave the app, not two. The third is the gallery's address, sent to the maps app when the visitor selects Directions.

## Open questions & risks

- **Room descriptions do not exist** (`OI-24`). All three room screens show "[NOT INDICATED]" until the gallery supplies text.
- **Room names (English and Spanish), the theater's section, and the order in Room 2 are not confirmed** (`OI-61`). Names and order are content edits. A long name shrinks on the Room 2 and Room 3 buttons, which are about 70 logical pixels wide on a 360-wide phone. If the theater becomes a section, it also needs a region.
- **Small targets.** No accessibility standard is chosen (`OI-3`). Stony Irons is about 33 logical pixels tall on a 360-wide phone, and on a 320-wide phone the room buttons are about 44. The room list and the room screens are the larger way in.
- **No section or display descriptions or display names exist** (`OI-24`). Until the gallery supplies them, every section shows "[NOT INDICATED]" and rows such as "Display 13". **Only four displays hold meteorites** (`OI-56`): the catalog places 26 meteorites, in displays 6, 7, 8 and 10. Every other display shows none until the catalog places its meteorites. Until then, Listen appears on no real exhibit, and Spanish visitors cannot hear an English-only description (`OI-52`).
- **The tour has almost nothing to say yet.** Without section descriptions (`OI-24`) it is eight names. The client's walk-through also has areas that are not in the data (`OI-61`). The text is needed before `BO-tour` is met.
- **The tour does not differ by age range.** The use case leaves that open, and nothing here prevents it.
- **The hours are not confirmed, and nobody is named to say when they change** (`OI-51`). A change needs a new release.
- **How far "no TCU affiliation" extends is open** (`OI-17`). The building line names TCU only to say where the gallery is.
- **Booked groups are not mentioned.** The website reserves weekday mornings for them and has a Book a Tour page. The decision of 2026-11-06 is a link to the contact page.
- **Only displays can be shown.** The glossary's Exhibit also covers interactive samples and audiovisual learning aids, and no data records any. One can be added as a display with a name and no number.
- **The admin portal and the app store the link the same way** (`OI-64`): `UC-ADM-update-content` puts the display on the meteorite, and so does `meteorites.json`. Once Firestore replaces the files in the Spring, no test stops a meteorite placed in a display that does not exist: it would be in On Display but in no display on the tour. The portal has to offer only real displays.
- **One record per sample.** A display with three samples of Toluca lists "Toluca" three times.
- **Order of work.** If the `DAT` design changes the shared pieces, this design follows it. The exhibit needs `UC-TTS-listen-to-content`. Within `TOUR`, the map comes first, because it changes how `BundledGalleryRepository` loads.
- **`dat.md` and `main` disagree about the meteorites file.** `main` builds it with `build_content.dart`, and its `onDisplay` and `fall` are text ("Yes"). The model reads only true or false. `TOUR` reads `onDisplay`, `section`, `displayNumber` and the name. In today's file `onDisplay` is true or false, so this does not block it, but the `DAT` area has to settle it.
- **The new Spanish strings need review** (`OI-9`).
- **The picture is exported by hand.** If the SVG changes, the PNG, the areas and the label boxes must be updated together.
