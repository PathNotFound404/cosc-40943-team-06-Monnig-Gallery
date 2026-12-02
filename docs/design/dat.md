# Meteorite Catalog Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `DAT`

> **Realizes:** `UC-DAT-browse-database`, `UC-DAT-view-meteorite`, `FR-DATA-load-failure`, `FR-DATA-missing-field`
> **Depends on:** `BR-only-admin-can-edit-database`, `BR-accessibility-standard`, `FR-CONTENT-visitor-read-only`, `DI-catalog-source-of-truth`, `ROB-no-crash-on-bad-data`, `SCA-full-collection`, `PER-database-list`, `USE-screen-reader`, `USE-text-scaling`, `USE-accessibility-standard`, `PER-detail-load`, `ROB-offline` (Spring), `FR-LANG-content-fallback` (Proposed), `FR-LANG-interface-text`, `FR-TTS-stop-on-leave`, `KD-bundled-content`, `KD-firestore`, `KD-state-provider`
> **See:** use cases [browse](../requirements/use-cases.md#uc-dat-browse-database-browse-the-meteorite-database) and [view](../requirements/use-cases.md#uc-dat-view-meteorite-view-a-meteorite), [specification](../requirements/software-requirements-specification.md) (§7.2 data dictionary), [business rules](../requirements/business-rules.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `b4d1488`

---

_**How to use this document.** It follows the team's [design-of-record template](design-of-record.md); the template's instructions apply to every section. One document for the `DAT` area: the overview, class diagram and data model are **revised in place** as use cases are added, and the sequence diagrams, API contract rows and test rows are **appended**, one set per use case. It cites `UC-*`, `FR-*` and `BR-*` and never restates them; it says only how._

_`FR-DATA-load-failure` and `FR-DATA-missing-field` are cross-cutting. They are first realized here, by the shared pieces under `app/lib/shared/`, and every later screen that reads content reuses those pieces rather than designing them again._

---

## Overview

The `DAT` area is the **Collection** component ([use case areas](architectural-design.md#52-use-case-areas-and-components)) inside the Visitor App ([containers](architectural-design.md#51-containers)). It lists, searches, filters and shows meteorites. It reads meteorite records only through the **Content Repository**, which in release 1.0 reads `assets/content/meteorites.json` from the app's Bundled Content (`KD-bundled-content`). In the Spring the repository will read Firestore instead (`KD-firestore`), and nothing above it changes. Every visible string comes from Localization (§8.2.4).

The **meteorite view** (`UC-DAT-view-meteorite`) shows one meteorite. It is opened from any list with the selected `Meteorite` and reads that record again by `monnigNumber` through the same repository. It uses Speech (`ListenButton`) for Listen, and hands Save favorite, View similar and the 3D model to their own use cases (`UC-DAT-save-favorite`, `UC-DAT-view-similar-meteorites`, `UC-DAT-view-3d-model`), which are planned for the Spring.

The bundled file is built before each release by an import tool (`app/tool/import_meteorites.dart`) from the team's copy of the old app's data in `docs/data` (§8.2.3, §8.2.5). The import never runs in the app.

This design does not change the architecture-of-record.

## Components & classes

```mermaid
classDiagram
    direction LR
    class DatabaseScreen {
        <<changed>>
        -load()
    }
    class MeteoriteListItem {
        <<new>>
    }
    class MeteoriteList {
        <<changed>>
    }
    class MeteoriteRepository {
        <<reused, interface>>
        +getAll() List~Meteorite~
    }
    class BundledMeteoriteRepository {
        <<new>>
        +getAll() List~Meteorite~
        +getByMonnigNumber(n) Meteorite?
    }
    class FakeMeteoriteRepository {
        <<changed>>
    }
    class Meteorite {
        <<changed>>
        +fromJson(json)$ Meteorite
        +compareForList(a, b)$ int
        +descriptionFor(languageCode) String?
    }
    class ContentLoadException {
        <<new, shared>>
    }
    class ContentErrorView {
        <<new, shared>>
    }
    class NotIndicated {
        <<new, shared formatter>>
    }
    class MeteoriteDetailScreen {
        <<changed>>
        -load()
    }
    class PhotoGallery {
        <<new>>
    }
    class FullScreenPhotoPage {
        <<new>>
    }
    class CatalogTerms {
        <<new>>
        +label(term, l10n)$ String
    }
    class FoundDate {
        <<new>>
        +format(value, locale)$ String?
    }
    class ListenButton {
        <<reused, speech>>
    }
    class HomeShell {
        <<changed>>
    }
    class SpeechService {
        <<reused, speech>>
        +stop()
    }
    DatabaseScreen --> MeteoriteRepository
    DatabaseScreen --> MeteoriteListItem
    DatabaseScreen --> ContentErrorView
    MeteoriteList --> MeteoriteListItem
    MeteoriteListItem --> NotIndicated
    MeteoriteListItem --> MeteoriteDetailScreen
    BundledMeteoriteRepository ..|> MeteoriteRepository
    FakeMeteoriteRepository ..|> MeteoriteRepository
    BundledMeteoriteRepository --> Meteorite
    BundledMeteoriteRepository ..> ContentLoadException : throws
    MeteoriteDetailScreen --> MeteoriteRepository
    MeteoriteDetailScreen --> PhotoGallery
    MeteoriteDetailScreen --> CatalogTerms
    MeteoriteDetailScreen --> FoundDate
    MeteoriteDetailScreen --> NotIndicated
    MeteoriteDetailScreen --> ContentErrorView
    MeteoriteDetailScreen --> ListenButton
    PhotoGallery --> FullScreenPhotoPage
    HomeShell --> SpeechService
```

- [`app/lib/collection/bundled_meteorite_repository.dart`](../../app/lib/collection/bundled_meteorite_repository.dart) (new): the release 1.0 Content Repository for meteorites. It loads the asset through an injected `AssetBundle` (so tests can feed it bad files), parses it, leaves out unreadable entries (3c2), sorts it with `Meteorite.compareForList`, and keeps the result, as an unmodifiable list, for the rest of the launch (§8.2.8). It caches **only a successful load**. A call that arrives while a load is running gets that same load, so the file is never parsed twice at once, and a failed load is forgotten so that the next call reads again. Any load failure becomes a `ContentLoadException` (§8.2.1), and its cause is logged with `debugPrint` only (§8.2.7). These count as failures (3a): the asset is missing; it is not valid JSON, which is also what a truncated (partial) file is, because the array never closes; the top level is not an array; or the array has entries but none of them is readable. An empty array is 3b, not a failure. Its other interface methods (`getByMonnigNumber`, `search`, `getOnDisplay`) work over the same cached list and keep the fake's current behavior. Their own use cases revise them.
- [`app/lib/collection/meteorite.dart`](../../app/lib/collection/meteorite.dart) (changed): adds the list sort comparator, which implements the use case's *Sort order* note. `fromJson` is reused unchanged: it never throws (§8.2.5). Its existing rules decide what a field holds. Text is trimmed, and a blank or whitespace-only value counts as missing. A number or other scalar where text is expected is kept as its text, so `398` becomes `"398"`. Anything else (a list or an object) counts as missing. So a blank name shows the missing-field text (3c1), and a blank `monnigNumber` means the record is left out (3c2).
- [`app/lib/collection/meteorite_repository.dart`](../../app/lib/collection/meteorite_repository.dart) (changed): the interface is reused unchanged. `FakeMeteoriteRepository` sorts with the shared comparator, so the fake and the real repository give the same order.
- [`app/lib/collection/screens/database_screen.dart`](../../app/lib/collection/screens/database_screen.dart) (changed): stops using `PlaceholderPage`. It becomes a `Scaffold` with one scroll view whose meteorite list is built lazily (`SliverList.builder` or equivalent). The scroll view has two parts:
  1. **Header, at the top, scrolling with the list:** the search box, the filter button (in the app bar, so it is always visible), and the On Display and Favorites tiles. They are hand-offs to their own use cases (\*a). This design does not change what they do, and they are shown in **every** state, so \*a is always reachable.
  2. **Below the header, exactly one of four states:** loading, load failed (3a), no meteorites (3b), or the list.

  The screen starts its load in `initState`. The scroll position kept by 8a and \*b is the whole scroll view's position, header included. The load state lives in the screen's own `State` (`KD-state-provider`: it is used by one widget only).
- [`app/lib/collection/screens/meteorite_list_item.dart`](../../app/lib/collection/screens/meteorite_list_item.dart) (new): one row. It shows the name (or the missing-field text) and the first image (or a placeholder), and selecting it opens the meteorite. It does **not** show the Monnig #. [`meteorite_list.dart`](../../app/lib/collection/screens/meteorite_list.dart) (changed) uses this item for its rows, so every list in the app shows a meteorite the same way.
- [`app/lib/collection/screens/meteorite_detail_screen.dart`](../../app/lib/collection/screens/meteorite_detail_screen.dart) (changed): View meteorite. It is opened with the selected `Meteorite`, which carries its `monnigNumber` (browse POST-2). It becomes a `StatefulWidget` and stops using `PlaceholderPage`. It shows the passed meteorite's name in the app bar at once (view step 2), and in `initState` it calls `getByMonnigNumber`. Below the app bar is exactly one of four states:
  1. loading
  2. load failed (view 3a), shown with `ContentErrorView` and its try-again control
  3. no longer available (view 3b), shown as a message
  4. the details (view step 4)

  Once the record has arrived, the screen renders **the returned record**, not the one it was passed. The details are shown in this order:
  - `PhotoGallery`
  - the name
  - classification: class and group through `CatalogTerms`, and composition
  - find details: country, location found, date found through `FoundDate`, and whether the fall was observed, worded "Observed fall: Yes / No"
  - the description

  Every empty field goes through `NotIndicated` (view 3c). Each field is its label with its value **below** it, not beside it, and wraps with no line limit (`USE-text-scaling`).

  **Which description is shown.** `descriptionFor` returns `null` when a language has no text, and a blank text also counts as missing. The view decides in this order:
  1. `descriptionFor(selected language)` has text: the view shows it, with `ListenButton(text: that description)`. Listen reads the description only, in the selected language.
  2. Otherwise, `descriptionFor('en')` has text: the view shows that English text under a "Not translated" marker in the selected language (view 4d), and shows no Listen. The English-fallback case of `UC-TTS-listen-to-content` (2a) belongs to the TTS design.
  3. Otherwise: "[NOT INDICATED]", and no Listen (view 3c3).

  **Reading stops whenever another screen opens over the view.** Before the view pushes the full-screen photo, the 3D model screen or Similar, it calls `SpeechService.stop()` (`FR-TTS-stop-on-leave`; `UC-TTS-listen-to-content` \*a "opening another screen"). Pushing a route does not dispose `ListenButton`, so its `dispose` alone would not stop reading. The Monnig # is **not** shown, so the current `fieldMonnigNumber` tile goes. The disabled Favorites star, the Similar tile and the 3D model tile **stay as they are** until their own use cases (view 5c, 5e, 5f; see Open questions). A result that arrives after the screen has closed is dropped (view \*a). The load state lives in the screen's own `State` (`KD-state-provider`).
- `app/lib/collection/screens/photo_gallery.dart` (new): the hero and the swipeable gallery, as one `PageView`. Without a 3D model (always, in release 1.0), the pages **are** the photos, in catalog order. Page 0 is the first photo and is the hero, so no photo is shown twice. "photo n of m" counts photos, and m is the number of photos.
  - It shows a text indicator, "photo n of m", and Previous and Next buttons. The buttons are the non-gesture alternative the use case's *Accessibility* note asks for.
  - With no photos, it shows one placeholder and no controls (4a). With one photo, it shows that photo and no controls (5a).
  - Selecting the placeholder, or a photo that failed to load, opens nothing.
  - Each photo has its own placeholder while it loads or if it fails, through `frameBuilder` and `errorBuilder` (4c). The text above and below never waits for images (*Performance* note).
  - Selecting a photo opens it full screen (5b).
  - Each page's semantics label is its caption if it has one, or else "⟨name⟩, photo n of m".
- `app/lib/collection/screens/full_screen_photo_page.dart` (new): a full-screen route showing one photo fitted to the screen, with a labeled Close control. There is no zoom or pan (5b1).
- `app/lib/collection/catalog_terms.dart` (new): turns a canonical English `class` or `group` term (the import writes only canonical terms; see API contract) into its l10n string.
  - **Class:** all nine canonical classes are in the table.
  - **Group:** only the named groups are in the table: Eucrite, Diogenite, Howardite, Ureilite, Mesosiderite, Pallasite, Aubrite, Angrite, Shergottite, Nakhlite, Chassignite, Acapulcoite, Lodranite, Winonaite, Brachinite, Rumuruti, Lunar, Ungrouped, Iron and R Chondrite.
  - A term not in the table is shown as stored. That covers the group codes (`H`, `L`, `IAB`, `CV`, ...), which are the same in both languages, and any value a later source adds. So an unexpected value is never hidden and never crashes.
- `app/lib/collection/found_date.dart` (new): formats `dateFound`, which `Meteorite` keeps as **text** (`YYYY`, `YYYY-MM` or `YYYY-MM-DD`, never a `DateTime`), to that precision in the selected language with `intl` (`DateFormat.y`, `yMMM`, `yMMMd`) (§8.2.2).
  - The locale comes from `Localizations.localeOf(context)`. The Spanish date data is already loaded by `GlobalMaterialLocalizations`, which `AppLocalizations.localizationsDelegates` includes ([`app.dart`](../../app/lib/app/app.dart)). The unit tests call `initializeDateFormatting` themselves.
  - Any other value, including an impossible date such as `1952-13-40`, counts as missing. So does any error while formatting: `FoundDate` catches it and returns missing, so a date can never crash the view (`ROB-no-crash-on-bad-data`).
- [`app/lib/collection/meteorite.dart`](../../app/lib/collection/meteorite.dart) (changed, for view as well): adds `composition`, an optional text field parsed like the others. `descriptionFor` is reused. There is **no** `model3D` field, because no scans exist and their format is undecided (`OI-27`). The hero is therefore always the first photo or the placeholder, which is what 4b1 says to show when a model has not loaded.
- [`app/lib/app/home_shell.dart`](../../app/lib/app/home_shell.dart) (changed): calls `SpeechService.stop()` whenever the visitor switches tabs. The `IndexedStack` keeps a tab's screens mounted, so `ListenButton.dispose` never runs on a tab switch, and reading would otherwise go on into Settings (view \*b1, `FR-TTS-stop-on-leave`).
- [`app/lib/speech/listen_button.dart`](../../app/lib/speech/listen_button.dart) (reused, unchanged): Listen (5d). Its `dispose` already stops reading when the view is closed.
- `app/lib/shared/content_load_exception.dart` (new): the one typed failure the Content Repository raises (§8.2.1). Screens never show its message.
- `app/lib/shared/content_error_view.dart` (new): the shared "could not be loaded" view with a try-again control (`FR-DATA-load-failure`, §8.2.1). Every later content screen uses it. It takes an optional message, which defaults to the generic one. The meteorite view passes "This meteorite's details could not be loaded" (view 3a1).
- `app/lib/shared/not_indicated.dart` (new): the shared missing-field formatter (`FR-DATA-missing-field`, §8.2.1). It uses the existing l10n key `notIndicated`.
- `app/tool/import_meteorites.dart` (new): the pre-release import. It is described under API contract, and `UC-DAT-view-meteorite` adds the detail fields.
- `app/assets/content/meteorites.json` (new, generated by the import and committed), with its asset entry in [`app/pubspec.yaml`](../../app/pubspec.yaml) (changed).
- l10n, `app/lib/l10n/app_en.arb` and `app_es.arb` (changed, for view): the field labels (composition, country, observed fall, Yes, No), the "no longer available" message, the "details could not be loaded" message, the "Not translated" marker, "photo n of m", Previous, Next, Close, the placeholder image's label ("No photo available"), the loading indicator's label, and the class and group terms. The Spanish terms need the reviewer from `OI-9`.
- [`app/lib/main.dart`](../../app/lib/main.dart) (changed): provides `BundledMeteoriteRepository` in place of `FakeMeteoriteRepository`. Tests keep passing fakes to `MonnigApp` (§8.2.10).

## Sequence

### UC-DAT-browse-database: browsing the meteorite list

The participants follow the containers in [§5.1](architectural-design.md#51-containers). `DatabaseScreen` and `BundledMeteoriteRepository` are both inside the Visitor App.

```mermaid
sequenceDiagram
    actor V as Visitor
    participant DS as DatabaseScreen
    participant CR as BundledMeteoriteRepository
    participant BC as Bundled Content
    V->>DS: Select the Database tab (step 1)
    DS->>DS: Show the loading state (step 2)
    DS->>CR: getAll() (step 2)
    alt already loaded this launch
        CR-->>DS: cached sorted list (step 3)
    else first load, or the last one failed
        CR->>BC: load assets/content/meteorites.json (step 2)
        alt asset missing, not valid JSON, or not a list (3a)
            CR-->>DS: ContentLoadException
            DS-->>V: ContentErrorView with try again (3a1)
            V->>DS: Try again: back to step 2 (3a2)
        else
            CR->>CR: leave out unreadable entries (3c2), sort (step 3)
            CR-->>DS: sorted list (step 3)
        end
    end
    alt list is empty (3b)
        DS-->>V: "No meteorites to show" message (3b1)
    else
        DS-->>V: Rows: name or [NOT INDICATED] (step 4, 3c1), first image or placeholder (step 4, 4a)
        V->>DS: Scroll (step 5)
        DS-->>V: Build rows as they come on screen (step 6), end after the last meteorite (6b)
        V->>DS: Select a meteorite (step 7)
        DS->>V: Push MeteoriteDetailScreen with that meteorite (step 8)
        V->>DS: Back (8a): same scroll position, no reload
    end
```

The Database tab keeps its place when the visitor switches tabs and comes back (\*b), because `HomeShell` keeps each tab's navigator alive in an `IndexedStack` ([`home_shell.dart`](../../app/lib/app/home_shell.dart)). Extension 2a cannot happen in release 1.0 (the use case's *Data source* note). When Firestore arrives, it is a change inside the repository.

### UC-DAT-view-meteorite: viewing one meteorite

`List screen` is any screen that lists meteorites (the use case's Trigger), and every one of them opens the view through `MeteoriteListItem`. All participants are inside the Visitor App.

```mermaid
sequenceDiagram
    actor V as Visitor
    participant L as List screen
    participant MD as MeteoriteDetailScreen
    participant CR as BundledMeteoriteRepository
    participant G as PhotoGallery
    V->>L: Select a meteorite (step 1)
    L->>MD: Push with the selected Meteorite (step 2)
    MD-->>V: Name from the list, loading state (step 2)
    MD->>CR: getByMonnigNumber(monnigNumber) (step 2)
    alt load fails (3a)
        CR-->>MD: ContentLoadException
        MD-->>V: ContentErrorView with try again (3a1)
        V->>MD: Try again: back to step 2 (3a2)
    else no record for this number (3b)
        CR-->>MD: null
        MD-->>V: "No longer available" message (3b1)
    else record found (step 3)
        CR-->>MD: Meteorite
        MD-->>V: Name, class and group (CatalogTerms), composition, find details (FoundDate), description (step 4), [NOT INDICATED] for each empty field (3c), English marked "Not translated" (4d), Listen if translated (step 4, 3c3)
        MD->>G: The record's photos (step 4)
        G-->>V: Hero is the first photo (step 4, 4b1), or the placeholder with no gallery (4a), placeholder for a photo that fails (4c)
        V->>G: Swipe, or Next / Previous (step 5)
        G-->>V: Next or previous photo, "photo n of m" (step 6)
    end
    V->>MD: Back (step 7, or *a while loading)
    MD->>L: Pop: same place, no reload (step 8)
```

The extensions that hand off are not drawn:
- **5b:** `FullScreenPhotoPage`.
- **5c:** the 3D model tile, kept as it is (see Open questions).
- **5d:** `ListenButton`.
- **5e:** the disabled Favorites star.
- **5f:** the Similar tile.

Coming back from any of them returns to the same view without reloading it, because the view stays on the tab's navigator stack. \*b is the tab switch: the Database tab keeps the view, and `HomeShell` stops any reading. Extensions 2a and 2b cannot happen in release 1.0 (the use case's *Data source* note). From the Spring they are a change inside the repository.

## API contract

Release 1.0 calls no API (§8.2.3). This area's contracts are the repository method the screens call, the content file the repository reads, and the pre-release import job that writes that file. The error shape is §8.2.1's: one typed `ContentLoadException`, shown through `ContentErrorView`.

| Interface or job | Caller (who may) | Request | Success | Errors, by extension |
|---|---|---|---|---|
| `MeteoriteRepository.getAll()` | Collection screens, in the app (read only, `FR-CONTENT-visitor-read-only`) | None | Every readable meteorite record, sorted as the use case's *Sort order* note says. Loaded at most once per launch while loads succeed (§8.2.8) | 3a: throws `ContentLoadException` (missing asset, invalid or truncated JSON, a top level that is not an array, or entries but none readable), and the next call tries again. Calls made during a load share it. 3b: an empty list. 3c2: unreadable entries are left out and never thrown. 3c1: a record with no name is kept with an empty `meteoriteName` |
| `assets/content/meteorites.json` | Read only by `BundledMeteoriteRepository` | n/a | A JSON array of objects, field names as SRS §7.2 in camelCase (§8.2.3). `images` holds asset paths | Missing, not valid JSON (a truncated file is not valid JSON), top level not an array, or no readable entry in a non-empty array: 3a. An element that is not an object, or has a blank `monnigNumber`: left out (3c2) |
| `dart run tool/import_meteorites.dart` (run from `app/`) | The maintainer, before each release; never the app | `docs/data/meteoriteCollection.json` | Writes `app/assets/content/meteorites.json` with `monnigNumber` ← `SPECIMEN__`, `meteoriteName` ← `METEORITE_`, `onDisplay` ← `ON_DISPLAY == "Yes"`; prints how many records were written and rejected | Rejects and prints each record with no `monnigNumber`, no `meteoriteName`, or a duplicate `monnigNumber` (every copy) (§8.2.5). Exits non-zero, writing nothing, if the input cannot be read or is not an array |
| `MeteoriteRepository.getByMonnigNumber(monnigNumber)` (view) | Every screen that opens the meteorite view, in the app (read only). That includes the `TOUR` screens, which do not open meteorites yet | A `monnigNumber` exactly as the repository returned it: the specimen number such as `M398.1`, never the meteorite's number `M398` (`OI-56`). Every caller opens the view with a `Meteorite` it got from the repository, never with a number typed or derived from elsewhere | The record with that number, from the same cached list as `getAll()` (loading it first if this launch has not) | 3a: throws `ContentLoadException`, and the next call tries again. 3b: `null`. 3c: the record with its empty fields empty, never a throw |
| `assets/content/meteorites.json` (view adds fields) | Read only by `BundledMeteoriteRepository` | n/a | Each object may also hold `class` and `group` (a canonical English term), `composition`, `country`, `locationFound`, `dateFound` (`YYYY`, `YYYY-MM` or `YYYY-MM-DD`), `fall` (boolean) and `description` (an object keyed by language code, `{"en": "..."}`). An absent field is missing | A field of the wrong type, or a `dateFound` in no listed form, counts as missing (3c, `ROB-no-crash-on-bad-data`) |
| `dart run tool/import_meteorites.dart` (view adds fields) | The maintainer, before each release | Also reads `docs/data/meteoriteCollectionWithDiscription.json` | Also writes: `class` ← `CLASS` and `group` ← `GROUP`, trimmed and spelled one canonical way (below); `country` ← `COUNTRY`; `locationFound` ← `LOCATION`; `fall` ← `FALL_` (`Yes` true, `No` false); `dateFound` ← `DATE_FOUND`, normalized (below); `description.en` ← `DESCRIPTION` from the description file, for every record whose `SPECIMEN__` before its first "." equals the description's `CATALOG` (`M8` → every `M8.x`). `composition` is not written (no source column, `OI-56`) | Never rejects a record for these fields. It leaves the field out and prints the value for a date it cannot parse, a bare class `D`, or a description whose `CATALOG` matches no specimen (today `M12031`, Benguerir). A class that is not canonical and has no known variant is written as stored, and printed. A group is never dropped, except for the missing values below |

**What the import leaves out, and why the list still meets `SCA-full-collection`.** The import follows §8.2.5: a record with no number, no name, or a duplicated number is not bundled. These are data errors to fix at the source, not specimens the app may hide by choice. Today they are five records (`OI-56`): both copies of `M453.1` and of `M976.1`, and the Canyon Diablo record with no number. No record in the old data lacks a name, so the import's name rule rejects nothing today, while the app still shows a nameless record as missing (3c1) for later sources such as Firestore. The use case's *Scale* note now says that rejected records are left out until they are corrected (use cases v2.7). The import prints every rejected record so the maintainer can correct it.

The browse rows map only the fields browse and the on-display flag need. `UC-DAT-view-meteorite` adds the detail fields in the rows above. `images` stays empty until the photos and their rights are settled (`OI-54`).

**How the import cleans the detail fields (view).** The old data does not use SRS §7.2's lists (`OI-56`). `CLASS` has 18 spellings of 9 classes, and `GROUP` has 67 values, most of them scientific codes.
- **Canonical spellings.** The import writes one canonical English term per class and per named group, so that `CatalogTerms` can translate it.
  - The nine classes are Ordinary Chondrite, Carbonaceous Chondrite, Enstatite Chondrite, Chondrite, Achondrite, Primitive Achondrite, Differentiated Achondrite, Enstatite Achondrite and Iron.
  - Known misspellings map to them: `Carbonaceous Chondrites`, `EnstatiteChondrite`, `PrimitiveAchondrite`, `PAchondrite`, `DAchondrite`, `DIfferentiated Achondrite` and `Ordinary chondrite`. Group variants map the same way, for example `R-Chondrite`, `R-chondrite`, `Acapulcote`, `Pallasite,` and `Ureilite` with a trailing newline.
- **Missing values.** In **every** text field the import writes (`class`, `group`, `country`, `locationFound`, `dateFound`), `Unknown`, `Unknoen` and blank values become absent, so the view shows them as missing (3c1).
- **Ambiguous values.** A bare `D` in `CLASS` (two records) is ambiguous. It is left out and printed.
- **Matching.** Class and group values are matched to the canonical terms ignoring case, spaces, hyphens and trailing punctuation.
- **Everything else is written as stored.** That covers group codes (`H`, `IAB`, `CV3`, `L/LL`, ...) and any group or class that matches no canonical term. A real value is therefore never shown as missing.
- **Dates.** `DATE_FOUND` is a bare year in 2,418 records and free text in 657, such as `1105hrs, June 10, 1952` or `Sept. 17, 1945`. The import parses only these forms, after removing an optional leading time (`1105hrs,`, `0100hrs.,`, `1100 hrs,`, `2045hrd,`):
  - a bare four-digit year
  - a month name and a year (`July, 1959`)
  - a month name, a day and a year (`Sept. 17, 1945`, `Feb.16, 1883`, `Feb. 16. 1883`)

  Month names may be full or abbreviated, with or without a period. It drops the time of day, because the use case shows only a date, and writes the most precise form it found. Everything else is left out and printed: `Unknown`, two years (`1920 or 1921`), or anything numeric with no month name. The data has no numeric day/month forms today, and the import never guesses which number is the month (`DI-catalog-source-of-truth`).

## Key decisions

**Read the collection once and build rows lazily, instead of paging.** `getAll()` returns the whole sorted collection, and the list builds rows only as they scroll into view. Rejected: a paged repository API (offset and limit), which the use case's original "batches" asked for. In release 1.0 the content is already in memory once loaded (§8.2.8), and `KD-firestore` also reads each collection once per launch. Paging would add page state and a "next page failed" path that can never happen, and it would protect nothing. The use case was edited to match (this pull request).

**Cache only a successful load.** The repository keeps the parsed list after a load succeeds, and nothing after a load fails. Rejected: caching the load's `Future`. That would replay a failed load forever, and 3a2's "try again" could never succeed.

**Leave out records with no `monnigNumber`.** A record with no name is kept and shown as missing (3c1), but a record with no `monnigNumber` is left out (3c2). Rejected: keeping it, because step 8 and POST-2 open View meteorite by that identifier, and the list would offer a meteorite that cannot be opened.

**Reject every copy of a duplicated `monnigNumber` in the import.** Rejected: keeping the first copy. The data gives no way to tell which copy is right, and `monnigNumber` must be unique (SRS §7.2). The rejected records are printed so the maintainer can fix them at the source (`OI-56`).

**Sort in the repository, not in the import.** Rejected: pre-sorting the file. Firestore cannot rely on a file's order, and the use case fixes the order regardless of source. Sorting where the data is read keeps the order identical in 1.0 and in the Spring.

**The sort comparator.** It compares lowercased names. Equal names fall back to a plain string comparison of `monnigNumber`, and an empty name sorts last. A wrong guess here only reorders samples that share a name, which breaks no requirement. Natural number order ("M9.1" before "M10.1") and folding accented letters are left out on purpose.

**Read the record again by `monnigNumber` when the view opens (view).** The view shows the name it was given at once, then renders the record `getByMonnigNumber` returns. Rejected: rendering the `Meteorite` the list passed in. Then 3a and 3b could never happen, and once lists come from Firestore the view would show whatever the list happened to hold. In release 1.0 the extra read is one lookup in the cached list.

**A full screen, not a popup (view).** The use case leaves this to the design. The view is a route on the tab's navigator. Rejected: a modal bottom sheet. Its drag gesture competes with the gallery's swipe and the description's scroll, it is cramped at large text sizes (`USE-text-scaling`), and it would sit outside the tab navigator that step 8 and \*b rely on.

**Clean the class and group spellings in the import; translate the canonical term in the app (view).** Rejected: storing translated terms in the content file. That would put the interface language into the data, and every Firestore record would have to repeat it. Also rejected: translating the raw values, which would mean one string per misspelling. A term the app does not know is shown as stored, so a new value from a later source still appears.

**Normalize dates in the import, not in the app (view).** Rejected: parsing the free text on the device at every launch. That is fragile, it is hard to test against every phone locale, and it would leave Firestore with the same mess.

**"Only part of the record" (view 3a) means a failed load.** With bundled content, a record either parses, and its empty fields are 3c, or the file fails and the load is 3a. Rejected: a per-record completeness check, because no requirement says which fields make a record complete, and 3c already covers missing fields.

**Stop reading before the view opens another screen over itself.** This covers the full-screen photo, the 3D model and Similar. Rejected: a `RouteObserver` that stops reading whenever any route covers the view, which is more machinery for three call sites that are all in this one screen.

**Stop reading on a tab switch in `HomeShell` (view \*b).** Rejected: relying on `ListenButton.dispose`, which never runs on a tab switch because the `IndexedStack` keeps every tab's screens mounted.

## Data model

No change to the domain model ([SRS §7.2](../requirements/software-requirements-specification.md)). The area adds one bundled content file, `app/assets/content/meteorites.json`, holding a subset of the **Sample** fields (`monnigNumber`, `meteoriteName`, `onDisplay`). `images` is empty for every record in release 1.0 until the photos exist and their ownership is settled (`OI-54`). The list therefore shows the placeholder everywhere for now.

`UC-DAT-view-meteorite` adds the detail fields to the same file (`class`, `group`, `country`, `locationFound`, `dateFound`, `fall`, `description`), still with no change to the domain model. `composition` has no source column, so it shows as missing for every meteorite until `OI-56` names one. Descriptions exist in English only, for 25 meteorites (26 in the source, one unmatched), so most views show the description as missing, and Spanish shows the English marked as not translated (4d). With `images` empty, every view shows the placeholder hero and no gallery (4a) until photos exist. The gallery is built and tested now, with fakes.

## Reuse & cross-cutting

- **Error handling (§8.2.1):** `ContentLoadException` and `ContentErrorView` are its first instance, and `NotIndicated` its missing-field formatter.
- **API conventions (§8.2.3):** the content file's field names; the import is the only place old column names appear.
- **Code conventions (§8.2.4):** every string from l10n (the existing `notIndicated` and `noResults` keys, plus new keys for the load-failure message, try again, and no meteorites). Colors and the placeholder icon come from the theme. Every row and control has a semantics label.
- **Validation (§8.2.5):** the import rejects; the app parses without throwing (`Meteorite.fromJson`, reused).
- **Persistence (§8.2.8):** load once per launch, held in memory.
- **Testing (§8.2.10):** widget tests pass fakes to `MonnigApp`, as [`app/test/app_test.dart`](../../app/test/app_test.dart) already does.
- **Time (§8.2.2):** `FoundDate` formats a stored date to the precision held, for the selected language. It never reads the clock.
- **Reused:** `HomeShell` (tab navigation and keeping each tab's place), `MeteoriteDetailScreen`, `Meteorite.fromJson` and `descriptionFor`, the `MeteoriteRepository` interface, and from Speech, `ListenButton` and `SpeechService`.

**Accessibility (`USE-screen-reader`, `USE-text-scaling`).** Each row is one semantics node whose label is the meteorite's name, or the missing-field text. The thumbnail is excluded from semantics, because the row's label already names it (use case *Accessibility* note). A row with no name uses the missing-field text as its label, so no row is ever announced as blank. Rows grow with the text size rather than having a fixed height. Names wrap onto as many lines as they need, with no line limit and no ellipsis, so no name is cut off. "The largest size" means the largest `UC-PREF-customize-visual-preferences` size multiplied by the device's own text scale (`applyTextSize` in [`app.dart`](../../app/lib/app/app.dart)). Nothing clamps it.

**Accessibility in the view (view).** Every photo, the placeholder, Previous, Next, Close and the disabled Favorites star has a semantics label. A photo with no caption is labeled with the meteorite's name and its position. The "photo n of m" indicator is text, not dots. Every field label and value wraps at any text size, with no line limit. "[NOT INDICATED]" and the "Not translated" marker are words, never a color alone (the use case's *Missing values* note).

The gallery has not chosen an accessibility standard yet (`BR-accessibility-standard`, `OI-3`), so this design claims none. Beyond `USE-screen-reader` and `USE-text-scaling`, it uses Flutter's Material defaults: each row is a button in semantics, tap targets are at least 48 dp, and colors come from the theme. It makes no live announcement while loading. When a standard is named, these rows are checked against it like every other screen.

## Tests

One row per flow of `UC-DAT-browse-database`. *Widget* tests run `MonnigApp` or `DatabaseScreen` with a fake repository (§8.2.10). *Unit* tests run the repository against a fake `AssetBundle`, or the import against small input files.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-DAT-browse-database main (steps 1–4, 7–8) | widget | Selecting the Database tab shows a loading state, then the fake's meteorites in the use case's sort order, each by name with no Monnig #. Selecting one opens View meteorite for that meteorite's `monnigNumber` |
| UC-DAT-browse-database sort order | unit | The comparator ignores case, orders equal names by `monnigNumber`, and puts records with no name last |
| UC-DAT-browse-database 3a (repository) | unit | A missing asset, invalid JSON, a truncated file, a top level that is not an array, and a non-empty array with no readable entry each throw `ContentLoadException`. After a failure, the next `getAll()` reads the asset again and can succeed. Two `getAll()` calls made during one load read the asset once and get the same result |
| UC-DAT-browse-database 3a (screen) | widget | A repository that fails shows the load-failure message and try again, and no exception text. Try again after the fake recovers shows the list. The Map and Settings tabs still open while the error is showing |
| UC-DAT-browse-database 3b | widget | An empty collection shows the no-meteorites message instead of an empty list |
| UC-DAT-browse-database 3c (repository) | unit | Elements that are not objects and records with no `monnigNumber` are left out, and the rest are returned. Empty, whitespace-only, oversized (a 1,000-character name) and wrongly typed values never throw (`ROB-no-crash-on-bad-data` oracle). A record with a blank or whitespace-only name is kept with no name. A numeric `monnigNumber` such as `398` is kept as `"398"`, and a blank one is left out |
| UC-DAT-browse-database 3c1 | widget | A record with no name shows "[NOT INDICATED]" in English and "[NO INDICADO]" in Spanish, and selecting it opens View meteorite |
| UC-DAT-browse-database step 4 / 4a | widget | A record with no images shows the placeholder. A record whose first image path cannot be loaded shows the placeholder. Both rows can be selected |
| UC-DAT-browse-database steps 5–6 / 6b | widget | With 3,000 synthetic records, only rows near the screen are built. Scrolling to the end shows the last record in sort order and nothing after it |
| UC-DAT-browse-database 8a | widget | Back from View meteorite returns to the same scroll offset, and the repository's `getAll()` was called only once |
| UC-DAT-browse-database \*a | widget | The search box and filter button are on the list screen, and the filter button opens Filter (hand-off only) |
| UC-DAT-browse-database \*b | widget | Switching to another tab and back keeps the same scroll offset |
| Accessibility | widget | Each row's semantics label is the meteorite's name, or the missing-field text if it has none, and the thumbnail adds no node. At the largest preference size with a device scale of 2.0, no row overflows and a 1,000-character name wraps without being cut off (`USE-text-scaling`) |
| Header in every state (\*a) | widget | The search box, filter button, On Display tile and Favorites tile are present while loading, after a load failure, with no meteorites, and with the list |
| Import | unit | Maps `SPECIMEN__`, `METEORITE_` and `ON_DISPLAY` to their fields. Rejects a record with no number or no name, and every copy of a duplicate number. Writes nothing and exits non-zero on an input that is not an array |
| Full collection | unit | The committed `assets/content/meteorites.json` loads through the real repository without throwing and returns exactly as many records as the file has entries, today 3,070 of the 3,075 source records after the import's five rejections (`SCA-full-collection`) |

One row per flow of `UC-DAT-view-meteorite`. *Widget* tests open the view through `MonnigApp` or directly, with a fake repository and a fake `SpeechService` (§8.2.10).

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-DAT-view-meteorite main (steps 1–4, 7–8) | widget | Selecting a meteorite in the list opens the view. It shows the name, class, group, composition, country, location found, date found, observed fall and description, and no Monnig #. Back returns to the list at the same scroll offset, and `getAll()` is not called again |
| UC-DAT-view-meteorite step 2 | widget | Before `getByMonnigNumber` completes, the view shows the name passed in and a loading state |
| UC-DAT-view-meteorite 3a | widget | A failing `getByMonnigNumber` shows the load-failure message and try again, and no exception text. Try again after the fake recovers shows the details. Back still works while the error is showing |
| UC-DAT-view-meteorite 3b | widget | `getByMonnigNumber` returning `null` shows the no-longer-available message and no fields |
| UC-DAT-view-meteorite 3c, 3c1, 3c2 | widget | A record with every optional field empty shows "[NOT INDICATED]" for each, in English and Spanish. A record with no name shows it as the title |
| UC-DAT-view-meteorite 3c3 | widget | A record with no description in any language, or only a blank one, shows "[NOT INDICATED]" in its place and no Listen |
| UC-DAT-view-meteorite 3c (parsing) | unit | `Meteorite.fromJson` with empty, oversized and wrongly typed `composition`, `fall`, `dateFound` and `description` never throws, and the bad field comes back empty (`ROB-no-crash-on-bad-data`) |
| UC-DAT-view-meteorite 4a | widget | A record with no images shows one placeholder, no indicator, and no Previous or Next |
| UC-DAT-view-meteorite 4b | widget | A record with photos (and no 3D model) shows the first photo as the hero |
| UC-DAT-view-meteorite 4c | widget | A photo whose path cannot be loaded shows the placeholder in its place, and the next photo can still be reached |
| UC-DAT-view-meteorite 4d | widget | With Spanish selected and only an `en` description, the view shows the English text with the "Not translated" marker in Spanish, every label is in Spanish, and Listen is not shown |
| UC-DAT-view-meteorite step 4 (hero) | widget | With three photos and no model, the gallery has exactly three pages, the first is the hero, and the indicator starts at "1 of 3" |
| UC-DAT-view-meteorite steps 5–6 | widget | With three photos, a swipe and the Next and Previous buttons each change the photo, and the indicator reads "2 of 3" (and "2 de 3") |
| UC-DAT-view-meteorite 5a | widget | A record with one photo shows no indicator and no Previous or Next |
| UC-DAT-view-meteorite 5b | widget | Selecting a photo opens it full screen. Close returns to the view on the same photo |
| UC-DAT-view-meteorite 5c, 5e, 5f | widget | The 3D model and Similar tiles open their screens, and Back returns to the view without calling `getByMonnigNumber` again. The Favorites star is present, disabled and labeled (hand-offs only) |
| UC-DAT-view-meteorite 5d | widget | Listen asks the fake `SpeechService` to read the description in the selected language |
| UC-DAT-view-meteorite 5d1, \*b | widget | While the fake is reading, Back stops it, and so does switching to the Settings or Map tab |
| UC-DAT-view-meteorite 5b, 5c, 5f + Listen | widget | While the fake is reading, opening the full-screen photo, the 3D model screen or Similar stops it |
| UC-DAT-view-meteorite 3a1 wording | widget | The load-failure message is the view's own ("This meteorite's details could not be loaded"), not the list's |
| UC-DAT-view-meteorite \*a | widget | Back before `getByMonnigNumber` completes returns to the list, and completing it afterward throws nothing and changes nothing |
| `CatalogTerms` | unit | Each canonical class and named group gives its English and Spanish string, and a term not in the table (`IAB`, `Foo`) comes back as stored |
| `FoundDate` | unit | `1951` shows as a year only. `1952-06` shows month and year, and `1952-06-10` the full date, in English and Spanish formats. `1952-13-40`, `garbage` and an empty value are missing and never throw |
| Import (view fields) | unit | Maps each detail field as the API contract says. Every listed misspelling becomes its canonical term, `Unknown` becomes absent, and `D` is left out and printed. `1105hrs, June 10, 1952` becomes `1952-06-10`, `Sept. 17, 1945` becomes `1945-09-17`, `July, 1959` becomes `1959-07`, and `1951` stays `1951`. `1920 or 1921`, `Unknown` and `10/06/1952` are left out and printed. `Unknown` in `COUNTRY` becomes absent. A group matching no term (`CV3`) is written as stored. An unparseable date is left out and printed, and the record is kept. A description for `M8` reaches `M8.1` and `M8.38` but not `M80.1`, and one whose `CATALOG` matches no specimen is printed |
| Accessibility (view) | widget | Each photo page's label is "⟨name⟩, photo n of m", and every control has a label. At the largest preference size with a device scale of 2.0, no field overflows in either language (`USE-text-scaling`) |

## Changes to the architecture-of-record

None.

## Open questions & risks

- **`PER-database-list` has no threshold yet (`OI-13`).** Parsing about 1.5 MB of JSON happens once, before the first screen. If the first measurement on a mid-range phone shows a visible stall, parse in a background isolate (`compute`). Either way, the repository contract does not change.
- **Spring risk: reading everything once from Firestore may be slow on cellular.** `KD-firestore` reads the whole collection once per launch to stay inside the read quota (`OI-59`). Over cellular in the gallery, that may miss `PER-database-list`, and that is the risk the use case's original batches were meant to cover. It is recorded here and not designed now. The fix stays inside the Content Repository.
- **The old data does not meet SRS §7.2 yet (`OI-56`).** The import will reject these records:
  - two copies each of `SPECIMEN__` `M453.1` and `M976.1`
  - one Canyon Diablo record with no specimen number

  Some names are garbled by an encoding problem ("Vouill�", "Urua�u", "Villalbeto de la Pe�a"), and the import does not repair them. Whether `monnigNumber` is the specimen number (`M398.1`) or the meteorite's catalog number (`M398`) is also open. The import uses the specimen number because it is the only per-record identifier the data has.
- **The 3D model tile opens a separate screen (view 5c).** The use case's *Hero* note and the team decision of 2026-11-20 say there is no separate 3D screen. The tile is kept as it is, by the developer's decision for v0.2.0. `UC-DAT-view-3d-model` (Spring) must replace it with the model as the hero, and add a `model3D` field once its format is known (`OI-27`).
- **The disabled Favorites star is a control that does nothing.** Screen readers announce it as disabled. It is kept until `UC-DAT-save-favorite` (Spring), and the Similar tile likewise until `UC-DAT-view-similar-meteorites`.
- **Listen for an English fallback description** (`UC-TTS-listen-to-content` 2a) is not designed here. Until the TTS design adds it, Listen is hidden for a fallback description, so Spanish visitors cannot hear any description in 1.0, because none is translated yet.
- **`PER-detail-load` has no threshold (`OI-13`).** The view reads from memory, and images never hold up the text, so the risk is low in 1.0.
- **The Spanish class and group terms** need the native or fluent reviewer that Monnig provides (`OI-9`).
- **The description join assumes `CATALOG` is the meteorite number that prefixes `SPECIMEN__`** (`OI-56`). This copies one description to every sample of a meteorite (31 for Toluca), which fits the use case's *Assumptions* (one view per record).
- **One record per sample.** The list shows one row per record, so names such as Toluca appear many times (31 records), as the use case's Assumptions already say (`OI-56`).

---

## The questions test (before you open the pull request)

_[Start a **fresh** agent session in plan mode. Give it only the use case, the business rules it cites, the architecture-of-record's section 8, and this document, and ask:_

> _List every point you would still have to guess to implement `UC-DAT-view-meteorite` (or, for the browse design, `UC-DAT-browse-database`). For each, say what you would guess and whether a wrong guess could violate a requirement. Do not write code._

_For each item, either fix this document or keep the guess with one line on why a wrong guess breaks no requirement. Paste the list and answers into the pull request under How it was verified, in a collapsed `<details><summary>Questions test</summary> … </details>` block.]_
