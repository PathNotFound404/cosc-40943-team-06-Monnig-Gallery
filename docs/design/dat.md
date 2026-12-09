# Meteorite Catalog Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `DAT`

> **Realizes:** `UC-DAT-browse-database`, `UC-DAT-view-meteorite`, `UC-DAT-search-database`, `UC-DAT-filter-database`, `UC-DAT-view-on-display-items`, `UC-DAT-save-favorite`, `UC-DAT-view-favorites`, `FR-DATA-load-failure`, `FR-DATA-missing-field`, `FR-DATA-no-results`
> **Depends on:** `BR-only-admin-can-edit-database`, `BR-accessibility-standard`, `FR-CONTENT-visitor-read-only`, `DI-catalog-source-of-truth`, `ROB-no-crash-on-bad-data`, `SCA-full-collection`, `PER-database-list`, `USE-screen-reader`, `USE-text-scaling`, `USE-accessibility-standard`, `PER-detail-load`, `ROB-offline` (Spring), `FR-LANG-content-fallback` (Proposed), `FR-LANG-interface-text`, `FR-TTS-stop-on-leave`, `KD-bundled-content`, `KD-firestore`, `KD-state-provider`, `PER-filter-response` (search, filter), `DI-no-personal-data` (search), `SCA-group-concurrency`, `AS-catalog-data-sufficient` (filter), `MNT-content-update` (filter, on display), `OI-44` (filter and on display, `onDisplay`), `BR-permanent-exhibit` (on display), `DI-preferences-on-device` (save favorite), `DI-no-personal-data` (save favorite), `OI-41` (save favorite, view favorites), `OI-56` (save favorite, what one favorite is), `OI-39` (view favorites), `ROB-offline` (view favorites 3a)
> **See:** use cases [browse](../requirements/use-cases.md#uc-dat-browse-database-browse-the-meteorite-database), [view](../requirements/use-cases.md#uc-dat-view-meteorite-view-a-meteorite), [search](../requirements/use-cases.md#uc-dat-search-database-search-the-meteorite-database), [filter](../requirements/use-cases.md#uc-dat-filter-database-filter-the-meteorite-database) [on display](../requirements/use-cases.md#uc-dat-view-on-display-items-view-meteorites-on-display) [save favorite](../requirements/use-cases.md#uc-dat-save-favorite-save-a-favorite-meteorite) and [view favorites](../requirements/use-cases.md#uc-dat-view-favorites-view-favorite-meteorites), [specification](../requirements/software-requirements-specification.md) (§7.2 data dictionary), [business rules](../requirements/business-rules.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `b4d1488`; `UC-DAT-save-favorite` against `3efc10d`; `UC-DAT-view-favorites` against `ef73a3a` (`main` `9d9eba2` plus the Save favorite build, PR #88)

---

_**How to use this document.** It follows the team's [design-of-record template](design-of-record.md); the template's instructions apply to every section. One document for the `DAT` area: the overview, class diagram and data model are **revised in place** as use cases are added, and the sequence diagrams, API contract rows and test rows are **appended**, one set per use case. It cites `UC-*`, `FR-*` and `BR-*` and never restates them; it says only how._

_`FR-DATA-load-failure` and `FR-DATA-missing-field` are cross-cutting. They are first realized here, by the shared pieces under `app/lib/shared/`, and every later screen that reads content reuses those pieces rather than designing them again._

---

## Overview

The `DAT` area is the **Collection** component ([use case areas](architectural-design.md#52-use-case-areas-and-components)) inside the Visitor App ([containers](architectural-design.md#51-containers)). It lists, searches, filters and shows meteorites. It reads meteorite records only through the **Content Repository**, which in release 1.0 reads `assets/content/meteorites.json` from the app's Bundled Content (`KD-bundled-content`). In the Spring the repository will read Firestore instead (`KD-firestore`), and nothing above it changes. Every visible string comes from Localization (§8.2.4).

The **meteorite view** (`UC-DAT-view-meteorite`) shows one meteorite. It is opened from any list with the selected `Meteorite` and reads that record again by `monnigNumber` through the same repository. It uses Speech (`ListenButton`) for Listen, and hands Save favorite, View similar and the 3D model to their own use cases (`UC-DAT-save-favorite`, `UC-DAT-view-similar-meteorites`, `UC-DAT-view-3d-model`), which are planned for the Spring. Save favorite is designed below.

**Search** (`UC-DAT-search-database`) runs on the Meteorite Database screen. It matches in memory, in the Collection component: the screen gets the cached collection with `getAll()` and narrows it with `MeteoriteSearch`, a pure function. The repository has no search method. The results are shown with the same `MeteoriteListItem` rows as the browse list.

**Filter** (`UC-DAT-filter-database`) runs on the same screen, in memory, like search. The screen holds the applied `MeteoriteFilters` beside the search text, and the two together are one **query**. Each change to either one runs it: `getAll()`, then `MeteoriteFilters.apply`, then `MeteoriteSearch.apply` if there is search text. The filter panel is a modal bottom sheet, `FilterPanel`. Its choices come from the loaded collection (`FilterOptions.from`), not from a list kept in the app (the use case's *Values come from the data* note). The repository gains no method.

**On Display** (`UC-DAT-view-on-display-items`) is not a screen. It is a toggle tile in the Database screen's header that turns the applied filters' `onDisplayOnly` on or off and runs the query, exactly as Apply in the filter panel does. So the on-display list *is* the filtered list: the same count, badge, no-match message, Clear filters, search and place-keeping. The scaffold's `OnDisplayScreen` is removed. The repository's `getOnDisplay()` stays, because the Tour's `DisplayContents` uses it (as built, below).

**Save favorite** (`UC-DAT-save-favorite`) is the first data the visitor writes that is not a preference. A new `Favorites` `ChangeNotifier` (`KD-state-provider`), provided above the app like `Preferences`, holds the saved `monnigNumber`s in memory as a set. It saves the whole list through a `FavoritesStore` to the **Favorites Store**, a container of its own in the architecture-of-record (§5.1): one `shared_preferences` key, `favorites`, apart from the preferences record, so neither a confirmed Settings change nor a reset can touch it (`OI-41`). The meteorite view's star, `FavoriteStar`, watches `Favorites`. View favorites (`UC-DAT-view-favorites`) reads the same notifier. Nothing in it uses the network (\*b).

**View favorites** (`UC-DAT-view-favorites`) is `FavoritesScreen`, pushed on the Database tab's navigator by the existing Favorites tile (Trigger, step 1). It keeps no list of its own. It watches `Favorites`, so step 2 is a check in memory, as Save favorite's step 2 is, and it narrows the cached `getAll()` list to the records whose `monnigNumber` is saved (step 3). The rows therefore come in the database list's order (`compareForList`), a saved number with no record drops out by itself (3b), and a change made anywhere, including the star in a meteorite view opened from this list, updates the list at once. Each row is a `MeteoriteListItem` with a filled star at its end, and selecting the star removes the favorite through `Favorites.toggle` and offers Undo (5a). Nothing is written to the catalog, and nothing uses the network.

The bundled file is built before each release by an import tool (`app/tool/import_meteorites.dart`) from the team's copy of the old app's data in `docs/data` (§8.2.3, §8.2.5). The import never runs in the app.

> **As built (`UC-DAT-browse-database`).** `import_meteorites.dart` was **not** built. After this design merged, `main` gained `app/tool/build_content.dart` (PR #64), and the committed `meteorites.json` was then replaced by hand with the online-catalog copy (`docs/data/meteoriteCatalogCombined.json`). That file keeps every column, stores `onDisplay` and `fall` as `"Yes"`/`"No"` text, and has 3,075 entries, one with no `monnigNumber` and no duplicates. Browse reads only `monnigNumber`, `meteoriteName` and `images`, which that file already holds correctly, so browse was built against it as it is. Which tool owns the file, and how `onDisplay`, `fall` and `description` reach the app as the view and on-display rows below require, is an open question (Open questions).

Until `UC-DAT-save-favorite`, this design did not change the architecture-of-record. Save favorite adds the Favorites Store (Changes to the architecture-of-record). View favorites changes nothing there.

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
    class MeteoriteRepository {
        <<changed, interface>>
        +getAll() List~Meteorite~
        +getByMonnigNumber(n) Meteorite?
    }
    class MeteoriteSearch {
        <<new>>
        +fold(text)$ String
        +apply(meteorites, text)$ List~Meteorite~?
    }
    class MeteoriteSearchField {
        <<new>>
        +onSearch(text)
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
    class MeteoriteFilters {
        <<new>>
        +activeCount int
        +apply(meteorites) List~Meteorite~
    }
    class FilterOptions {
        <<new>>
        +from(meteorites)$ FilterOptions
    }
    class FilterPanel {
        <<new, replaces FilterScreen>>
        +show(context, applied)$ MeteoriteFilters?
    }
    class NarrowingChoiceList {
        <<new>>
    }
    class YearRangeField {
        <<new>>
    }
    DatabaseScreen --> MeteoriteRepository
    DatabaseScreen --> FilterPanel
    DatabaseScreen --> MeteoriteFilters
    FilterPanel --> MeteoriteRepository
    FilterPanel --> FilterOptions
    FilterPanel --> NarrowingChoiceList
    FilterPanel --> YearRangeField
    FilterPanel --> CatalogTerms
    NarrowingChoiceList --> MeteoriteSearch : fold
    MeteoriteFilters --> Meteorite
    DatabaseScreen --> MeteoriteListItem
    DatabaseScreen --> ContentErrorView
    DatabaseScreen --> MeteoriteSearchField
    DatabaseScreen --> MeteoriteSearch
    MeteoriteSearch --> Meteorite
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
    class Favorites {
        <<new, ChangeNotifier>>
        +load()
        +contains(monnigNumber) bool
        +toggle(monnigNumber) FavoriteResult
    }
    class FavoritesStore {
        <<new, interface>>
        +load() List~String~
        +save(monnigNumbers)
    }
    class SharedPreferencesFavoritesStore {
        <<new>>
    }
    class InMemoryFavoritesStore {
        <<new, tests>>
    }
    class FavoriteStar {
        <<new>>
    }
    MeteoriteDetailScreen --> FavoriteStar
    FavoriteStar --> Favorites
    Favorites --> FavoritesStore
    FavoritesStore <|.. SharedPreferencesFavoritesStore
    FavoritesStore <|.. InMemoryFavoritesStore
    class FavoritesScreen {
        <<changed, replaces placeholder>>
        -remove(meteorite)
        -undo(monnigNumber)
    }
    Favorites : +isEmpty bool
    Favorites : +isUnreadable bool
    DatabaseScreen --> FavoritesScreen : Favorites tile
    FavoritesScreen --> Favorites
    FavoritesScreen --> MeteoriteRepository
    FavoritesScreen --> MeteoriteListItem : trailing star
    FavoritesScreen --> ContentErrorView
```

- [`app/lib/collection/bundled_meteorite_repository.dart`](../../app/lib/collection/bundled_meteorite_repository.dart) (new): the release 1.0 Content Repository for meteorites. It loads the asset through an injected `AssetBundle` (so tests can feed it bad files), parses it, leaves out unreadable entries (3c2), sorts it with `Meteorite.compareForList`, and keeps the result, as an unmodifiable list, for the rest of the launch (§8.2.8). It caches **only a successful load**. A call that arrives while a load is running gets that same load, so the file is never parsed twice at once, and a failed load is forgotten so that the next call reads again. Any load failure becomes a `ContentLoadException` (§8.2.1), and its cause is logged with `debugPrint` only (§8.2.7). These count as failures (3a): the asset is missing; it is not valid JSON, which is also what a truncated (partial) file is, because the array never closes; the top level is not an array; or the array has entries but none of them is readable. An empty array is 3b, not a failure. `getByMonnigNumber` works over the same cached list, and its own use case revises it. `getOnDisplay` is removed (on display, below). It has no `search` method (search, below).
- [`app/lib/collection/meteorite.dart`](../../app/lib/collection/meteorite.dart) (changed): adds the list sort comparator, which implements the use case's *Sort order* note. `fromJson` is reused unchanged: it never throws (§8.2.5). Its existing rules decide what a field holds. Text is trimmed, and a blank or whitespace-only value counts as missing. A number or other scalar where text is expected is kept as its text, so `398` becomes `"398"`. Anything else (a list or an object) counts as missing. So a blank name shows the missing-field text (3c1), and a blank `monnigNumber` means the record is left out (3c2).
- [`app/lib/collection/meteorite_repository.dart`](../../app/lib/collection/meteorite_repository.dart) (changed): `FakeMeteoriteRepository` sorts with the shared comparator, so the fake and the real repository give the same order. For search, `search(query)` is **removed** from the interface and the fake (see Key decisions). For on display, `getOnDisplay()` was to be removed the same way, but it stays (on display, as built, Key decisions). The scaffold's version also matched the Monnig #, which the use case does not ask for (`OI-43`).
- [`app/lib/collection/screens/database_screen.dart`](../../app/lib/collection/screens/database_screen.dart) (changed): stops using `PlaceholderPage`. It becomes a `Scaffold` with one scroll view whose meteorite list is built lazily (`SliverList.builder` or equivalent). The scroll view has two parts:
  1. **Header, at the top, scrolling with the list:** the search box, the filter button (in the app bar, so it is always visible), and the On Display and Favorites tiles. They are hand-offs to their own use cases (\*a). On Display is a toggle on this screen (on display, below), and Favorites is unchanged. They are shown in **every** state, so \*a is always reachable.
  2. **Below the header, exactly one of four states:** loading, load failed (3a), no meteorites (3b), or the list.

  The screen starts its load in `initState`. The scroll position kept by 8a and \*b is the whole scroll view's position, header included. The load state lives in the screen's own `State` (`KD-state-provider`: it is used by one widget only).
- `app/lib/collection/meteorite_search.dart` (new, search): pure Dart, no Flutter. It implements the use case's *What matches* and *Sort order* notes.
  - `fold(text)` lowercases the text, turns each accented Latin letter into its base letter (`é` → `e`), and drops every character that is not a Unicode letter or digit (spaces, hyphens, periods, apostrophes, parentheses, and combining accent marks, so a pasted decomposed `é` folds to `e`). The accent table is written by hand for the Latin-1 Supplement and Latin Extended-A letters, and folds the special letters too (`ß` → `ss`, `æ` → `ae`, `œ` → `oe`, `ø` → `o`, `đ` → `d`, `ł` → `l`); it adds no package. A letter missing from the table is kept as it is.
  - `apply(meteorites, text)` returns `null` when the folded text is empty, which means "no search" (3b, 3c). Otherwise it returns the meteorites whose folded name contains the folded text: first those whose folded name **starts with** it, then the rest, each group ordered by `Meteorite.compareForList`. A record with no name folds to an empty string and never matches (5c). It never throws.
  - It takes the list it searches, so a caller can pass a filtered list (`UC-DAT-filter-database`), including one narrowed to items on display (`UC-DAT-view-on-display-items` 5a).
- `app/lib/collection/screens/meteorite_search_field.dart` (new, search): the search box.
  - It owns the pause timer: **300 ms** after the last change, it calls `onSearch` with the box's text **as it is when the timer fires**. Every change restarts the timer, so each pause sends at most one search (3a). The keyboard's search key and the clear control each cancel a pending timer before they call `onSearch`, so a pause can never search for text that is no longer in the box.
  - Autocorrect and keyboard suggestions are off, because they would rewrite meteorite names. It has no `restorationId`, so the text is never restored after the app closes (\*a1, *Privacy* note).
  - It accepts at most 100 characters, typed or pasted, through a length-limiting input formatter, and shows no character counter (3d).
  - It shows a clear control while the box is not empty. Selecting it empties the box and calls `onSearch('')` at once (3b).
  - It has a screen-reader label, and the clear control has its own.
  - The text is never logged or saved (`DI-no-personal-data`).
  - **As built:** it owns its `FocusNode` and unfocuses it when the visitor taps outside the box (`onTapOutside`), for example on a result or a header tile. Otherwise the route's focus scope gives the box focus back when the visitor returns from View meteorite, and the list scrolls back up to the box, losing the place (8a).
- [`app/lib/collection/screens/database_screen.dart`](../../app/lib/collection/screens/database_screen.dart) (changed, for search): the header's search box becomes `MeteoriteSearchField`. The search text and the search state live in the screen's own `State` (`KD-state-provider`). The **screen owns the `TextEditingController`** and passes it to the field. The header is its own sliver above the lazily built list, never one of the list's items, so the field is never disposed while the list scrolls and the text is never lost (8a, \*a).
  - When `onSearch` gives text that folds to empty, the screen ends the search (3b1, 3c1). With no filter applied, it shows the unfiltered list again, with no count. It gets it by running the query like any other (a new sequence number and `getAll()`, which returns the cached list at once), so a state left over from an earlier failed load is never shown again. With filters applied, it runs the query for the filters alone (filter, below). Either way the list starts at the top.
  - If the text folds to the same string as the search whose results are on screen, nothing happens: no new search, and the place in the list is kept. This covers a pause that ends after the visitor has selected a meteorite, or text that differs only by spaces (8a1).
  - Otherwise it starts a search: it takes the next **sequence number**, shows the loading state, awaits `getAll()`, narrows the list with the applied `MeteoriteFilters` (filter, below), and passes the result to `MeteoriteSearch.apply`. A result whose sequence number is no longer the latest is dropped (3a1). With the list already cached, the result arrives before the next frame, so the loading state is not drawn.
  - A search does not wait for the browse load. It awaits `getAll()` itself, which shares a load already running (see the repository). So if the visitor types before the list has loaded, the search's own states replace the browse states, and the full list is never shown with text in the box (POST-1).
  - While a search is active, the part below the header is exactly one of four states: loading, search failed (5a), no matches (5b), or the results. The results are a count line ("3 meteorites found") followed by the same lazily built `MeteoriteListItem` rows as the browse list. A new result set starts at the top of the list.
  - **Search failed (5a)** is `ContentErrorView` with the message "The search could not be completed". Try again searches again for the text in the box, which is kept.
  - **No matches (5b)** is the message "No meteorites match your search." (`FR-DATA-no-results`). With any filter applied, it is the filters' message and its Clear filters control instead (5b1; filter, below).
  - Coming back from View meteorite (8a) and switching tabs and back (\*a) find the screen as it was, because it stays mounted. Nothing searches again.
- `app/lib/collection/meteorite_filters.dart` (new, filter): pure Dart, no Flutter.
  - `MeteoriteFilters` is an immutable value. It holds a set of stored values for each of class, group, composition and country, a year range (a from and to pair, or `null` for "All"), and `onDisplayOnly`. An empty set means that filter is at "All". It has value equality, so the screen can tell when the panel returned what was already applied.
  - A filter matches a record by **exact equality** with the stored value, as `fromJson` trimmed it. The choices are the same stored values, so a choice always matches its own records. Spelling variants are a data issue (`OI-62`), not something the filter folds away.
  - `activeCount` is the number of the six filters not at "All" (POST-1). `isEmpty` means it is 0.
  - `apply(meteorites)` keeps the records that match: within one filter, any selected value (OR); across filters, all of them (AND) (the use case's *How filters combine* note). It keeps the input order. A record with no value for a filter that is set does not match it (6c1). It never throws.
  - A record's **year** is `FoundDate.year(dateFound)`: the year of any date the view can show, and none exactly where the view shows "[NOT INDICATED]". So it reads `YYYY`, `YYYY-MM`, `YYYY-MM-DD` and the catalog's written forms (`1105hrs, June 10, 1952` is 1952, not 1105). A missing or unreadable `dateFound` has no year. **As built (filter, developer decision 2026-12-08):** this replaced "the first four digits of `dateFound`", which gives a wrong year for 543 records of the bundled file while the import does not exist (Open questions). Read this way, the file's years run from 1400 to 2016, and 114 records have none.
  - `FilterOptions.from(meteorites)` gives the panel its choices from the loaded list: the distinct stored classes, groups, compositions and countries (exact strings, after `fromJson`'s trim), and the distinct years, in order. A filter that no record has a value for has **no** choices, and the panel leaves it out (the use case's Assumptions). Today that is composition, which has no source column (`OI-56`).
- `app/lib/collection/screens/filter_panel.dart` (new, filter): the filter panel. It replaces the scaffold's [`filter_screen.dart`](../../app/lib/collection/screens/filter_screen.dart), which is deleted.
  - **Shown as a modal bottom sheet** on the tab's navigator, with `isScrollControlled: true`, `useSafeArea: true` and `enableDrag: false`. It can grow to the full height. Its entry point takes the applied filters and returns a new `MeteoriteFilters` on Apply, or `null` otherwise.
  - **Layout.** The title and Close are pinned at the top, and Clear all and Apply are pinned at the bottom. Between them, the content scrolls. Class, Group, Composition, Country found and Year found are collapsible sections, collapsed by default, each showing its current value in its header ("All", or what is selected). On display only is a switch, not a section. So the pinned bars stay small and the buttons never sit below a long list, at every text size (`USE-text-scaling`).
  - **Closing without applying (4a).** The Close button, a tap outside the sheet, and system back all return `null`. The drag is off, so dragging does not close it (Key decisions).
  - **Choices (step 2).** On opening, it shows a loading state, awaits `getAll()`, and builds `FilterOptions`. Each filter starts at its applied value, or "All". The panel's working copy of the filters lives in its own `State` (`KD-state-provider`).
  - **Choices fail to load (2a).** If `getAll()` throws, the failure is silent: the data filters have no choices, so they are left out, as a filter with no values always is. On display only, Clear all and Apply remain (2a1). There is no Try again in the panel. Reopening it tries again, because the repository caches only a successful load (2a2).
  - **Applied filters the panel cannot show** (after 2a) are kept on Apply: the panel's working copy starts as the applied filters, and only the visitor's own changes alter it (POST-1). Clear all still clears them (3c).
  - **Class** is one multi-select chip per class. **Group**, **Country** and **Composition** are each a `NarrowingChoiceList`, because there are 66 groups and about 100 countries. Class and group labels go through `CatalogTerms`, in the selected language where it knows the term. Countries and compositions are shown as stored. Each list is sorted A to Z, case-insensitively, by the label shown, so the order may differ between languages.
  - **Year found** is a `YearRangeField`. **On display only** is a switch, off by default, that matches `onDisplay` (`OI-44`).
  - **Clear all (3c)** sets the working copy to "All" and changes nothing on the screen behind. It does not empty the narrowing text, which is gone when the sheet closes anyway.
  - **A tab switch while the sheet is open (\*a).** The tab bar stays tappable under the sheet. The sheet stays open on its tab with its unapplied changes, as the tab keeps everything else. **As built:** `HomeShell` closed every `PopupRoute` on a tab switch, so that an open dropdown menu does not survive it, and a modal bottom sheet is a `PopupRoute` too. Its tab switch now stops at a `ModalBottomSheetRoute`, so the sheet stays, and an open year list inside it still closes.
  - **Apply (step 4)** is always enabled, because no invalid choice can be made. On Apply, a year range equal to the lowest and highest year is returned as `null`, which is "All" (Key decisions). So applying with everything at "All" returns empty filters (4b).
- `NarrowingChoiceList` (new, filter, in `filter_panel.dart`): a text box above a checkbox list. Typing narrows the list to values whose folded **label as shown** (translated, for groups) contains the folded typed text, through `MeteoriteSearch.fold` (reused), so "mexico" finds Mexico and a Spanish visitor can type the Spanish term. The selected values are always listed first, outside the narrowing, so typing never hides a selection. When no other value matches, the selected values stay listed, with "No value matches" below them, and nothing new is selected (3b1). The typed text is not kept after the sheet closes. The text box and each checkbox have a screen-reader label.
- `YearRangeField` (new, filter, in `filter_panel.dart`): two dropdowns, From and To. Each lists only the years present in the data (`FilterOptions`), and each is limited by the other: From offers no year after the chosen To, and To none before the chosen From. There is no slider and no typing, so an invalid range cannot be entered, and the use case's 3a is removed (use cases v2.11). Both start at the ends of the range, which is "All". "In the future" needs no clock in the app (§8.2.2): the years come from the catalog, and the import leaves out future dates (API contract). The real data spans many centuries, so the field needs no handling for a catalog with one year or none; test fakes always hold at least two different years.
- [`app/lib/collection/screens/database_screen.dart`](../../app/lib/collection/screens/database_screen.dart) (changed, for filter): the applied `MeteoriteFilters` live in the screen's own `State` beside the search text. Together they are the **query**, and the search bullets above apply to every query: one sequence number, one loading state, stale results dropped, and a new result set starting at the top.
  - The Filter button in the app bar opens `FilterPanel` with the applied filters (step 1). A `null` result changes nothing (4a1). A result equal to the applied filters also changes nothing, so the list keeps its place. Any other result becomes the applied filters and runs the query (step 5).
  - The panel can be opened while a query is loading. Applying starts a newer query, and the sequence number drops the older result.
  - With no search text and no filters, the screen shows the unfiltered list with no count (4b1), got by running the query like any other, never by reusing an earlier state (search, above). Turning the On Display tile off with nothing else applied is this case (on display 1a). With filters alone, the results are in `compareForList` order, under search's count line ("n meteorites found"). With search text, they are in search's order, because the filtered list goes through `MeteoriteSearch.apply` (step 7, as edited in this pull request).
  - The Filter button shows the active count as a badge when it is above 0, and no badge at 0 (POST-1, step 7, 4b1). Its screen-reader label is "Filter" or "Filter, n active".
  - **Load failed (6a).** `ContentErrorView` with the generic "could not be loaded" message, or search's message when there is search text. The filters and the text are kept, and Try again runs the same query (6a1, 6a2). The Filter button stays usable, so the visitor can change the filters (6a2).
  - **No matches with any filter applied (6b).** The message "No meteorites match current filters." in place of the list, with a Clear filters control (`FR-DATA-no-results`). Clear filters empties the applied filters, keeps the search text, and runs the query (6b2, search 5b2). This message also shows when the catalog is empty and a filter, such as On display only, is applied: either message would be accurate.
  - Coming back from View meteorite (9a) and switching tabs and back (\*a) find the filters, the badge and the list as they were, because the screen stays mounted. Nothing is loaded again.
- [`app/lib/collection/screens/database_screen.dart`](../../app/lib/collection/screens/database_screen.dart) (changed, for on display): the header's On Display `NavTile`, which always pushes a route, is replaced by a Material **`SwitchListTile`** titled `onDisplayTitle`. `NavTile` itself is unchanged, and Favorites keeps using it. There is no new widget class.
  - The switch is the visible shape of "on" (not color alone), and its semantics are **toggled** (`toggled: true/false`), so the screen reader says on or off, never "selected" alone (the use case's *Accessibility* note, `USE-screen-reader`). Its colors come from the theme (§8.2.4).
  - Its value is `applied.onDisplayOnly`. It holds no state of its own, so the tile, the panel's switch and the badge can never disagree.
  - Selecting it makes a copy of the applied filters with `onDisplayOnly` flipped, makes that copy the applied filters, and runs the query through the **same path as a panel result** (filter, above): next sequence number, `getAll()`, loading state, and the new result set starting at scroll offset 0. Search text and the other filters are kept (step 2, 1a). It uses the search text the screen last applied. A search pause still pending then runs its own, newer query, and the sequence number keeps only the newest result. Keyboard focus is left as it is.
  - **One announcement, in the app's language.** When the result of a query started by the tile arrives, the screen sends **one** screen-reader announcement that says both the state and the result, for example "On Display on. 137 meteorites found", or "On Display off." followed by the count, the no-matches message, or nothing for the unfiltered list. It does not send search's count announcement as well. So the two can't cut each other off, and the state is spoken in the selected language (`FR-LANG-interface-text`), not only as the platform's own "on" or "off" word. That word is still spoken when the visitor focuses the switch, as for the panel's switch. l10n adds two strings: "On Display on." and "On Display off."
  - The header scrolls with the list, as browse designs it. Once the visitor scrolls down, the Filter button's badge, in the always-visible app bar, is the sign that the list is narrowed. That is enough, because On display only counts in it (POST-1). Rejected: pinning the tile, which would change the browse header for one control.
  - Everything after that is filter's: the count line (step 4), the badge, which counts On display only like any other filter (POST-1), 3a as filter 6a, 3b as filter 6b with Clear filters, which empties every filter and so turns the tile off (3b1), and 7a and \*a, which keep it because the screen stays mounted.
  - `FilterPanel` is reused unchanged. Its On display only switch starts at the applied value, so it shows on when the tile is on (5b1), and applying it off turns the tile off.
  - **As built.** In Flutter 3.47, `SwitchListTile`'s merged semantics node has the switch's toggled state and also `ListTile`'s selected *state*, never set to selected. So the screen reader says on or off and never "selected", which is what this design asks. The panel's switch is the same. A query started by the tile that fails is announced as its state, then the load-failure message when another filter or search text is applied, or the state alone when nothing else is.
- `app/lib/collection/screens/on_display_screen.dart` (**deleted**, on display): the scaffold's separate On Display screen. Its import and its `NavTile` in `database_screen.dart` go. `getOnDisplay()` stays for the Tour (Key decisions).
- `app/lib/collection/screens/meteorite_list.dart` (**deleted**, on display, as built): the short `FutureBuilder` list that only `OnDisplayScreen` used, with its l10n string `noResults` (developer decision).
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

  **Reading stops whenever another screen opens over the view.** `ListenButton` does this itself when a route covers its own (`FR-TTS-stop-on-leave`; `UC-TTS-listen-to-content` \*a "opening another screen"). So the full-screen photo, the 3D model screen and Similar are all pushed on the tab's own navigator, and the view never calls `SpeechService.stop()` (**as built**; see Key decisions). The Monnig # is **not** shown, so the current `fieldMonnigNumber` tile goes. The Similar tile and the 3D model tile **stay as they are** until their own use cases (view 5c, 5f; see Open questions). The star (5e) is `FavoriteStar`, below. A result that arrives after the screen has closed is dropped (view \*a). The load state lives in the screen's own `State` (`KD-state-provider`).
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
  - **As built**, it also reads the catalog's written English dates, which the bundled file still holds: a month name with a year, or with a day and a year, after an optional time of day, which is dropped (`July, 1959`, `1145hrs, Nov. 22, 2004`). See Key decisions.
  - Any other value, including an impossible date such as `1952-13-40` and two years (`1920 or 1921`), counts as missing. So does any error while formatting: `FoundDate` catches it and returns missing, so a date can never crash the view (`ROB-no-crash-on-bad-data`).
- [`app/lib/collection/meteorite.dart`](../../app/lib/collection/meteorite.dart) (changed, for view as well): adds `composition`, an optional text field parsed like the others. `descriptionFor` is reused. There is **no** `model3D` field, because no scans exist and their format is undecided (`OI-27`). The hero is therefore always the first photo or the placeholder, which is what 4b1 says to show when a model has not loaded.
- [`app/lib/app/home_shell.dart`](../../app/lib/app/home_shell.dart) (changed): calls `SpeechService.stop()` whenever the visitor switches tabs. The `IndexedStack` keeps a tab's screens mounted, so `ListenButton.dispose` never runs on a tab switch, and reading would otherwise go on into Settings (view \*b1, `FR-TTS-stop-on-leave`). It also removes keyboard focus on a tab switch, so the keyboard cannot keep typing into the hidden search box (search \*a).
- [`app/lib/speech/listen_button.dart`](../../app/lib/speech/listen_button.dart) (reused, unchanged): Listen (5d). Its `dispose` already stops reading when the view is closed.
- `app/lib/shared/content_load_exception.dart` (new): the one typed failure the Content Repository raises (§8.2.1). Screens never show its message.
- `app/lib/shared/content_error_view.dart` (new): the shared "could not be loaded" view with a try-again control (`FR-DATA-load-failure`, §8.2.1). Every later content screen uses it. It takes an optional message, which defaults to the generic one ("This content could not be loaded."). The Database screen passes "The meteorites could not be loaded." (browse 3a1, as built), and the meteorite view passes "This meteorite's details could not be loaded" (view 3a1).
- `app/lib/shared/not_indicated.dart` (new): the shared missing-field formatter (`FR-DATA-missing-field`, §8.2.1), `NotIndicated.format(value, l10n)`: a null or blank value becomes the existing l10n key `notIndicated`.
- `app/tool/import_meteorites.dart` (new): the pre-release import. It is described under API contract, and `UC-DAT-view-meteorite` adds the detail fields. **Not built with browse** (see the as-built note under Overview).
- `app/assets/content/meteorites.json` (new, generated by the import and committed), with its asset entry in [`app/pubspec.yaml`](../../app/pubspec.yaml) (changed).
- l10n, `app/lib/l10n/app_en.arb` and `app_es.arb` (changed, for view): the field labels (composition, country, observed fall, description, Yes, No), the "no longer available" message, the "details could not be loaded" message, the "Not translated" marker, "photo n of m", Previous, Next, Close, the placeholder image's label ("No photo available"), the loading indicator's label, and the class and group terms. The Spanish terms need the reviewer from `OI-9`. Search adds the result count (a plural: "1 meteorite found", "{count} meteorites found"), the no-matches message, the search-failed message, and the labels for the search box and its clear control. Filter adds the filter labels (Class, Group, Composition, Country found, Year found, On display only), All, Apply, Clear all, Close, From, To, "No value matches", "No meteorites match current filters.", Clear filters, and the Filter button's label (a plural: "Filter, {count} active"). It reuses `filterTitle` for the panel's title. **As built**, it also adds `yearRangeValue` ("{from} to {to}", "{from} a {to}") for the Year found header, which shows the chosen range, and reuses `close` and `loading`. The narrowing text boxes are labeled with their filter's name, so they need no string of their own. The Spanish is drafted now, and the pull request lists the new strings for the `OI-9` reviewer. On display reuses `onDisplayTitle` ("On Display", "En exhibición") for the tile, and adds the two announcement strings "On Display on." and "On Display off." (Spanish drafted for `OI-9`).
- [`app/lib/main.dart`](../../app/lib/main.dart) (changed): provides `BundledMeteoriteRepository` in place of `FakeMeteoriteRepository`. Tests keep passing fakes to `MonnigApp` (§8.2.10).

**Save favorite** (`UC-DAT-save-favorite`):

- `app/lib/collection/favorites.dart` (new): `Favorites`, `FavoritesStore` and `InMemoryFavoritesStore`, after the shape of [`preferences.dart`](../../app/lib/preferences/preferences.dart).
  - `Favorites` is a `ChangeNotifier` (`KD-state-provider`). It holds the `monnigNumber`s in an insertion-ordered set, so step 2's check is a lookup in memory, never a read of the device.
  - `load()` is called once, in `main.dart`, before `runApp`. Nothing stored gives an empty set. If the store's read **throws**, the set is empty and the list is marked *unreadable* (Key decisions).
  - `toggle(monnigNumber)` returns `added` (step 3), `removed` (2a1), `failed` (\*a) or `ignored`. It builds the new list, awaits `save`, and only then changes the set and notifies (save, then change).
  - **While any toggle is saving**, for any meteorite, another call returns `ignored` at once. The star does nothing with `ignored`: no announcement, no message, no change. So two quick taps cannot race.
  - **If the list is unreadable**, `toggle` first reads it again. If that read throws too, it returns `failed` and never calls `save`. If it succeeds, the read list replaces the set and listeners are notified **whatever happens next**, because it is the true list; the list is no longer unreadable. While the list was unreadable, every star showed outlined, labeled "Save favorite", so the visitor asked to **save**. If the read list already holds this `monnigNumber`, nothing is saved, and the result is `added`: the star fills and "Saved to favorites" is announced, which is the true state and what the visitor asked for. Otherwise the toggle adds it as in step 3. A toggle after an unreadable launch never removes a favorite (Key decisions).
  - **Empty values.** Removing the last favorite saves an empty list; the key is not deleted. A `monnigNumber` saved again after removal goes to the end of the list.
  - `InMemoryFavoritesStore` is the test store (§8.2.10). It can be told to fail its next read or save, for \*a.
- `app/lib/collection/shared_preferences_favorites_store.dart` (new): the real store, the Favorites Store container. It stores the list as **one JSON-encoded string** (a JSON array of strings) under the key `favorites`, with `getString` and `setString` on `SharedPreferencesAsync`, exactly like [`shared_preferences_store.dart`](../../app/lib/preferences/shared_preferences_store.dart). Rejected: `getStringList`, which can itself throw on a stored value of another type, so a type error and a failed read would look the same. With one string, the two cases are separate:
  - **A failed read** is an exception from `getString` itself. `load` rethrows it, and `Favorites` marks the list unreadable (Key decisions).
  - **Bad content** is everything after a successful `getString`: text that is not valid JSON, a top level that is not an array, entries that are not strings, blank strings and duplicates. `load` never throws for these (§8.2.5). It keeps the non-blank strings, each once, in order, and anything else gives an empty list. No key gives an empty list. `save` throws on a failed write. It logs with `debugPrint` only (§8.2.7).
- `app/lib/collection/screens/favorite_star.dart` (new): `FavoriteStar(monnigNumber)`, the Save favorite control.
  - It is an `IconButton` with `Icons.star` when `Favorites.contains` is true and `Icons.star_outline` when not. The two differ in shape, not only color (`USE-accessibility-standard`). Both use the app bar's own icon color from the theme (§8.2.4), with no color of their own: the shape carries the state, and the app bar's colors are already the theme's (`CO-monnig-branding`). It is the **last** of the app bar's actions.
  - It has **no tooltip**, because a tooltip shows text on a long press, and the use case shows no text. Its screen-reader label is the action, "Save favorite" or "Remove favorite", in the selected language (the use case's *Control* note).
  - On `added` or `removed` it sends one announcement, "Saved to favorites" or "Removed from favorites", with `SemanticsService.sendAnnouncement`, as `DatabaseScreen` does (step 4, 2a2).
  - **The bulge (developer's request, after the design merged).** On `added` or `removed`, while the view is still open, the star grows to 1.3 times its size and settles back, in 300 ms (`ScaleTransition`). It plays only when the star changed, never on `failed` or `ignored` (\*a2), and not at all when the device asks for reduced motion (`MediaQuery.disableAnimationsOf`). It shows no text and does not change the star's tap target or semantics.
  - On `failed` it shows a `SnackBar` (\*a1): "The favorite could not be removed." if the star was filled, and otherwise "The favorite could not be saved." (that includes a failed re-read, when the true state is unknown). It shows no exception text (§8.2.1).
  - **Where the snack bar appears.** `ScaffoldMessenger.of(context)` shows it in the **outermost** `Scaffold`, which is `HomeShell`'s, above the bottom tab bar, as Settings' messages already are. The view's `AppBar` is a plain, pinned `AppBar` in the view's own `Scaffold`, never a collapsing sliver, so the star stays at the top and the snack bar at the bottom never covers it. It uses the default duration with no action. Whether a timed message meets the gallery's standard waits on `OI-3` (Open questions).
  - **The view closes during a save.** The star takes the `ScaffoldMessenger` before awaiting `toggle`, as Settings does. If the view has closed by the time the result arrives, a `failed` result still shows its snack bar, so a failure is never silent, but no announcement is sent for `added` or `removed`, because the visitor has left the meteorite it is about.
  - **Semantics.** The star has no toggled or selected flag. The label already says the state, so a flag would make the screen reader say "Remove favorite, on". If VoiceOver reads the new label as well as the announcement, that is accepted.
- [`app/lib/collection/screens/meteorite_detail_screen.dart`](../../app/lib/collection/screens/meteorite_detail_screen.dart) (changed, for save favorite): the disabled `IconButton` with the `favoritesTitle` tooltip is replaced by `FavoriteStar(monnigNumber)`. The star is in the app bar's actions **only in the loaded state** (PRE-1). It is absent while loading, after a load failure (view 3a) and when the meteorite is no longer available (view 3b). Selecting it changes nothing else on the screen, so the view stays at the same place (step 5).
- [`app/lib/app/app.dart`](../../app/lib/app/app.dart) (changed): `MonnigApp` takes a required `favorites` and provides it with `ChangeNotifierProvider.value`, beside `Preferences`.
- [`app/lib/main.dart`](../../app/lib/main.dart) (changed, for save favorite): builds `Favorites(SharedPreferencesFavoritesStore())`, awaits its `load()`, and passes it to `MonnigApp`. This is the only place the real store is wired.
- Test support (changed): every test that builds `MonnigApp` passes `Favorites(InMemoryFavoritesStore())`: [`collection_harness.dart`](../../app/test/support/collection_harness.dart), [`settings_harness.dart`](../../app/test/preferences/settings_harness.dart), [`app_test.dart`](../../app/test/app_test.dart) and [`listen_button_test.dart`](../../app/test/speech/listen_button_test.dart). The harnesses accept a store, so a test can start with saved favorites or a failing store. **As built:** [`tour_harness.dart`](../../app/test/tour/tour_harness.dart)'s `tourApp` also provides a `Favorites` (optionally passed in), because the meteorite view tests build the view through it, without `MonnigApp`. `InMemoryFavoritesStore`'s `failReads` and `failSaves` keep failing until they are turned off, rather than failing only the next call, so a test can fail the launch read and the re-read alike.
- l10n, `app_en.arb` and `app_es.arb` (changed, for save favorite): "Save favorite", "Remove favorite", "Saved to favorites", "Removed from favorites", "The favorite could not be saved.", "The favorite could not be removed." `favoritesTitle` stays, for the Favorites tile. **`resetConfirmMessage` (PREF) changes**: "Your favorites are kept." is added as its own last sentence (`UC-PREF-reset-preferences` step 2; [pref.md](pref.md) deferred it until favorites existed). The Spanish is drafted for the `OI-9` reviewer.

**View favorites** (`UC-DAT-view-favorites`):

- [`app/lib/collection/screens/favorites_screen.dart`](../../app/lib/collection/screens/favorites_screen.dart) (changed): stops using `PlaceholderPage`. It becomes a `StatefulWidget` with a plain `AppBar` titled `favoritesTitle`. Below it is **exactly one of five states**, decided in this order:
  1. **unreadable** (2b): `Favorites.isUnreadable`. `ContentErrorView` (reused unchanged; it already takes a message) with "Your favorites could not be read." Try again calls `Favorites.load()` (2b2). The screen never shows 2a while the list is unreadable.
  2. **no favorites** (2a): `Favorites.isEmpty`. The message "You have no favorites yet." and, below it, the how-to line "Open a meteorite and select the star to save it.": two centered `Text`s, padded like the Database screen's no-meteorites message, with no icon. Both wrap at every size.
  3. **loading**: the content has not arrived yet. `ContentLoadingView` (reused, labeled "Loading"), as the meteorite view shows.
  4. **load failed** (3a): `ContentErrorView` with "Your favorites could not be loaded." Try again calls `getAll()` again (3a2).

  **Try again, in 2b and 3a.** While a retry is running, another Try again does nothing, so a double tap starts one read. If the retry fails again, the screen sends its message again with `SemanticsService.sendAnnouncement`, so a screen reader user hears that it failed. Otherwise nothing on screen would change.
  5. **the list** (step 4): the loaded records whose `monnigNumber` `Favorites.contains`, in the order `getAll()` returns them. If that leaves nothing (every saved number left out, 3b), the screen shows state 2's message.

  States 1 and 2 come from `Favorites` alone, so they never wait on content.
  - **Loading content.** `initState` calls `getAll()` once, whatever the favorites, so the content is ready if a favorite is saved elsewhere while the screen is open. Try again calls it again. The repository caches the list (§8.2.8), so in practice it arrives at once. The loaded list and its load state live in the screen's `State` (`KD-state-provider`). The narrowed list is computed in `build` from `context.watch<Favorites>()` and is never stored, so it can never disagree with the star in a meteorite view.
  - **3a in release 1.0.** The repository keeps only a whole successful load, so the details are either all in memory or none are. "Show those the app already has" is the full list or the error view (Key decisions).
  - **3b.** A saved number with no record is left out with no placeholder and **stays stored**, so it shows again if the record returns. In 1.0 no record is hidden, so this happens only after a release's content drops a record.
  - **Rows.** `MeteoriteListItem(meteorite, trailing: the remove star)`. Selecting the row opens the meteorite view, unchanged (step 5). Back returns to the list at the same place (the route stays), without the meteorite if the visitor un-starred it there.
  - **The remove star (5a).** A standard `IconButton` (48 dp tap target) with `Icons.star`, filled because every row is a favorite. It sets no color of its own and takes the theme's default icon color in a list row, as the row's chevron does today, so every visual preference applies to it (§8.2.4, `FR-PREF-apply-everywhere`). It has **no tooltip**, as in the view. Its semantics label is "Remove ⟨name⟩ from favorites", a new l10n string with a placeholder, because a list of stars labeled only "Remove favorite" would not say which one; the name goes through `NotIndicated`. Two saved specimens with one name (`OI-56`) read alike, as their rows already do. It has no bulge, because the row leaves.
  - **Removing (5a1, 5a2, 5a4).** Before awaiting, the screen takes the `ScaffoldMessenger`, `View`, `Directionality`, l10n and `Favorites` (`context.read`), as `FavoriteStar` does. It then calls `Favorites.toggle(monnigNumber)`. Every visible row is in the set, because the list is built from it, so the toggle removes.
    - `removed`: `notifyListeners` has already taken the row away (5a1). Screen-reader focus is left to Flutter, which moves it off the removed row; the snack bar is what is spoken. The screen calls `hideCurrentSnackBar()` (so an older message, including another removal's Undo, gives way) and shows "Removed from favorites" (`favoriteRemoved`, reused) with an **Undo** action (5a2). The snack bar is read as a live region and **is** the spoken message: there is no separate `sendAnnouncement`, which a screen reader would speak twice. Removing the last favorite shows state 2.
    - `failed`: the snack bar "The favorite could not be removed." (`favoriteRemoveFailed`, reused) with no action, and the row stays with its filled star (5a4). No exception text is shown (§8.2.1).
    - `ignored`: nothing.
  - **Undo (5a3).** The action's closure holds the `monnigNumber`, the `Favorites`, the messenger, the `View`, the `Directionality` and l10n taken above, so it works, and speaks, even if the visitor has left the screen: the visitor asked for it. If the number is already saved again (from a view), it does nothing, so Undo can never *remove* a favorite. Otherwise it calls `toggle`. On `added`, the row returns in its place in the order, and the app announces "Saved to favorites" (`favoriteSaved`, reused) with `SemanticsService.sendAnnouncement`, because the snack bar has closed. On `failed`, it shows "The favorite could not be saved." (`favoriteSaveFailed`, reused). On `ignored` (another save was running), nothing happens. Only the latest removal can be undone, because each removal replaces the snack bar.
  - **Where the snack bar shows, and for how long.** `HomeShell`'s outer scaffold, above the tab bar, as for the star (\*a there). In the Flutter in use (3.47), a snack bar with an action stays open by default (`persist`), whether or not a screen reader is on. So the Undo snack bar sets `persist` and `showCloseIcon` to `MediaQuery.accessibleNavigationOf(context)`. With a screen reader on, it stays until Undo, its close control or the next message, so Undo can always be reached. Otherwise it closes itself after the default duration (4 s), like the star's messages, and never sits over the tab bar indefinitely. The failure snack bars have no action and close themselves.
- [`app/lib/collection/screens/meteorite_list_item.dart`](../../app/lib/collection/screens/meteorite_list_item.dart) (changed): an optional `trailing` widget. When it is given, it replaces the chevron and sits **outside** the row's merged semantics node, so the row is still one node labeled with the name (opening the meteorite), and the trailing control is a separate node with its own label. Without `trailing`, the row is exactly as today, so browse, search and filter do not change.
- [`app/lib/collection/favorites.dart`](../../app/lib/collection/favorites.dart) (changed):
  - `bool get isEmpty`: whether the in-memory set is empty.
  - `bool get isUnreadable`: whether the last read failed. Both are read in `build` under `watch`.
  - **One busy flag for `load()` and `toggle`.** A `load()` while a toggle is saving returns at once and reads nothing, because that toggle reads and writes the list itself. A `toggle` while a `load()` is reading returns `ignored`, like a second tap. So Try again (2b2) and a star on another tab can never overwrite each other's list. The launch `load()` in `main.dart` runs before any star exists, so it is never refused.
  - `toggle` is reused unchanged: its API contract row already allowed View favorites to call it.
- [`app/lib/collection/screens/database_screen.dart`](../../app/lib/collection/screens/database_screen.dart): **unchanged**. Its Favorites `NavTile` already pushes `FavoritesScreen` (Trigger).
- l10n, `app_en.arb` and `app_es.arb` (changed, for view favorites): "You have no favorites yet.", "Open a meteorite and select the star to save it.", "Your favorites could not be read.", "Your favorites could not be loaded.", "Remove {name} from favorites", and "Undo". It reuses `favoritesTitle`, `favoriteRemoved`, `favoriteSaved`, `favoriteRemoveFailed` and `favoriteSaveFailed`. The Spanish is drafted for the `OI-9` reviewer.
- Test support: unchanged. The harnesses already accept a `FavoritesStore`, and `InMemoryFavoritesStore` can fail reads and saves. **As built:** the "kept current" test saves a favorite through `Favorites` itself while the screen is open, which is what a star on the Map tab does, rather than driving a view on the Map tab.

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
- **5e:** `FavoriteStar`, drawn under `UC-DAT-save-favorite` below.
- **5f:** the Similar tile.

Coming back from any of them returns to the same view without reloading it, because the view stays on the tab's navigator stack. \*b is the tab switch: the Database tab keeps the view, and `HomeShell` stops any reading. Extensions 2a and 2b cannot happen in release 1.0 (the use case's *Data source* note). From the Spring they are a change inside the repository.

### UC-DAT-search-database: searching the meteorite list

All participants are inside the Visitor App. `MeteoriteSearchField` and `MeteoriteSearch` are described under Components.

```mermaid
sequenceDiagram
    actor V as Visitor
    participant F as MeteoriteSearchField
    participant DS as DatabaseScreen
    participant CR as BundledMeteoriteRepository
    participant MS as MeteoriteSearch
    V->>F: Select the search box (step 1)
    F-->>V: Keyboard; the list stays on screen (step 2)
    V->>F: Type part of a name (step 3)
    F->>F: Restart the 300 ms pause on each change (3a), at most 100 characters (3d)
    F->>DS: onSearch(text) after the pause or the search key (step 4)
    alt text folds to empty: cleared, or only spaces or punctuation (3b, 3c)
        DS-->>V: The list as before the search, with no count (3b1)
    else
        DS->>DS: Next sequence number, loading state (step 4)
        DS->>CR: getAll() (step 4)
        alt load fails (5a)
            CR-->>DS: ContentLoadException
            DS-->>V: "The search could not be completed", try again, text kept (5a1)
            V->>DS: Try again: back to step 4 (5a2)
        else
            CR-->>DS: cached sorted list (step 5)
            DS->>MS: apply(list, text) (step 5)
            MS-->>DS: matches: starts-with first, then contains (step 5, 5c)
            alt a newer search has started (3a1)
                DS->>DS: Drop this result
            else no matches (5b)
                DS-->>V: "No meteorites match your search." (5b1)
            else
                DS-->>V: Count, then rows: name, first image or placeholder (step 6, 6b)
                V->>DS: Scroll: rows built as they come on screen (6a)
                V->>DS: Select a meteorite (step 7)
                DS->>V: Push MeteoriteDetailScreen with that meteorite (step 8)
                V->>DS: Back (8a): same text, results and place, no new search
            end
        end
    end
```

The extensions not drawn:
- **4a** is Spring-only (`KD-firestore`). In release 1.0 there is no network to lose, so nothing is built for it. From the Spring it is a change inside the repository.
- **6c**, and the part of **5b** that names active filters and offers to clear them, are drawn in the `UC-DAT-filter-database` diagram below, because the search text and the filters are one query.
- **\*a** is the tab switch. The Database screen is a tab root that stays mounted, so the search text, the results and the place in the list are kept, as browse \*b keeps the list (use case edited in this pull request). The text is gone when the app closes, because it is never saved.

### UC-DAT-filter-database: filtering the meteorite list

All participants are inside the Visitor App. `FilterPanel`, `MeteoriteFilters` and `MeteoriteSearch` are described under Components.

```mermaid
sequenceDiagram
    actor V as Visitor
    participant DS as DatabaseScreen
    participant FP as FilterPanel
    participant CR as BundledMeteoriteRepository
    participant MF as MeteoriteFilters
    participant MS as MeteoriteSearch
    V->>DS: Select Filter (step 1)
    DS->>FP: Show the bottom sheet with the applied filters (step 2)
    FP->>CR: getAll() (step 2)
    alt load fails (2a)
        CR-->>FP: ContentLoadException
        FP-->>V: Data filters left out, On display only, Clear all and Apply remain, hidden applied filters kept (2a1, 2a2)
    else
        CR-->>FP: cached sorted list
        FP-->>V: Each filter at its applied value or All, and a filter no record has a value for is left out (step 2)
    end
    V->>FP: Change filters, choose From and To years, narrow Group or Country (step 3, 3b), Clear all (3c)
    alt Close, tap outside, or back (4a)
        FP-->>DS: null: applied filters and list unchanged (4a1)
    else Apply (step 4)
        FP-->>DS: new MeteoriteFilters, empty when every filter is at All (4b)
        DS->>DS: Next sequence number, loading state, badge count (step 5)
        DS->>CR: getAll() (step 5)
        alt load fails (6a)
            CR-->>DS: ContentLoadException
            DS-->>V: Could not be loaded, try again, filters kept (6a1, 6a2)
        else
            CR-->>DS: cached sorted list (step 6)
            DS->>MF: apply(list): OR within, AND across, a missing value never matches (step 6, 6c)
            DS->>MS: apply(filtered, search text), only if there is search text (step 6)
            alt a newer query has started
                DS->>DS: Drop this result (search 3a1)
            else no matches (6b)
                DS-->>V: "No meteorites match current filters." with Clear filters (6b1, 6b2)
            else
                DS-->>V: Count, then rows A to Z, or in search order with search text (step 7, 7a)
                V->>DS: Select a meteorite (step 8)
                DS->>V: Push MeteoriteDetailScreen with that meteorite (step 9)
                V->>DS: Back (9a): same filters, list and place, no reload
            end
        end
    end
```

The extensions not drawn:
- **5a** is Spring-only (`KD-firestore`), like search 4a. From the Spring it is a change inside the repository.
- **3a** was removed from the use case (v2.11): the years are chosen from lists.
- **\*a** is the tab switch. The Database screen stays mounted, so the applied filters are kept, and an open sheet stays open with its unapplied changes. There is no screen to close: On Display is a filter on this screen (use cases v2.12).
- **Search 6c and the filter part of search 5b** are this diagram: changing filters while search text is present runs the same query, with the text kept.

### UC-DAT-view-on-display-items: narrowing the list to meteorites on display

All participants are inside the Visitor App. There is no On Display screen: the tile is on `DatabaseScreen`, and from step 2 on this is the filter query above.

```mermaid
sequenceDiagram
    actor V as Visitor
    participant DS as DatabaseScreen
    participant CR as BundledMeteoriteRepository
    participant MF as MeteoriteFilters
    participant MS as MeteoriteSearch
    V->>DS: Select the On Display tile (step 1)
    DS->>DS: Applied filters with onDisplayOnly on, other filters and search text kept; tile selected, badge, next sequence number, loading state (step 2)
    DS->>CR: getAll() (step 2)
    alt load fails (3a)
        CR-->>DS: ContentLoadException
        DS-->>V: Could not be loaded, try again, tile still on (3a1, as filter 6a)
    else
        CR-->>DS: cached sorted list (step 3)
        DS->>MF: apply(list): onDisplay records that match the other filters (step 3)
        DS->>MS: apply(filtered, search text), only if there is search text (step 3)
        alt a newer query has started
            DS->>DS: Drop this result (search 3a1)
        else nothing matches (3b)
            DS-->>V: "No meteorites match current filters." with Clear filters (3b1, as filter 6b)
        else
            DS-->>V: Count, then rows A to Z, or in search order with search text (step 4)
            V->>DS: Scroll: rows built as they come on screen (step 5)
            V->>DS: Select a meteorite (step 6)
            DS->>V: Push MeteoriteDetailScreen with that meteorite (step 7)
            V->>DS: Back (7a): same filters, list and place, no reload
        end
    end
```

The extensions not drawn:
- **1a** is the same diagram with `onDisplayOnly` turned off and the tile deselected.
- **2a** is Spring-only (`KD-firestore`), as filter 5a.
- **3c** and **4a** are the browse rows: the same repository and `MeteoriteListItem`.
- **5a** and **5b** are the search and filter diagrams. The panel's switch shows the applied value, so it is on (5b1).
- **7b** needs nothing built. `getByMonnigNumber` never looks at `onDisplay`, so the view opens the record either way, and in release 1.0 the bundled content cannot change while the app runs.
- **\*a** is the tab switch, which keeps everything, as filter \*a does.

### UC-DAT-save-favorite: saving and removing a favorite

All participants are inside the Visitor App. `Store` is the Favorites Store (architecture §5.1). The star exists only once the view's details are showing (PRE-1, view step 4).

```mermaid
sequenceDiagram
    actor V as Visitor
    participant S as FavoriteStar (in MeteoriteDetailScreen)
    participant F as Favorites
    participant P as SharedPreferencesFavoritesStore
    V->>S: Select Save favorite (step 1)
    S->>F: toggle(monnigNumber) (step 1)
    F->>F: Is monnigNumber in the in-memory set? (step 2, 2a)
    alt not in the set (step 2)
        F->>P: save(list with monnigNumber added) (step 3)
    else already in the set (2a)
        F->>P: save(list without monnigNumber) (2a1)
    end
    alt the save succeeds
        P-->>F: done
        F->>F: Change the set, notifyListeners (step 3, 2a1)
        F-->>S: added, or removed
        S-->>V: Filled star and "Saved to favorites" (step 4), or outlined star and "Removed from favorites" (2a2)
    else the save throws (*a)
        P-->>F: error
        F-->>S: failed: set and device list unchanged (*a2)
        S-->>V: SnackBar at the bottom, star unchanged (*a1)
    end
    Note over V,S: The view stays where it was (step 5, *a3)
```

Not drawn:
- **\*a, the list cannot be read.** If `load()` failed at launch, `toggle` first reads again. If that read fails too, it returns `failed` before any save, and the screen does as in the `failed` branch above. If it succeeds, the read list replaces the set, and the tap is a save: a number already in the list stays and returns `added` with no write.
- **\*b** has no interaction: nothing above uses the network.

### UC-DAT-view-favorites: viewing and removing favorites

All participants are inside the Visitor App. `Store` is the Favorites Store (architecture §5.1). `getAll()` starts when the screen opens, but states 2b and 2a never wait for it.

```mermaid
sequenceDiagram
    actor V as Visitor
    participant DS as DatabaseScreen
    participant FS as FavoritesScreen
    participant F as Favorites
    participant CR as BundledMeteoriteRepository
    participant P as SharedPreferencesFavoritesStore
    V->>DS: Select the Favorites tile (step 1)
    DS->>FS: Push on the Database tab's navigator (step 1)
    FS->>CR: getAll() (step 3)
    FS->>F: isUnreadable, isEmpty (step 2, in memory)
    alt unreadable (2b)
        FS-->>V: "Your favorites could not be read." with Try again (2b1)
        V->>FS: Try again (2b2)
        FS->>F: load(), then step 2 again
    else no favorites (2a)
        FS-->>V: "You have no favorites yet." and how to save one (2a1)
    else has favorites
        alt getAll() fails (3a)
            CR-->>FS: ContentLoadException
            FS-->>V: "Your favorites could not be loaded." with Try again (3a1), back to step 3 (3a2)
        else
            CR-->>FS: cached sorted list (step 3)
            FS->>F: contains(monnigNumber) for each record; the rest are left out (3b)
            FS-->>V: Rows: name or [NOT INDICATED], first photo or placeholder, filled star (step 4)
            V->>FS: Select a row (step 5)
            FS->>V: Push MeteoriteDetailScreen (UC-DAT-view-meteorite)
            V->>FS: Select a row's star (5a)
            FS->>F: toggle(monnigNumber) (5a1)
            F->>P: save(list without it) (5a1)
            alt the save succeeds
                F-->>FS: removed, after notifyListeners took the row away (5a1)
                FS-->>V: Snack bar "Removed from favorites" with Undo (5a2)
                opt Undo (5a3)
                    FS->>F: toggle(monnigNumber), only if not saved again meanwhile
                    F->>P: save(list with it)
                    F-->>FS: added; the row returns in its place
                    FS-->>V: Announce "Saved to favorites"
                end
            else the save throws (5a4)
                F-->>FS: failed
                FS-->>V: Snack bar "The favorite could not be removed."; the row stays
            end
        end
    end
```

Not drawn:
- **Every saved number left out (3b)** shows 2a's message.
- **A favorite saved or removed elsewhere** while the screen is open, for example in a view on the Map tab, changes the list at once, because the screen watches `Favorites`.
- **Undo failing** shows "The favorite could not be saved."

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
| `MeteoriteSearch.apply(meteorites, text)` (search) | Collection screens, in the app | The list to search (from `getAll()`; later, a filtered or on-display list) and the box's text as typed | `null` when the text folds to empty (no search). Otherwise the meteorites whose folded name contains the folded text, those that start with it first, each group in `Meteorite.compareForList` order. An empty list is 5b | Never throws. 5c: a record with no name never matches; unreadable records were already left out by the repository |
| `MeteoriteRepository.getAll()` (search reuses it) | `DatabaseScreen`, for each search | None | The cached sorted list (§8.2.8). It is search's "request to the catalog" (steps 4–5) | 5a: throws `ContentLoadException`, and try again calls it again. "Only part of the results" is a failed load, as in view 3a |
| `MeteoriteRepository.search(query)` (search) | Nobody | n/a | **Removed** from the interface and the fake | n/a |
| `MeteoriteRepository.getAll()` (filter reuses it) | `FilterPanel` when it opens; `DatabaseScreen` for each query | None | The cached sorted list (§8.2.8). It is filter's request for the choices (step 2) and for the matches (steps 5–6) | In the panel, 2a: throws `ContentLoadException`, and the data filters are left out without a message; reopening the panel calls it again. On the screen, 6a: throws `ContentLoadException`, shown with `ContentErrorView`, with the filters kept. "Only part of the results" is a failed load, as in view 3a |
| `FilterOptions.from(meteorites)` (filter) | `FilterPanel` | The loaded list | The distinct stored values of class, group, composition and country (exact strings), and the distinct years in order. A filter no record has a value for has no choices, and the panel leaves it out | Never throws. A record with no year, or an unreadable one, adds no year |
| `MeteoriteFilters.apply(meteorites)` (filter) | `DatabaseScreen` | The loaded list | The matching records in the input order. Empty filters return the list as it is (4b) | Never throws. 6c: a record with no value for a filter that is set does not match it |
| `FilterPanel` (filter) | `DatabaseScreen` only | The applied filters | On Apply, a new `MeteoriteFilters`, with a full year range given as `null` | 4a: `null` on Close, a tap outside the sheet, or back |
| `dart run tool/import_meteorites.dart` (filter adds a rule) | The maintainer, before each release | Unchanged | Unchanged. `country` is still written as stored, as the view rows say (`OI-62`) | Leaves out, and prints, a `dateFound` whose year is later than the year the import runs, and keeps the record. So no year in the content is in the future, and the app never reads the clock (filter step 2, §8.2.2) |
| On Display tile (on display) | The visitor, on `DatabaseScreen` | None. It flips `onDisplayOnly` in the applied `MeteoriteFilters`, keeping the rest | The filter query's result: the `onDisplay` records that match the other filters and the search text, under the count line, with the tile selected and On display only counted in the badge | 3a: `ContentLoadException` from `getAll()`, shown as filter 6a, with the tile still on. 3b: an empty result, shown as filter 6b with Clear filters (`FR-DATA-no-results`) |
| `MeteoriteRepository.getOnDisplay()` (on display, as built) | Not the Database screen. Only the Tour's `DisplayContents` (`UC-TOUR-view-exhibit`, [tour.md](tour.md)) | Nothing | **Kept**, unchanged: every on-display record | `ContentLoadException`, as `getAll()` |
| `dart run tool/import_meteorites.dart` (on display reads it) | The maintainer, before each release | Unchanged | Unchanged: `onDisplay` is `true` only where `ON_DISPLAY` is exactly `Yes` (137 records today) | Every other value is `false` and is not printed. Today that covers 2 `Yes - Admissions Office`, 1 `Some` and 1 blank besides `No`, which the developer will fix at the source (Open questions) |
| `Favorites.load()` (save favorite) | `main.dart`, once per launch, before `runApp` | None | The stored `monnigNumber`s as a set; nothing stored is an empty set | Bad stored content (not a list, non-strings, duplicates) is cleaned by the store and never throws (§8.2.5). A failed read marks the list unreadable and gives an empty set; it never throws to `main.dart` |
| `Favorites.toggle(monnigNumber)` (save favorite) | `FavoriteStar` only, in this use case. The meteorite view is the only place a favorite is saved (the use case's *Description*). Later, `UC-DAT-view-favorites` 5a may call it to remove; its own design decides | A `monnigNumber` exactly as the repository returned it: the specimen number such as `M398.1` (`OI-56`), as `getByMonnigNumber` requires | `added` (step 3) or `removed` (2a1), after the whole list is saved; listeners are then notified (POST-1, POST-2) | \*a: `failed` when the save throws, or when the list is unreadable and a second read throws too. The set, the device list and the star are unchanged (\*a2), except that a successful re-read replaces the set with the true list. `ignored`: another toggle is saving. After an unreadable launch, a toggle whose re-read finds the number already saved returns `added` with no save |
| `FavoritesStore.save(monnigNumbers)` (save favorite) | `Favorites` only | The whole list, in the order saved, each number once. No limit on its length (the use case's *Associated Information*) | Stored, replacing the previous list | Throws on a failed write (\*a). Its exception text never reaches the screen (§8.2.1) |
| `shared_preferences` key `favorites` (save favorite) | `SharedPreferencesFavoritesStore` only. Never `SharedPreferencesStore`, so no preferences save or reset writes it | n/a | One string, a JSON array of `monnigNumber` strings. Nothing else is stored: no name, no time, nothing about the visitor (`DI-no-personal-data`) | n/a |
| `Favorites.isEmpty`, `Favorites.isUnreadable` (view favorites) | `FavoritesScreen` | None | Whether the in-memory set is empty, and whether the last read failed (step 2, in memory) | 2b: `isUnreadable` is true; the set is then empty too, and the screen must not show 2a |
| `Favorites.load()` (view favorites reuses it) | `main.dart` once at launch; `FavoritesScreen`'s Try again (2b2) | None | The set replaced by the stored list, `isUnreadable` false, listeners notified | Never throws. A failed read leaves `isUnreadable` true and the set empty (2b again). While a toggle is saving, it returns at once and reads nothing; while it reads, a `toggle` returns `ignored` |
| `Favorites.toggle(monnigNumber)` (view favorites 5a) | `FavoriteStar`; `FavoritesScreen`'s row star (remove) and Undo (re-add, only when `contains` is false) | A `monnigNumber` from a listed record, as the repository returned it (`OI-56`) | `removed` (5a1) for the row star, `added` (5a3) for Undo, after the whole list is saved | `failed`: nothing changes, and a snack bar with no exception text (5a4, or a failed Undo). `ignored`: nothing |
| `MeteoriteRepository.getAll()` (view favorites reuses it) | `FavoritesScreen`, once when it opens and on Try again | None | The cached sorted list (§8.2.8). The screen keeps the records whose `monnigNumber` is saved (step 3), in this order (step 4) | 3a: throws `ContentLoadException`, shown with `ContentErrorView`, and Try again calls it again. A saved number with no record is left out, never an error (3b) |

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

**Read the written dates in the app until the import exists (view, as built, developer decision 2026-12-07).** The import was not built, and `meteorites.json` may not be changed before the demo (`CLAUDE.md`), so it holds 657 values that are not a bare year. Under the decision above, 11 of the 26 meteorites on display would show a known date as missing, against `FR-DATA-missing-field`. `FoundDate` therefore reads the same written forms the import was to read, only when a view is shown, and the data is unchanged. 114 values stay missing: 68 `Unknown`, and two-year, vague or misspelled dates. Rejected: showing the text as stored, which puts English and a time of day in the Spanish view. Once the import normalizes dates, this reading can be removed.

**"Only part of the record" (view 3a) means a failed load.** With bundled content, a record either parses, and its empty fields are 3c, or the file fails and the load is 3a. Rejected: a per-record completeness check, because no requirement says which fields make a record complete, and 3c already covers missing fields.

**`ListenButton` stops reading when another screen opens over the view (view, as built).** This covers the full-screen photo, the 3D model and Similar. The first design had the view call `SpeechService.stop()` before each push. Since then, `ListenButton` stops its own `ReadingSession` when its route is covered. Rejected: keeping the view's call, because a `ReadingSession` treats a stop it did not ask for as an engine failure, and the visitor would come back to "Reading could not continue." The cost is that the full-screen photo is pushed on the tab's navigator, so the tab bar stays visible below it, as on every other screen.

**Stop reading on a tab switch in `HomeShell` (view \*b).** Rejected: relying on `ListenButton.dispose`, which never runs on a tab switch because the `IndexedStack` keeps every tab's screens mounted.

**Search in memory, in the Collection component, not in the repository (search).** The screen calls `getAll()` and narrows the list with `MeteoriteSearch`. Rejected: a repository `search(query)`, which the scaffold has. No content source can run this match itself. Firestore has no substring or accent-insensitive query, and `KD-firestore` reads each collection once per launch anyway, so every repository would load the whole list and filter it in Dart. A search method would also leave filter (`UC-DAT-filter-database`) to combine two lists, where two functions over one list combine directly.

**Drop stale results by sequence number (search 3a1).** Each search takes the next number, and only a result whose number is still the latest is shown. Rejected: cancelling the earlier request. A Dart `Future` cannot be cancelled, and `CancelableOperation` adds a package for the same effect.

**A 300 ms pause, kept in the search field (search).** The use case leaves the length to the design. Rejected: searching on every keystroke, which the use case does not ask for, and which would cost a request per character once a request costs something. 300 ms is short enough that results appear to follow typing.

**Ignore every character that is not a letter or digit (search).** The use case said spaces and hyphens. The real names include `St. Louis`, `Roosevelt Co. 102`, `Talbachat n'ait Isfoul` and 284 names with parentheses, which a visitor would not type. The use case's *What matches* note and 3c were edited to match (this pull request).

**Fold accents with a hand-written table (search).** Rejected: adding a package such as `diacritic`. Today's names have no accented letters at all, and a letter missing from the table only means that one name is not found by its unaccented spelling.

**Filter in memory, as one query with search (filter).** The screen narrows the cached list with `MeteoriteFilters`, then with `MeteoriteSearch`. Rejected: a repository `filter(...)` method. It fails for the same reasons as search: Firestore cannot run OR-within, AND-across matching with search's folding in one query, and `KD-firestore` reads the whole collection once anyway. Two pure functions over one list also combine without merging two result lists.

**Class and group use the catalog's own terms (filter).** The use case listed Iron, Stone and Stony-iron, and Chondrite, Primitive achondrite and Achondrite. The data holds neither list, and SRS §7.2 (v0.6) already says so (`OI-56`). Rejected: deriving Iron, Stone and Stony-iron in the import (Stony-iron from the Pallasite and Mesosiderite groups), which is a scientific mapping nobody at the gallery has confirmed. The use case and the glossary were edited to match (this pull request), and whether visitors also want the gallery's Iron, Stone and Stony-iron grouping is `OI-63`.

**The choices come from the loaded list when the panel opens (filter).** Rejected: a list of values kept in the app, which the use case's *Values come from the data* note rules out. Also rejected: a separate "values" request, which would be a second load that 2a would have to cover on its own. With one load, 2a is simply that load failing.

**A year range at the catalog's full extent means "All" (filter).** So records with no year (about 70 today) stay in the list until the visitor narrows the range. 6c1 says a record without the value "still appears when that filter is at All". Rejected: a separate "Any year" switch, which the use case does not have.

**A modal bottom sheet, with its drag turned off (filter).** The use case leaves the panel's form to the design, and the developer chose a bottom sheet. Its drag-to-close gesture would compete with the lists' scrolling, so the sheet closes only by Close, a tap outside it, or back (4a). Rejected: the scaffold's full-screen route. See Open questions for the risk at large text sizes.

**Years chosen from two lists, not a slider with typed years (filter, questions test).** Each list holds only the catalog's years and is limited by the other, so a bad range cannot be entered and needs no message (the use case's 3a is removed, v2.11). Rejected: a `RangeSlider` kept in step with two typed boxes, which needed rules for empty and half-typed years, a message, and a disabled Apply.

**A silent 2a (filter, questions test).** When the choices cannot be loaded, the data filters have no choices and are left out, like any filter with no values. Rejected: showing them as unavailable with Try again, which added a state and a control for a failure that bundled content almost never has. Reopening the panel retries.

**With any filter applied, the no-matches message is the filters' message (filter).** It comes with Clear filters, which is what search 5b1 asks for when filters are active, in `FR-DATA-no-results`'s own words. Rejected: showing the search message and the filter message together.

**Search order wins when there is search text (filter).** Rejected: always A to Z, which would bury names that start with the text under names that only contain it, against search's *Sort order* note. Filter step 7 was edited to say so (this pull request).

**Composition is left out of the panel, not shown as unavailable (filter).** No record has a composition (`OI-56`), and the use case's Assumptions say to leave such a filter out. Rejected: an empty Composition filter, which would be a control that does nothing. It appears without a code change once the data holds compositions.

**On Display is a filter shortcut, not its own screen (on display, developer decision).** The tile turns on the ordinary, unlocked On display only filter on the Database screen. Rejected: the use case's pushed On Display screen with the switch fixed on. That needed a second copy of the search and filter state (or a shared query widget extracted from `DatabaseScreen`), a locked-switch mode in `FilterPanel`, the "closing the screen clears everything" rules in search and filter \*a, and a 3b link back to a screen one tap away. The use case also said "on the Home screen", but the Home screen is the tab bar, which has no On Display entry. The use case, and search and filter PRE-1 and \*a, were edited to match (use cases v2.12).

**The tile is a toggle that shows its state (on display).** Rejected: a button that only turns the filter on. Then, at the top of the list, the only sign that the list is narrowed would be the badge, where the use case's step 2 wants the visitor to see it, and turning it off would take the panel. The toggle is 1a. A `SwitchListTile` rather than a selectable list tile, because its toggled semantics speak "on" and "off", where a selected tile says nothing when off.

**On display only counts in the badge like any other filter (on display).** It is an applied filter like the rest (filter POST-1), and Clear filters clears it. Rejected: leaving it out of the count, which would make a narrowed list look unfiltered.

**Remove `getOnDisplay()` (on display).** The same reasons as removing `search()`: one in-memory query path, and `KD-firestore` reads the whole collection once anyway. Keeping it would leave a second way to get the on-display list that ignores the search and the other filters.

> **As built: `getOnDisplay()` is kept (developer decision, 2026-12-08).** After this design merged, the Tour design ([tour.md](tour.md), API contract) reused `getOnDisplay()` for `UC-TOUR-view-exhibit`, and `DisplayContents` calls it. The reason above is about the Database screen, which never calls it: the tile goes through the filter query. Removing it would have changed the Tour's code for no gain to this use case. Rejected: a refactor commit that moves `DisplayContents` to `getAll()`.

**Favorites have their own key, store and notifier, not a field of `VisitorPreferences` (save favorite).** Rejected: adding `favorites` to the preferences record. That record is written whole, and only when Settings is confirmed or reset (§8.2.8, `Preferences.reset`). A favorite saved after Settings was opened would be overwritten by the draft's confirm, and a reset would have to carry favorites through by hand, so one slip breaks reset POST-3 (`OI-41`). It would also mean a write outside Settings confirm, against §8.2.8. The developer chose to draw it as its own container, the Favorites Store (architecture §5.1), because it changes on every tap, not on Settings confirm.

**Save, then change the set (save favorite).** Rejected: change the star at once and put it back if the save fails. \*a2 says the control keeps its previous state, so it must never flip and flip back, and a screen reader would announce a save that did not happen. It is the rule `Preferences.reset` already follows ([pref.md](pref.md), Key decisions). A `shared_preferences` write takes milliseconds, so the visitor sees no delay.

**Never overwrite a list that could not be read (save favorite).** If the read at launch fails, the first toggle reads again, and if that fails it reports \*a without saving. Rejected: treating an unreadable list as empty. The first star tap would then save a one-item list over every favorite the visitor had. Bad *content* is different: it is cleaned and kept (§8.2.5), because there is nothing more to recover from it. **After a successful re-read, the toggle acts on the visitor's action, not on the stored state.** Every star showed "Save favorite", so a tap is a save: if the meteorite turns out to be saved already, it stays saved and the star fills. Rejected: applying step 2 to the re-read list, which would *remove* a favorite the visitor asked to save. Also rejected: refreshing the star and saving nothing, which leaves the visitor's tap with no result. **Accepted risk:** until a tap re-reads the list, saved favorites show outlined. A failed read of `shared_preferences` means damaged storage, not a passing state, so reading again on every view would rarely help.

**The check is in memory (save favorite, step 2).** The set is loaded once per launch, as content is (§8.2.8). Rejected: reading the device each time a view opens or the star is selected. The 2026-11-13 minutes raised that cost, and the shared notifier also keeps two open views of the same meteorite in step.

**The label is the action, and the result is a separate announcement (save favorite).** The star's label is "Save favorite" or "Remove favorite", as the use case's *Control* note says, and after a change the app announces "Saved to favorites" or "Removed from favorites" (step 4, 2a2). Rejected: relying on the label change alone, because a screen reader does not read a focused control's new label unprompted, so the visitor would hear nothing. Rejected: a tooltip, which shows text on screen on a long press.

**The star exists only while the details are showing (save favorite, PRE-1).** Rejected: the disabled star the view had until now, which was a control that does nothing. While loading, after view 3a and in view 3b, there is no star. A favorite whose meteorite is no longer available is removed from View favorites (its 5a), not from this view.

**A short bulge confirms a change (save favorite, developer's request).** The shape change alone was easy to miss, so a 300 ms bulge on the star confirms the tap without any text (the use case's *Control* note). It is skipped under reduced motion, because a motion that only decorates must not be forced on a visitor who turned animations off (`USE-accessibility-standard`, `OI-3`). Rejected: a bulge on every tap, which would show a failed save as if it had worked (\*a2).

**The \*a message is a snack bar (save favorite).** It appears at the bottom and is read by screen readers as a live region. The star is in the app bar, so the message never covers it (\*a1). Rejected: a dialog, which covers the screen and needs dismissing for a rare failure.

**Narrow `getAll()` by the favorites, rather than call `getByMonnigNumber` once per favorite (view favorites).** One cached read gives the rows in the database list's order with no sort of its own, and 3b falls out because a number with no record matches nothing. With `KD-firestore` it is still one read per launch. Rejected: one lookup per favorite, which needs its own ordering and a state for "some lookups failed".

**The database list's order, not the order saved (view favorites, developer's decision).** It matches every other list in the app (`compareForList`). Rejected: most recently saved first. Step 4 was edited to say so (use cases v2.20).

**Step 2 reads memory, not the device (view favorites).** The same rule as Save favorite's step 2: the set is loaded once per launch and kept current by every toggle. Rejected: reading the store each time the screen opens.

**A failed read is an error with Try again, never "no favorites" (view favorites 2b, developer's decision).** After a failed read at launch the set is empty, and showing 2a would tell a visitor who has favorites that they have none. Rejected: showing 2a. The use case gained 2b (use cases v2.20).

**3a is all or nothing in release 1.0 (view favorites).** Bundled content either loaded this launch or did not, so the favorites whose details "the app already has" are all of them or none. Rejected: a per-favorite cache of names and pictures, which nothing in 1.0 could fill and which the use case's *Associated Information* rules out (nothing but the `monnigNumber` is stored).

**Remove with a filled star and offer Undo (view favorites 5a, developer's decision).** The star keeps the view's meaning (filled is saved, selecting it removes), and §8.2.8's "written each time the visitor selects the star" stays true. Undo guards against a slip, because the row leaves the list at once and the meteorite may be hard to find again among 3,000. Rejected: no Undo, for that reason; swipe to remove, which competes with scrolling and still needs a non-gesture control; and a confirmation dialog, which costs a step every time. 5a was edited to add Undo and a failed save (use cases v2.20).

**The snack bar is the only spoken message on removal (view favorites).** It is a live region, so a screen reader reads it. Rejected: also calling `sendAnnouncement`, which would be spoken twice. Undo's result is announced, because by then the snack bar has closed.

**The screen handles removal, not `FavoriteStar` (view favorites).** `FavoriteStar` says nothing when its widget is gone by the time `toggle` returns, which is right in a closed view. In this list a successful removal takes the row, and the star with it, away before `toggle` returns, so the visitor would hear nothing. The screen stays mounted. Rejected: changing `FavoriteStar`'s rule, which would make a closed view speak.

**The row star names the meteorite (view favorites).** "Remove ⟨name⟩ from favorites", where the view's star says "Remove favorite" (the save use case's *Control* note), because in a list the label must say which row. Rejected: the bare label, which reads the same on every row.

## Data model

No change to the domain model ([SRS §7.2](../requirements/software-requirements-specification.md)). The area adds one bundled content file, `app/assets/content/meteorites.json`, holding a subset of the **Sample** fields (`monnigNumber`, `meteoriteName`, `onDisplay`). `images` is empty for every record in release 1.0 until the photos exist and their ownership is settled (`OI-54`). The list therefore shows the placeholder everywhere for now.

`UC-DAT-view-meteorite` adds the detail fields to the same file (`class`, `group`, `country`, `locationFound`, `dateFound`, `fall`, `description`), still with no change to the domain model. `composition` has no source column, so it shows as missing for every meteorite until `OI-56` names one. Descriptions exist in English only, for 25 meteorites (26 in the source, one unmatched), so most views show the description as missing, and Spanish shows the English marked as not translated (4d). With `images` empty, every view shows the placeholder hero and no gallery (4a) until photos exist. The gallery is built and tested now, with fakes. **As built:** the demo file names one photo for each of 108 records, so those views show a hero with no controls (5a). `NWA 5000` names `nwa_5000.png`, which is not in `assets/images/`, so it shows the placeholder (4c).

`UC-DAT-search-database` changes nothing in the file or the model. It matches only `meteoriteName`, and the search text is never stored (`DI-no-personal-data`).

`UC-DAT-filter-database` changes neither the model nor the file's fields. It reads `class`, `group`, `composition`, `country`, `dateFound` and `onDisplay`, which the browse and view rows already write. The import gains one rule: a future `dateFound` is left out. The applied filters are held only in memory, while the app is open.

`UC-DAT-view-on-display-items` changes nothing in the model, the file or the import. It reads `onDisplay`, which the browse rows already write from `ON_DISPLAY` (exactly `Yes`, with no trimming or case folding; today's data has no value that differs only by those), and its on or off state is the applied filters' `onDisplayOnly`, held in memory like the rest. `Meteorite.fromJson` keeps its rule for `onDisplay`: only a JSON `true` is on display, and anything else, missing or wrongly typed, is `false`, without throwing (SRS §7.2's default, `ROB-no-crash-on-bad-data`). The import always writes a boolean, so this matters only from the Spring. `BR-permanent-exhibit` (what is on display changes rarely) puts no behavior on the app. It is why reading `onDisplay` once per launch, and in 1.0 once per release, is current enough.

`UC-DAT-save-favorite` changes nothing in the catalog, the content file or the import (POST-4, `FR-CONTENT-visitor-read-only`). It adds one device-only record in the new Favorites Store: `favorites`, a list of `monnigNumber`s, each once, with no limit, as the use case's *Associated Information* defines. It is never sent off the device (`DI-no-personal-data`). It is kept across launches (POST-3), and it is cleared only by uninstalling the app or a "new visitor" reset (`DI-preferences-on-device`, `FR-PREF-reset-for-new-visitor`). That reset is not built (`OI-7`), so `FavoritesStore` has no `clear()` yet. The ordinary reset never touches it (`OI-41`). A favorite names one record, a specimen such as `M398.1` (`OI-56`).

`UC-DAT-view-favorites` changes nothing in the catalog, the content file, the import or the Favorites Store. It reads `favorites` (above) and each record's `meteoriteName` and `images` from the cached list, as the use case's *Associated Information* says. Undo holds the removed `monnigNumber` in memory only, until the snack bar's closure is dropped.

## Reuse & cross-cutting

- **Error handling (§8.2.1):** `ContentLoadException` and `ContentErrorView` are its first instance, and `NotIndicated` its missing-field formatter.
- **API conventions (§8.2.3):** the content file's field names; the import is the only place old column names appear.
- **Code conventions (§8.2.4):** every string from l10n (the existing `notIndicated` and `noResults` keys, plus new keys for the load-failure message, try again, and no meteorites). Search does **not** reuse `noResults`. It has its own keys for "No meteorites match your search." and "The search could not be completed" (`FR-DATA-no-results`, search 5a1). Colors and the placeholder icon come from the theme. Every row and control has a semantics label.
- **Validation (§8.2.5):** the import rejects; the app parses without throwing (`Meteorite.fromJson`, reused).
- **Persistence (§8.2.8):** load once per launch, held in memory.
- **Testing (§8.2.10):** widget tests pass fakes to `MonnigApp`, as [`app/test/app_test.dart`](../../app/test/app_test.dart) already does.
- **Save favorite:** reuses `shared_preferences` (no new dependency), `KD-state-provider`'s `ChangeNotifier` pattern from `Preferences`, `SemanticsService.sendAnnouncement` as `DatabaseScreen` uses it, and the snack bar that Settings uses for its failures. Error handling (§8.2.1): `toggle` returns a typed result, and no exception text is shown. Validation (§8.2.5): bad stored content never throws. Logging (§8.2.7): `debugPrint` only. Persistence (§8.2.8): the favorites list is written on each toggle, whole, to its own key (architecture §8.2.8, as changed). Testing (§8.2.10): `InMemoryFavoritesStore` is passed to `MonnigApp`.
- **View favorites:** reuses `Favorites` and `toggle`, `getAll()`, `MeteoriteListItem` (with a new `trailing`), `ContentErrorView` (2b and 3a, §8.2.1), `NotIndicated` (names), the snack bar pattern and l10n strings from Save favorite, and `SemanticsService.sendAnnouncement` (Undo). Error handling (§8.2.1): `toggle`'s typed result, with no exception text shown. Persistence (§8.2.8): unchanged; each star tap and Undo writes the whole list. Testing (§8.2.10): `MonnigApp` with `FakeMeteoriteRepository` and `InMemoryFavoritesStore`.
- **Time (§8.2.2):** `FoundDate` formats a stored date to the precision held, for the selected language. It never reads the clock.
- **Reused:** `HomeShell` (tab navigation and keeping each tab's place), `MeteoriteDetailScreen`, `Meteorite.fromJson` and `descriptionFor`, the `MeteoriteRepository` interface, and from Speech, `ListenButton` and `SpeechService`. Filter reuses `getAll()`, `MeteoriteSearch.fold` (to narrow the choice lists), `CatalogTerms` (class and group labels), `ContentErrorView` (6a) and `compareForList` (step 7).
- **Validation, visitor input (§8.2.5):** the filter panel takes no typed values except the narrowing text, which only narrows a list. Every choice comes from a list of valid values, so there is nothing to reject.

**Accessibility (`USE-screen-reader`, `USE-text-scaling`).** Each row is one semantics node whose label is the meteorite's name, or the missing-field text. The thumbnail is excluded from semantics, because the row's label already names it (use case *Accessibility* note). A row with no name uses the missing-field text as its label, so no row is ever announced as blank. Rows grow with the text size rather than having a fixed height. Names wrap onto as many lines as they need, with no line limit and no ellipsis, so no name is cut off. "The largest size" means the largest `UC-PREF-customize-visual-preferences` size multiplied by the device's own text scale (`applyTextSize` in [`app.dart`](../../app/lib/app/app.dart)). Nothing clamps it.

**Accessibility in the view (view).** Every photo, the placeholder, Previous, Next, Close and the favorite star has a semantics label. A photo with no caption is labeled with the meteorite's name and its position. The "photo n of m" indicator is text, not dots. Every field label and value wraps at any text size, with no line limit. "[NOT INDICATED]" and the "Not translated" marker are words, never a color alone (the use case's *Missing values* note).

**Accessibility in search (search).** The search box and its clear control each have a screen-reader label. Each time a result set replaces the last one, the screen sends a screen-reader announcement of the count (the use case's *Accessibility* note), **even when the count has not changed**. A live region alone would stay silent when the text does not change. The no-matches and search-failed messages are announced the same way. Result rows are `MeteoriteListItem`, with the browse rows' labels. The box and the count wrap at every text size.

**Accessibility in filter (filter).** Every filter control has a screen-reader label made of the filter's name and its current value, for example "Country found, Mexico, Chile" or "Class, All" (the use case's *Accessibility* note; the requirement sets no wording). The Filter button's label carries the active count. The year range is chosen from two lists, so it never needs a drag. The no-matches message is words, announced like search's messages, and a new result set announces its count as search does. The sections between the pinned bars scroll, and every label and value wraps at every text size. The panel meets `USE-screen-reader` and `USE-text-scaling`, and claims no standard until one is named (`BR-accessibility-standard`, `OI-3`).

**Accessibility in save favorite (save favorite).** The star shows its state by shape, filled or outlined, never by color alone (`USE-accessibility-standard`). Its label, "Save favorite" or "Remove favorite", is in semantics only and never shown (`USE-screen-reader`). Each change sends one announcement in the selected language (step 4, 2a2), and a failure's snack bar is read as a live region. The tap target is the `IconButton`'s 48 dp. The star is an icon, so the text size does not change it, and the snack bar's text wraps at every text size.

**Accessibility in view favorites (view favorites).** Each row is one semantics node labeled with the meteorite's name (or the missing-field text), as on every list, and its star is a separate node labeled "Remove ⟨name⟩ from favorites" in the selected language, with no tooltip. A removal is spoken once, by the snack bar, and Undo's result is announced. With a screen reader on, the Undo snack bar stays until dismissed, so Undo can be reached. A failed Try again is announced. The empty and error messages are text that wraps at every size, and rows grow with the text size as on the Database screen.

**Accessibility on display (on display).** The On Display tile is a switch with toggled semantics, so the screen reader says "On Display" and on or off when it is focused. A change made with the tile is announced once, state and result together, in the selected language (on display, Components). The switch itself shows the state, never color alone. The tile's label wraps at every text size, in the existing header layout.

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
| Import | unit | Maps `SPECIMEN__`, `METEORITE_` and `ON_DISPLAY` to their fields. Rejects a record with no number or no name, and every copy of a duplicate number. Writes nothing and exits non-zero on an input that is not an array. **Not built with browse** (the import was not built; see Overview) |
| Full collection | unit | The committed `assets/content/meteorites.json` loads through the real repository without throwing and returns every entry that has a `monnigNumber`. As built: 3,074 of the file's 3,075 entries, the one left out being a Canyon Diablo specimen with no number (3c2) (`SCA-full-collection`) |

Flows of `UC-DAT-view-meteorite` that share a setup are grouped in one row, and every step and extension is named in some row. *Widget* tests open the view through `MonnigApp` or directly, with a fake repository and a fake `SpeechService` (§8.2.10).

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-DAT-view-meteorite main (steps 1–4, 7–8) | widget | Before `getByMonnigNumber` completes, the view shows the passed name and a loading state. Then it shows the name, class, group, composition, country, location found, date found, observed fall and description, and no Monnig #. Back returns to the list at the same scroll offset, and `getAll()` is not called again |
| UC-DAT-view-meteorite 3a, 3b, \*a | widget | A failing load shows the view's own message ("This meteorite's details could not be loaded") with try again and no exception text, and try again after the fake recovers shows the details. `null` shows the no-longer-available message and no fields. Back before the load completes returns to the list, and the late result throws nothing |
| UC-DAT-view-meteorite 3c, 4d | widget | A record with every optional field empty shows "[NOT INDICATED]" for each, and as the title if the name is empty, in English and Spanish. With no description, or only a blank one, there is no Listen. With Spanish selected and only an `en` description, the English text shows under the Spanish "Not translated" marker, with no Listen |
| UC-DAT-view-meteorite photos (steps 4–6, 4a, 4b, 4c, 5a, 5b) | widget | No photos: one placeholder and no controls. One photo: no controls. Three photos: exactly three pages, the first is the hero, the indicator starts at "1 of 3", swipe and Next/Previous move it, and a photo that fails to load shows the placeholder. Selecting a photo opens it full screen, and Close returns to the same photo |
| UC-DAT-view-meteorite 5c–5f and reading aloud (\*b) | widget | Listen asks the fake `SpeechService` to read the description. The 3D model and Similar tiles open their screens and come back without reloading, and the star is disabled and labeled. While the fake is reading, each of these stops it: Back, a tab switch, the full-screen photo, the 3D model and Similar |
| Parsing and formatting (3c) | unit | `Meteorite.fromJson` never throws on empty, oversized or wrongly typed new fields. `CatalogTerms` translates known terms in English and Spanish and returns unknown ones (`IAB`) as stored. `FoundDate` formats `1951`, `1952-06` and `1952-06-10` to their precision in both languages, and `1952-13-40` or `garbage` is missing without throwing. The written forms (`1105hrs, June 10, 1952`, `June, 1959`) are read, and `1920 or 1921` is missing |
| Import (view fields) | unit | Every misspelling becomes its canonical term. `Unknown` becomes absent in any field, a bare `D` is left out and printed, and an unmatched group (`CV3`) is kept as stored. `1105hrs, June 10, 1952` becomes `1952-06-10`, `July, 1959` becomes `1959-07`, `1951` stays `1951`, and `1920 or 1921` is left out and printed with the record kept. The `M8` description reaches `M8.1` but not `M80.1` |
| Accessibility (view) | widget | Each photo is labeled "⟨name⟩, photo n of m", and every control and the placeholder has a label. At the largest preference size with a device scale of 2.0, no field overflows in either language (`USE-text-scaling`) |

Flows of `UC-DAT-search-database`. *Widget* tests run `DatabaseScreen` or `MonnigApp` with a fake repository and drive the pause with `tester.pump(Duration)`. *Unit* tests run `MeteoriteSearch` alone.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-DAT-search-database main (steps 1–8), 6b | widget | Typing "sik" leaves the list unchanged until 300 ms pass, then only Sikhote-Alin shows, with "1 meteorite found". A result with no image shows the placeholder. Selecting it opens View meteorite for its `monnigNumber`. Pressing the keyboard's search key shows results without waiting for the pause |
| UC-DAT-search-database what matches, sort order, 5c | unit | Case, accents, and every character that is not a letter or digit are ignored: `sikhote alin` and `SIKHOTE-ALIN` match `Sikhote-Alin`, `st louis` matches `St. Louis`, `gibéon` matches `Gibeon`. Names that start with the text come before names that contain it, and ties follow `compareForList`. A record with no name never matches. Empty, only-spaces and only-punctuation text return `null`. A 1,000-character name or text never throws |
| UC-DAT-search-database 3a | widget | With a `getAll()` the test holds open, the visitor types more before the first search completes. When the older search completes after the newer one, the screen still shows the newer text's results. Typing several characters within 300 ms starts one search |
| UC-DAT-search-database 3b, 3c | widget | The clear control, deleting every character, and text of only spaces each show the unsearched list with no count, starting at the top. Selecting the clear control within 300 ms of typing shows the unsearched list, and the pending pause searches for nothing |
| UC-DAT-search-database typing before the load | widget | With a `getAll()` the test holds open, the visitor types "sik". When the load completes, only the matches show, never the full list |
| UC-DAT-search-database 3d | widget | Typing or pasting 150 characters leaves 100 in the box, no counter shows, and the search runs on those 100 |
| UC-DAT-search-database 5a | widget | A repository that fails shows "The search could not be completed" with try again, no exception text, and the text still in the box. Try again after the fake recovers shows the results |
| UC-DAT-search-database 5b | widget | Text that matches nothing shows the no-matches message in English and in Spanish |
| UC-DAT-search-database 6a | widget | With 3,000 synthetic records that all match, only rows near the screen are built, and scrolling to the end shows the last match |
| UC-DAT-search-database 8a, \*a | widget | Back from View meteorite, and switching to another tab and back, each show the same text, results and scroll offset, with no loading state and no further `getAll()` call. Selecting a meteorite within 300 ms of the last keystroke and coming back keeps the offset. A tab switch removes keyboard focus from the search box |
| Accessibility (search) | widget | The search box and clear control have labels. A new result set announces its count, including a second result set with the same count. At the largest preference size with a device scale of 2.0, the box, the count and the messages do not overflow in either language |
| UC-DAT-search-database 4a, 6c, 5b with filters, On Display | none | 4a cannot happen in release 1.0. 6c and the filter part of 5b are tested with `UC-DAT-filter-database`. There is no On Display screen (use cases v2.12), so search PRE-1 and \*a have no On Display case. Searching while On Display is on is tested with `UC-DAT-view-on-display-items` |

Flows of `UC-DAT-filter-database`. *Widget* tests run `DatabaseScreen` or `MonnigApp` with a fake repository whose records cover every filter, including records with no country and no year, and at least two different years. *Unit* tests run `MeteoriteFilters` and `FilterOptions` alone.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-DAT-filter-database main (steps 1–10), 7a | widget | Selecting Filter opens the sheet with every filter at "All". Selecting the class Iron and applying closes it and shows only Iron records, A to Z, with the count and a badge of 1. Selecting one opens View meteorite for its `monnigNumber`. With 3,000 synthetic matches, only rows near the screen are built, and scrolling to the end shows the last match |
| UC-DAT-filter-database combine, 6c | unit | Values within a filter are ORed and filters are ANDed. A record with no country, or no year, is excluded only while that filter is set. `onDisplayOnly` keeps only `onDisplay` records. Empty filters return the list as it is. A 1,000-character value and an unreadable `dateFound` never throw. `activeCount` counts each filter not at "All" |
| UC-DAT-filter-database choices, composition left out | unit and widget | `FilterOptions` gives each filter's distinct stored values, as exact strings, and the distinct years in order. With no record holding a composition, the sheet has no Composition filter. Class and group labels are translated where `CatalogTerms` knows them, in English and Spanish, and each list is sorted case-insensitively by the label shown. Each section is collapsed at first, and its header shows its current value |
| UC-DAT-filter-database 2a | widget | With Country = Mexico applied and a `getAll()` that fails when the sheet opens, the sheet shows no data filters and no error, only On display only, Clear all and Apply. Applying On display only keeps Mexico applied (badge of 2). Clear all then Apply clears both. Reopening after the fake recovers shows the choices |
| UC-DAT-filter-database year lists (step 2) | widget | From and To list only the fake's years. Choosing a To removes later years from From, and choosing a From removes earlier years from To. Apply is always enabled |
| UC-DAT-filter-database 3b | widget | Typing "zzz" in the country box shows "No value matches" and selects nothing; with a country already selected, that country stays listed above the message. Typing "mex" narrows the list to Mexico. A country already selected stays listed while the box narrows to other countries. With Spanish selected, typing a Spanish group term finds that group. Clear all leaves the narrowing text in the box |
| UC-DAT-filter-database 3c, 4b | widget | Clear all sets every filter in the sheet to "All" and the list behind does not change until Apply. Applying with everything at "All" shows the full list, or the search text's matches, with no badge |
| UC-DAT-filter-database 4a | widget | After changing filters, Close, a tap outside the sheet, and system back each leave the applied filters, the badge, the list and its offset unchanged, with no further `getAll()` call. Reopening shows the applied filters, not the discarded changes |
| UC-DAT-filter-database 6a | widget | A `getAll()` that fails on Apply shows the load-failure message with try again and no exception text, the badge still showing the filters. Try again after the fake recovers shows the matches |
| UC-DAT-filter-database 6b, search 5b with filters | widget | Filters that match nothing show "No meteorites match current filters." with Clear filters, in English and Spanish. The same message shows when search text and filters together match nothing. Clear filters keeps the search text and shows its matches |
| UC-DAT-filter-database with search, search 6c | widget | Applying filters while search text is active keeps the text and shows only records that match both, in search's order. Changing the text keeps the filters. With a `getAll()` the test holds open, an older query that completes after a newer one is dropped |
| UC-DAT-filter-database year range at full extent | widget | Narrowing the year range hides the records with no year. Applying again with From and To chosen back at both ends shows them again, with no year filter counted in the badge |
| UC-DAT-filter-database 9a, \*a | widget | Back from View meteorite, and switching to another tab and back, keep the filters, the badge, the list and the scroll offset, with no further `getAll()` call. Switching tabs with the sheet open and coming back finds the sheet open with its unapplied changes |
| UC-DAT-filter-database opening while loading, empty catalog | widget | With a `getAll()` the test holds open, opening the sheet and applying shows only the newer query's result. With an empty catalog and On display only applied, the screen shows "No meteorites match current filters." |
| Import (future date) | unit | A `dateFound` whose year is after the year the import runs is left out and printed, and its record is kept |
| Accessibility (filter) | widget | Every filter control's label is its name and current value ("Class, All", "Country found, Mexico, Chile"), and the Filter button's label is "Filter, 2 active" with two filters applied. The years can be chosen without dragging. At the largest preference size with a device scale of 2.0, the title, Close, Clear all and Apply stay pinned and visible, the sections scroll between them, and nothing overflows in either language |
| UC-DAT-filter-database 5a, On Display | none | 5a cannot happen in release 1.0. 3a was removed from the use case (v2.11). There is no On Display screen to close (use cases v2.12). The On Display tile is tested with `UC-DAT-view-on-display-items` |

Flows of `UC-DAT-view-on-display-items`. *Widget* tests run `DatabaseScreen` or `MonnigApp` with a fake repository holding some records with `onDisplay` true and some false, across at least two classes. *Unit* tests run the repository or the import.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-DAT-view-on-display-items main (steps 1–4, 6–7) | widget | Selecting the On Display tile shows only the `onDisplay` records, A to Z, with the count line, a badge of 1 and the switch on. Selecting one opens View meteorite for its `monnigNumber` |
| UC-DAT-view-on-display-items 1a | widget | Selecting the tile again shows the full list with no count and no badge, and the switch off. With another filter applied, it shows that filter's matches and a badge of 1. After a first load that failed, the tile turned on and a retry that succeeded, turning it off shows the full list, not the load failure |
| UC-DAT-view-on-display-items with search and other filters (step 2, 5a) | widget | With search text and Class = Iron applied, selecting the tile keeps both, shows only on-display Iron records that match the text, in search's order, with a badge of 2. Changing the text keeps the tile on |
| UC-DAT-view-on-display-items 5b | widget | With the tile on, the panel's On display only switch is on. Switching it off and applying turns the tile's switch off and lowers the badge. Switching it on in the panel and applying turns the tile's switch on |
| UC-DAT-view-on-display-items 3a | widget | A `getAll()` that fails after the tile is selected shows the load-failure message with try again and no exception text, with the switch still on. Try again after the fake recovers shows the on-display list |
| UC-DAT-view-on-display-items 3b | widget | With no `onDisplay` record in the fake, selecting the tile shows "No meteorites match current filters." with Clear filters, in English and Spanish. Clear filters shows the full list and turns the tile's switch off |
| UC-DAT-view-on-display-items step 5 | widget | With 3,000 synthetic on-display records, only rows near the screen are built, and scrolling to the end shows the last one |
| UC-DAT-view-on-display-items 7a, \*a | widget | Back from View meteorite, and switching to another tab and back, keep the tile on, the badge, the list and the scroll offset, with no further `getAll()` call |
| UC-DAT-view-on-display-items 7b | unit | `getByMonnigNumber` returns a record whose `onDisplay` is false |
| UC-DAT-view-on-display-items opening while loading | widget | With a `getAll()` the test holds open, selecting the tile twice shows only the newer query's result: the full list, with the switch off |
| Import (`onDisplay`) | unit | `ON_DISPLAY` `Yes` gives `true`. `No`, `Yes - Admissions Office`, `Some` and blank give `false`, and none of them is printed. **As built: not testable.** The import was not built (Overview), and the bundled file was edited by hand for the demo (26 records `true`). `Meteorite.fromJson` reading `"Yes"` as `false` is tested in `bundled_meteorite_repository_test.dart` |
| Accessibility (on display) | widget | The tile's semantics are toggled (not selected) and labeled "On Display" / "En exhibición", and the toggled value changes when it is selected. Selecting it sends exactly one announcement, "On Display on." with the count, and selecting it again sends "On Display off." with what follows, in English and in Spanish. No separate count announcement is sent. At the largest preference size with a device scale of 2.0, the tile does not overflow |
| UC-DAT-view-on-display-items 2a, 3c, 4a | none | 2a cannot happen in release 1.0. 3c and 4a are the browse rows: the same repository and `MeteoriteListItem` |

Flows of `UC-DAT-save-favorite`. *Widget* tests run `MonnigApp` with the fake repository and an `InMemoryFavoritesStore` (§8.2.10), and open a meteorite's view. *Unit* tests run `Favorites` against `InMemoryFavoritesStore`, or `SharedPreferencesFavoritesStore` against a fake `SharedPreferencesAsync`, as [`preferences_store_test.dart`](../../app/test/preferences/preferences_store_test.dart) does. The old view test "5e: the favorite star is labeled and disabled" is replaced by these.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-DAT-save-favorite main (steps 1–5) | widget | A meteorite not in the list shows an outlined star. Selecting it shows a filled star, the store holds that `monnigNumber` once, one announcement "Saved to favorites" is sent, and the view is still showing at the same scroll offset with no further `getByMonnigNumber` call |
| UC-DAT-save-favorite 2a | widget | A meteorite already in the store shows a filled star. Selecting it shows an outlined star, the store no longer holds it, the other favorites are kept, and one announcement "Removed from favorites" is sent |
| UC-DAT-save-favorite \*a, save fails | widget | With a store whose save throws: selecting an outlined star leaves it outlined, and selecting a filled one leaves it filled. The stored list is unchanged, no announcement is sent, and a snack bar says "The favorite could not be saved." or "The favorite could not be removed.", in English and in Spanish, with no exception text. The star stays visible and selectable |
| UC-DAT-save-favorite \*a, list unreadable | unit | After a `load()` whose read throws, `contains` is false. A `toggle` whose second read also throws returns `failed` and never calls `save`. If the second read succeeds and lacks the number, the toggle adds it and the earlier favorites are kept. If the second read already holds the number, it returns `added`, calls no `save`, and the number is still saved (never removed). If the second read succeeds but the save fails, it returns `failed` and the set holds the read list |
| UC-DAT-save-favorite \*a, two quick taps | unit, widget | A `toggle` for any meteorite made while another is saving returns `ignored`: one save, one change. In the view, a second tap during a held save sends no second announcement and shows no snack bar |
| UC-DAT-save-favorite \*a, view closed during the save | widget | With a held save that then fails, going Back before it ends still shows "The favorite could not be saved."; with a held save that succeeds, no announcement is sent |
| UC-DAT-save-favorite \*a, where the message shows | widget | The snack bar appears above the bottom tab bar, and the star is still visible and selectable while it shows |
| UC-DAT-save-favorite \*b | manual | Saving and removing a favorite work in airplane mode on a device (nothing in the flow uses the network) |
| UC-DAT-save-favorite POST-3 | unit, widget | `SharedPreferencesFavoritesStore` saves a list and a new instance over the same storage loads it in the same order. Building the app again with the same store shows the star filled |
| UC-DAT-save-favorite bad stored data | unit | Invalid JSON, a top level that is not an array, an array with non-strings or blank strings, and an array with duplicates each load without throwing, as the non-blank strings in it, each once, in order (§8.2.5, `ROB-no-crash-on-bad-data`). An exception from `getString` itself is rethrown. Removing the last favorite saves `[]` |
| UC-DAT-save-favorite PRE-1 | widget | There is no star while the view is loading, after a load failure (view 3a), or when the meteorite is no longer available (view 3b). It appears once the details show |
| UC-DAT-save-favorite, one state | widget | With the same meteorite's view open on the Database tab and on the Map tab (from an exhibit), favoriting it on one tab shows a filled star on the other |
| `UC-PREF-reset-preferences` POST-3 (`OI-41`) | widget | With favorites saved, resetting preferences leaves the favorites store unchanged and the star still filled. The reset confirmation says the favorites are kept, in English and in Spanish |
| Accessibility (save favorite) | widget | The star's semantics label is "Save favorite" when outlined and "Remove favorite" when filled, in English and in Spanish. It has no tooltip, and no text appears on screen when it is selected or long-pressed. The two states use different icons (`Icons.star_outline`, `Icons.star`) |
| UC-DAT-save-favorite, the bulge | widget | Saving and removing each make the star grow above 1.2 times its size and return to 1.0. A failed save, and any tap while the device asks for reduced motion, leave it at 1.0 |
| UC-DAT-save-favorite POST-4 | none | Nothing in the flow calls the repository except the view's own load, and the repository has no write method (`FR-CONTENT-visitor-read-only`) |

Flows of `UC-DAT-view-favorites`. *Widget* tests run `MonnigApp` with `FakeMeteoriteRepository` and an `InMemoryFavoritesStore` holding the saved numbers, and open the screen from the Database tab's Favorites tile. *Unit* tests run `Favorites` against `InMemoryFavoritesStore`.

| Use case, flow | Level | Asserts |
|---|---|---|
| UC-DAT-view-favorites main (steps 1–5), POST-1 | widget | The Favorites tile opens the screen. With three saved numbers, it shows exactly those three records, in `compareForList` order, each by name with its photo or the placeholder and a filled star, and no Monnig #. Selecting a row opens View meteorite for its `monnigNumber`. Back returns to the list at the same offset, with no further `getAll()` call |
| UC-DAT-view-favorites 2a | widget | An empty store shows "You have no favorites yet." and the how-to line, in English and Spanish. They show while a `getAll()` held open by the test has not completed |
| UC-DAT-view-favorites 2b | widget | With a store whose read fails at launch, the screen shows "Your favorites could not be read." with Try again and no exception text, never the 2a message. Try again while the store still fails keeps the error and announces the message again. Try again after the store recovers shows the list |
| UC-DAT-view-favorites 3a | widget | With saved favorites and a `getAll()` that fails, the screen shows "Your favorites could not be loaded." with Try again and no exception text. A second Try again while the test holds the first open makes one `getAll()` call. Try again that fails again announces the message again. Try again after the fake recovers shows the list |
| UC-DAT-view-favorites 3b | widget | A saved number with no record is not listed and has no placeholder row, and the store still holds it. If no saved number has a record, the 2a message shows |
| UC-DAT-view-favorites 5a (5a1, 5a2) | widget | Selecting a row's star removes the row, and the store no longer holds that number while keeping the others. A snack bar "Removed from favorites" with Undo appears above the tab bar, and no separate announcement is sent. Removing a second favorite replaces the first snack bar. Removing the last favorite shows the 2a message |
| UC-DAT-view-favorites 5a2, how long Undo stays | widget | Without accessible navigation, the Undo snack bar is gone after its 4 s duration. With `MediaQuery.accessibleNavigation` true, it is still showing after 10 s, with a close control, and closing it keeps the favorite removed |
| UC-DAT-view-favorites 5a3 Undo | widget | Undo puts the number back in the store and the row back in its place in the order, and announces "Saved to favorites". Undo after the same meteorite was saved again in a view leaves it saved and calls no save. Undo whose save fails shows "The favorite could not be saved." and no row returns. Undo after going Back from the screen still restores the number in the store |
| UC-DAT-view-favorites 5a4 | widget | With a store whose save throws, selecting a row's star leaves the row with its filled star and the store unchanged, and shows "The favorite could not be removed." with no Undo and no exception text, in English and Spanish |
| UC-DAT-view-favorites 5a, two quick taps | widget | A second star tap, on any row, during a held save makes no second save and shows no second snack bar |
| UC-DAT-view-favorites, kept current | widget | Opening a favorite, removing it with the view's star and going Back shows the list without it. With the screen open on the Database tab, saving a meteorite in a view on the Map tab adds its row |
| UC-DAT-view-favorites, load and toggle together | unit | `isEmpty` and `isUnreadable` are right after a good load, an empty load, a failed load, and a later successful `load()`. A `load()` called while a toggle is saving reads nothing and leaves the toggle's result in place. A `toggle` called while a held `load()` is reading returns `ignored` and saves nothing |
| UC-DAT-view-favorites, `MeteoriteListItem` unchanged without `trailing` | widget | Without `trailing`, a row still has its chevron and one semantics node, so the browse rows' tests pass unchanged |
| Accessibility (view favorites) | widget | Each row is one node labeled with the name, and its star is a separate node labeled "Remove ⟨name⟩ from favorites" (and its Spanish), with no tooltip. A row with no name uses the missing-field text in both labels. At the largest preference size with a device scale of 2.0, the rows, the messages and the snack bar do not overflow |
| UC-DAT-view-favorites offline (`ROB-offline`) | manual | Viewing, removing and undoing work in airplane mode on a device |
| `OI-41` | none | Already covered by the `UC-PREF-reset-preferences` POST-3 row under Save favorite |

## Changes to the architecture-of-record

None for browse, view, search, filter or on display. `UC-DAT-save-favorite` changes [architectural-design.md](architectural-design.md):
- **§5.1:** a new container, the **Favorites Store** (`shared_preferences` on the device, its own key), with "Reads and saves favorites" from the Visitor App. The paragraph under the diagram explains why there are three stores.
- **§5.2:** Collection's *Depends on* gains the Favorites Store.
- **§8.1 Sensitive data:** favorites, `monnigNumber`s only, are stored on the device beside preferences.
- **§8.2.8:** favorites are written on each toggle, the whole list each time, and never by a preferences save or reset.

`UC-DAT-view-favorites` changes nothing: it reads the Favorites Store through `Favorites` and writes it only through the star and its Undo, which §8.2.8 already covers.

## Open questions & risks

- **Which tool writes `meteorites.json`, and in what shape (as built, browse).** This design's import, `build_content.dart` on `main`, and the hand-copied online-catalog file all disagree (Overview). Browse needs none of the disputed fields. Before `UC-DAT-view-meteorite` or `UC-DAT-view-on-display-items` is built, the team must pick one tool and make it write `onDisplay` and `fall` as booleans and `description` as `{"en": ...}`, or this design must change. Until then `onDisplay` reads as `false` for every record and no description shows. *(On display, as built: the demo file was edited by hand and now holds `onDisplay` as a boolean, `true` for the 26 described meteorites, so the tile has data. Which tool owns the file is still open.)* The old test that read `M8` and `M1203` from the generated file was removed with browse, because the committed file's numbers are specimen numbers (`M8.29`) and its descriptions are plain strings.
- **Resolved (filter, as built): the filter takes the year that `FoundDate` reads,** not the first four characters of `dateFound` (Components, `MeteoriteFilters`). Until the import normalizes dates, `1145hrs, Nov. 22, 2004` would otherwise give 1145. Once the import writes only `YYYY`, `YYYY-MM` and `YYYY-MM-DD`, `FoundDate.year` still reads them, so nothing changes.
- **`Unknown` and variant spellings in the demo file (view, as built).** The import was to turn `Unknown` into a missing value and clean the group names. Without it, 72 records show the class and group `Unknown`, and `Pallasite, PMG` is not translated, because a term not in the table is shown as stored.
- **`PER-database-list` has no threshold yet (`OI-13`).** Parsing about 1.5 MB of JSON happens once, before the first screen. If the first measurement on a mid-range phone shows a visible stall, parse in a background isolate (`compute`). Either way, the repository contract does not change.
- **Spring risk: reading everything once from Firestore may be slow on cellular.** `KD-firestore` reads the whole collection once per launch to stay inside the read quota (`OI-59`). Over cellular in the gallery, that may miss `PER-database-list`, and that is the risk the use case's original batches were meant to cover. It is recorded here and not designed now. The fix stays inside the Content Repository.
- **The old data does not meet SRS §7.2 yet (`OI-56`).** The import will reject these records:
  - two copies each of `SPECIMEN__` `M453.1` and `M976.1`
  - one Canyon Diablo record with no specimen number

  Some names are garbled by an encoding problem ("Vouill�", "Urua�u", "Villalbeto de la Pe�a"), and the import does not repair them. Whether `monnigNumber` is the specimen number (`M398.1`) or the meteorite's catalog number (`M398`) is also open. The import uses the specimen number because it is the only per-record identifier the data has.
- **The 3D model tile opens a separate screen (view 5c).** The use case's *Hero* note and the team decision of 2026-11-20 say there is no separate 3D screen. The tile is kept as it is, by the developer's decision for v0.2.0. `UC-DAT-view-3d-model` (Spring) must replace it with the model as the hero, and add a `model3D` field once its format is known (`OI-27`).
- **The Similar tile** stays until `UC-DAT-view-similar-meteorites`. (The disabled Favorites star that was kept with it is replaced by `UC-DAT-save-favorite`.)
- **Saved, but not yet seen (save favorite).** Until `UC-DAT-view-favorites` is built, a visitor can save favorites, but the Favorites tile still opens a placeholder. The two should ship in the same release. View favorites is designed below.
- **What one favorite refers to (save favorite, `OI-56`).** A favorite is one specimen (`M398.1`). If the Monnig # becomes the meteorite's number (`M398`), saved favorites need a one-time migration in `SharedPreferencesFavoritesStore`.
- **The "new visitor" reset clears favorites (save favorite, developer's decision).** It is written into `DI-preferences-on-device`, `FR-PREF-reset-for-new-visitor` and the use case's POST-3, but nothing is built, because that reset waits on `OI-7`. Whoever designs it adds `FavoritesStore.clear()`.
- **Hidden meteorites (save favorite).** None in release 1.0. A favorite of a hidden meteorite stays stored, and View favorites leaves it out (its 3b).
- **The new Spanish strings (save favorite)** are drafted, not reviewed (`OI-9`).
- **A message that closes itself (save favorite, `OI-3`).** The \*a snack bar uses Flutter's default duration and has no action. If the gallery picks a standard such as WCAG 2.2, its Timing Adjustable rule may need the message to stay until it is dismissed. That is a change inside `FavoriteStar`.
- **Documents already changed (save favorite).** The architecture, SRS, use case and `pref.md` edits listed in this design are made in its own pull request. `/implement` changes only code, tests, l10n and the traceability row.
- **Shipping order (save favorite).** The star is built now. Whether it is released before `UC-DAT-view-favorites` is a team decision.
- **Stacked on Save favorite (view favorites).** This design and its build sit on PR #88 (the Save favorite build), which is not merged yet. They merge after it.
- **Only the latest removal can be undone (view favorites).** Each removal replaces the snack bar. A visitor who removes three in a row can undo only the third, and must save the others again from their views.
- **Undo after the snack bar closes (view favorites).** Without a screen reader, the snack bar closes after 4 s, and Undo is gone. If gallery testing shows visitors miss it, a longer duration, or `persist` for everyone, is a change inside `FavoritesScreen`. Whether a timed message meets the gallery's standard waits on `OI-3`, as for the star. A visitor who uses Switch Access or another aid that does not set accessible navigation gets the timed message.
- **Focus after a removal (view favorites).** Flutter decides where screen-reader focus goes when the focused row leaves. The manual VoiceOver and TalkBack pass (§8.2.10) checks that the visitor keeps their place reasonably; if not, moving focus to the next row is a change inside `FavoritesScreen`.
- **When every saved favorite is left out (3b),** the screen says "You have no favorites yet." while numbers are still stored. That is true of what the visitor can see, and the numbers come back if their records do.
- **One row per saved specimen (view favorites, `OI-56`).** A meteorite with many samples (Toluca) appears once for each sample the visitor saved.
- **No hidden meteorites in 1.0 (view favorites 3b).** 3b happens only when a release's content drops a record a visitor had saved. Hiding arrives with `UC-ADM-update-content`, and needs no change here as long as the repository leaves hidden records out of `getAll()`.
- **The new Spanish strings (view favorites)** are drafted, not reviewed (`OI-9`).
- **Listen for an English fallback description** (`UC-TTS-listen-to-content` 2a) is not designed here. Until the TTS design adds it, Listen is hidden for a fallback description, so Spanish visitors cannot hear any description in 1.0, because none is translated yet.
- **`PER-detail-load` has no threshold (`OI-13`).** The view reads from memory, and images never hold up the text, so the risk is low in 1.0.
- **The Spanish class and group terms** need the native or fluent reviewer that Monnig provides (`OI-9`).
- **The description join assumes `CATALOG` is the meteorite number that prefixes `SPECIMEN__`** (`OI-56`). This copies one description to every sample of a meteorite (31 for Toluca), which fits the use case's *Assumptions* (one view per record).
- **One record per sample.** The list shows one row per record, so names such as Toluca appear many times (31 records), as the use case's Assumptions already say (`OI-56`).
- **Search matches the name only (`OI-43`).** The scaffold also matched the Monnig #. If the gallery's labels show a number visitors could type, matching it is one more comparison in `MeteoriteSearch`.
- **Garbled names cannot be found by their right spelling (`OI-56`).** "Vouill�" folds without its last letter, so "vouille" does not match it. The fix is in the data.
- **`PER-filter-response` has no threshold (`OI-13`).** Each search folds about 3,000 short names, which should take a few milliseconds. If a measurement says otherwise, fold the names once per loaded list. The contract does not change.
- **On Display is one tap, not a place (on display).** Visitors who expected a separate "what's on view" page now get the Database screen with the tile on. If gallery testing shows they miss it, a screen can be added later as a route that opens the Database screen with the tile on, with no change to the query.
- **The bottom sheet at the largest text size (filter).** The panel holds five filters, two of them long lists, in a sheet. Its sections collapse and scroll between pinned bars, and it can grow to full height, but if the manual pass (§8.2.10) finds it cramped, the fallback is the full-screen route that was rejected (Key decisions). `FilterPanel`'s contract (applied filters in, new filters or `null` out) does not change.
- **The country list shows the data's spellings (`OI-62`).** The import writes countries as stored, so "Mexivo", "USAdd", "UK" beside "United Kingdom", "England", "Australia?" and "France or Belgium" each appear as their own choice, and a visitor who selects Mexico misses the one "Mexivo" record. The developer will answer `OI-62` from the data. Any fix belongs in the import or at the source, not in the app.
- **No Iron, Stone and Stony-iron filter (`OI-63`).** The gallery's sections are arranged that way, and a visitor may expect to filter by it. If the gallery wants it, it is a new derived field written by the import and one more filter, and the use case changes first.
- **Composition has no data (`OI-56`).** The filter is left out until a source column is named.
- **On-display data (`OI-44`).** The switch and the tile read `onDisplay`, which the import writes from the old data's `ON_DISPLAY`: 137 records are `Yes` today. If `OI-44`'s administrators later keep it elsewhere, only the import or the repository changes.
- **Four `ON_DISPLAY` values are not `Yes` or `No` (on display).** Two `Yes - Admissions Office`, one `Some` and one blank are imported as not on display, so those meteorites never appear with On Display on. By the developer's decision the data is left as it is here, and they will be fixed at the source later. The import does not change.
- **`onDisplay` is only as current as the source (`BR-permanent-exhibit`, `MNT-content-update`).** In release 1.0 a change of display reaches visitors only with the next release's bundled content.
- **Future dates from the Spring.** In 1.0 the import leaves out future dates. Once administrators enter content in Firestore, they bypass the import, so future dates must be prevented where they enter it (`UC-ADM-update-content`). The app still never reads the clock (§8.2.2).
- **The new Spanish strings** are drafted, not reviewed (`OI-9`). The pull request lists them for the reviewer.
- **`PER-filter-response` applies to filter too (`OI-13`).** Filtering about 3,000 records is a few set lookups each, so it adds little to search's few milliseconds.

---

## The questions test (before you open the pull request)

_[Start a **fresh** agent session in plan mode. Give it only the use case, the business rules it cites, the architecture-of-record's section 8, and this document, and ask:_

> _List every point you would still have to guess to implement `UC-DAT-view-favorites` (or, for the earlier designs, `UC-DAT-save-favorite`, `UC-DAT-view-on-display-items`, `UC-DAT-filter-database`, `UC-DAT-search-database`, `UC-DAT-view-meteorite` or `UC-DAT-browse-database`). For each, say what you would guess and whether a wrong guess could violate a requirement. Do not write code._

_For each item, either fix this document or keep the guess with one line on why a wrong guess breaks no requirement. Paste the list and answers into the pull request under How it was verified, in a collapsed `<details><summary>Questions test</summary> … </details>` block.]_
