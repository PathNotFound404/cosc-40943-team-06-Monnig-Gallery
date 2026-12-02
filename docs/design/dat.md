# Meteorite Catalog Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Area:** `DAT`

> **Realizes:** `UC-DAT-browse-database`, `FR-DATA-load-failure`, `FR-DATA-missing-field`
> **Depends on:** `BR-only-admin-can-edit-database`, `BR-accessibility-standard`, `FR-CONTENT-visitor-read-only`, `DI-catalog-source-of-truth`, `ROB-no-crash-on-bad-data`, `SCA-full-collection`, `PER-database-list`, `USE-screen-reader`, `USE-text-scaling`, `KD-bundled-content`, `KD-firestore`, `KD-state-provider`
> **See:** [use cases](../requirements/use-cases.md#uc-dat-browse-database-browse-the-meteorite-database), [specification](../requirements/software-requirements-specification.md) (§7.2 data dictionary), [business rules](../requirements/business-rules.md), [architecture-of-record](architectural-design.md)
> **Designed against:** `b4d1488`

---

_**How to use this document.** It follows the team's [design-of-record template](design-of-record.md); the template's instructions apply to every section. One document for the `DAT` area: the overview, class diagram and data model are **revised in place** as use cases are added, and the sequence diagrams, API contract rows and test rows are **appended**, one set per use case. It cites `UC-*`, `FR-*` and `BR-*` and never restates them; it says only how._

_`FR-DATA-load-failure` and `FR-DATA-missing-field` are cross-cutting. They are first realized here, by the shared pieces under `app/lib/shared/`, and every later screen that reads content reuses those pieces rather than designing them again._

---

## Overview

The `DAT` area is the **Collection** component ([use case areas](architectural-design.md#52-use-case-areas-and-components)) inside the Visitor App ([containers](architectural-design.md#51-containers)). It lists, searches, filters and shows meteorites. It reads meteorite records only through the **Content Repository**, which in release 1.0 reads `assets/content/meteorites.json` from the app's Bundled Content (`KD-bundled-content`). In the Spring the repository will read Firestore instead (`KD-firestore`), and nothing above it changes. Every visible string comes from Localization (§8.2.4).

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
    }
    class FakeMeteoriteRepository {
        <<changed>>
    }
    class Meteorite {
        <<changed>>
        +fromJson(json)$ Meteorite
        +compareForList(a, b)$ int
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
        <<reused>>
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
```

- [`app/lib/collection/bundled_meteorite_repository.dart`](../../app/lib/collection/bundled_meteorite_repository.dart) (new): the release 1.0 Content Repository for meteorites. It loads the asset through an injected `AssetBundle` (so tests can feed it bad files), parses it, leaves out unreadable entries (3c2), sorts it with `Meteorite.compareForList`, and keeps the result, as an unmodifiable list, for the rest of the launch (§8.2.8). It caches **only a successful load**. A call that arrives while a load is running gets that same load, so the file is never parsed twice at once, and a failed load is forgotten so that the next call reads again. Any load failure becomes a `ContentLoadException` (§8.2.1), and its cause is logged with `debugPrint` only (§8.2.7). These count as failures (3a): the asset is missing; it is not valid JSON, which is also what a truncated (partial) file is, because the array never closes; the top level is not an array; or the array has entries but none of them is readable. An empty array is 3b, not a failure. Its other interface methods (`getByMonnigNumber`, `search`, `getOnDisplay`) work over the same cached list and keep the fake's current behavior. Their own use cases revise them.
- [`app/lib/collection/meteorite.dart`](../../app/lib/collection/meteorite.dart) (changed): adds the list sort comparator, which implements the use case's *Sort order* note. `fromJson` is reused unchanged: it never throws (§8.2.5). Its existing rules decide what a field holds. Text is trimmed, and a blank or whitespace-only value counts as missing. A number or other scalar where text is expected is kept as its text, so `398` becomes `"398"`. Anything else (a list or an object) counts as missing. So a blank name shows the missing-field text (3c1), and a blank `monnigNumber` means the record is left out (3c2).
- [`app/lib/collection/meteorite_repository.dart`](../../app/lib/collection/meteorite_repository.dart) (changed): the interface is reused unchanged. `FakeMeteoriteRepository` sorts with the shared comparator, so the fake and the real repository give the same order.
- [`app/lib/collection/screens/database_screen.dart`](../../app/lib/collection/screens/database_screen.dart) (changed): stops using `PlaceholderPage`. It becomes a `Scaffold` with one scroll view whose meteorite list is built lazily (`SliverList.builder` or equivalent). The scroll view has two parts:
  1. **Header, at the top, scrolling with the list:** the search box, the filter button (in the app bar, so it is always visible), and the On Display and Favorites tiles. They are hand-offs to their own use cases (\*a). This design does not change what they do, and they are shown in **every** state, so \*a is always reachable.
  2. **Below the header, exactly one of four states:** loading, load failed (3a), no meteorites (3b), or the list.

  The screen starts its load in `initState`. The scroll position kept by 8a and \*b is the whole scroll view's position, header included. The load state lives in the screen's own `State` (`KD-state-provider`: it is used by one widget only).
- [`app/lib/collection/screens/meteorite_list_item.dart`](../../app/lib/collection/screens/meteorite_list_item.dart) (new): one row. It shows the name (or the missing-field text) and the first image (or a placeholder), and selecting it opens the meteorite. It does **not** show the Monnig #. [`meteorite_list.dart`](../../app/lib/collection/screens/meteorite_list.dart) (changed) uses this item for its rows, so every list in the app shows a meteorite the same way.
- [`app/lib/collection/screens/meteorite_detail_screen.dart`](../../app/lib/collection/screens/meteorite_detail_screen.dart) (reused): View meteorite. It is opened with the selected `Meteorite`, which carries its `monnigNumber` (POST-2).
- `app/lib/shared/content_load_exception.dart` (new): the one typed failure the Content Repository raises (§8.2.1). Screens never show its message.
- `app/lib/shared/content_error_view.dart` (new): the shared "could not be loaded" view with a try-again control (`FR-DATA-load-failure`, §8.2.1). Every later content screen uses it.
- `app/lib/shared/not_indicated.dart` (new): the shared missing-field formatter (`FR-DATA-missing-field`, §8.2.1). It uses the existing l10n key `notIndicated`.
- `app/tool/import_meteorites.dart` (new): the pre-release import. It is described under API contract.
- `app/assets/content/meteorites.json` (new, generated by the import and committed), with its asset entry in [`app/pubspec.yaml`](../../app/pubspec.yaml) (changed).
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

## API contract

Release 1.0 calls no API (§8.2.3). This area's contracts are the repository method the screens call, the content file the repository reads, and the pre-release import job that writes that file. The error shape is §8.2.1's: one typed `ContentLoadException`, shown through `ContentErrorView`.

| Interface or job | Caller (who may) | Request | Success | Errors, by extension |
|---|---|---|---|---|
| `MeteoriteRepository.getAll()` | Collection screens, in the app (read only, `FR-CONTENT-visitor-read-only`) | None | Every readable meteorite record, sorted as the use case's *Sort order* note says. Loaded at most once per launch while loads succeed (§8.2.8) | 3a: throws `ContentLoadException` (missing asset, invalid or truncated JSON, a top level that is not an array, or entries but none readable), and the next call tries again. Calls made during a load share it. 3b: an empty list. 3c2: unreadable entries are left out and never thrown. 3c1: a record with no name is kept with an empty `meteoriteName` |
| `assets/content/meteorites.json` | Read only by `BundledMeteoriteRepository` | n/a | A JSON array of objects, field names as SRS §7.2 in camelCase (§8.2.3). `images` holds asset paths | Missing, not valid JSON (a truncated file is not valid JSON), top level not an array, or no readable entry in a non-empty array: 3a. An element that is not an object, or has a blank `monnigNumber`: left out (3c2) |
| `dart run tool/import_meteorites.dart` (run from `app/`) | The maintainer, before each release; never the app | `docs/data/meteoriteCollection.json` | Writes `app/assets/content/meteorites.json` with `monnigNumber` ← `SPECIMEN__`, `meteoriteName` ← `METEORITE_`, `onDisplay` ← `ON_DISPLAY == "Yes"`; prints how many records were written and rejected | Rejects and prints each record with no `monnigNumber`, no `meteoriteName`, or a duplicate `monnigNumber` (every copy) (§8.2.5). Exits non-zero, writing nothing, if the input cannot be read or is not an array |

**What the import leaves out, and why the list still meets `SCA-full-collection`.** The import follows §8.2.5: a record with no number, no name, or a duplicated number is not bundled. These are data errors to fix at the source, not specimens the app may hide by choice. Today they are five records (`OI-56`): both copies of `M453.1` and of `M976.1`, and the Canyon Diablo record with no number. No record in the old data lacks a name, so the import's name rule rejects nothing today, while the app still shows a nameless record as missing (3c1) for later sources such as Firestore. The use case's *Scale* note now says that rejected records are left out until they are corrected (use cases v2.7). The import prints every rejected record so the maintainer can correct it.

The import maps only the fields this use case and the on-display flag need. The other §7.2 fields (`class`, `group`, `country`, `locationFound`, `dateFound`, `fall`, `description`, `images`) are added to the import by the use cases that need them, once `OI-56` settles what the old data's columns mean.

## Key decisions

**Read the collection once and build rows lazily, instead of paging.** `getAll()` returns the whole sorted collection, and the list builds rows only as they scroll into view. Rejected: a paged repository API (offset and limit), which the use case's original "batches" asked for. In release 1.0 the content is already in memory once loaded (§8.2.8), and `KD-firestore` also reads each collection once per launch. Paging would add page state and a "next page failed" path that can never happen, and it would protect nothing. The use case was edited to match (this pull request).

**Cache only a successful load.** The repository keeps the parsed list after a load succeeds, and nothing after a load fails. Rejected: caching the load's `Future`. That would replay a failed load forever, and 3a2's "try again" could never succeed.

**Leave out records with no `monnigNumber`.** A record with no name is kept and shown as missing (3c1), but a record with no `monnigNumber` is left out (3c2). Rejected: keeping it, because step 8 and POST-2 open View meteorite by that identifier, and the list would offer a meteorite that cannot be opened.

**Reject every copy of a duplicated `monnigNumber` in the import.** Rejected: keeping the first copy. The data gives no way to tell which copy is right, and `monnigNumber` must be unique (SRS §7.2). The rejected records are printed so the maintainer can fix them at the source (`OI-56`).

**Sort in the repository, not in the import.** Rejected: pre-sorting the file. Firestore cannot rely on a file's order, and the use case fixes the order regardless of source. Sorting where the data is read keeps the order identical in 1.0 and in the Spring.

**The sort comparator.** It compares lowercased names. Equal names fall back to a plain string comparison of `monnigNumber`, and an empty name sorts last. A wrong guess here only reorders samples that share a name, which breaks no requirement. Natural number order ("M9.1" before "M10.1") and folding accented letters are left out on purpose.

## Data model

No change to the domain model ([SRS §7.2](../requirements/software-requirements-specification.md)). The area adds one bundled content file, `app/assets/content/meteorites.json`, holding a subset of the **Sample** fields (`monnigNumber`, `meteoriteName`, `onDisplay`). `images` is empty for every record in release 1.0 until the photos exist and their ownership is settled (`OI-54`). The list therefore shows the placeholder everywhere for now.

## Reuse & cross-cutting

- **Error handling (§8.2.1):** `ContentLoadException` and `ContentErrorView` are its first instance, and `NotIndicated` its missing-field formatter.
- **API conventions (§8.2.3):** the content file's field names; the import is the only place old column names appear.
- **Code conventions (§8.2.4):** every string from l10n (the existing `notIndicated` and `noResults` keys, plus new keys for the load-failure message, try again, and no meteorites). Colors and the placeholder icon come from the theme. Every row and control has a semantics label.
- **Validation (§8.2.5):** the import rejects; the app parses without throwing (`Meteorite.fromJson`, reused).
- **Persistence (§8.2.8):** load once per launch, held in memory.
- **Testing (§8.2.10):** widget tests pass fakes to `MonnigApp`, as [`app/test/app_test.dart`](../../app/test/app_test.dart) already does.
- **Reused:** `HomeShell` (tab navigation and keeping each tab's place), `MeteoriteDetailScreen`, `Meteorite.fromJson`, the `MeteoriteRepository` interface.

**Accessibility (`USE-screen-reader`, `USE-text-scaling`).** Each row is one semantics node whose label is the meteorite's name, or the missing-field text. The thumbnail is excluded from semantics, because the row's label already names it (use case *Accessibility* note). A row with no name uses the missing-field text as its label, so no row is ever announced as blank. Rows grow with the text size rather than having a fixed height. Names wrap onto as many lines as they need, with no line limit and no ellipsis, so no name is cut off. "The largest size" means the largest `UC-PREF-customize-visual-preferences` size multiplied by the device's own text scale (`applyTextSize` in [`app.dart`](../../app/lib/app/app.dart)). Nothing clamps it.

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

## Changes to the architecture-of-record

None.

## Open questions & risks

- **`PER-database-list` has no threshold yet (`OI-13`).** Parsing about 1.5 MB of JSON happens once, before the first screen. If the first measurement on a mid-range phone shows a visible stall, parse in a background isolate (`compute`). Either way, the repository contract does not change.
- **Spring risk: reading everything once from Firestore may be slow on cellular.** `KD-firestore` reads the whole collection once per launch to stay inside the read quota (`OI-59`). Over cellular in the gallery, that may miss `PER-database-list`, and that is the risk the use case's original batches were meant to cover. It is recorded here and not designed now. The fix stays inside the Content Repository.
- **The old data does not meet SRS §7.2 yet (`OI-56`).** The import will reject these records:
  - two copies each of `SPECIMEN__` `M453.1` and `M976.1`
  - one Canyon Diablo record with no specimen number

  Some names are garbled by an encoding problem ("Vouill�", "Urua�u", "Villalbeto de la Pe�a"), and the import does not repair them. Whether `monnigNumber` is the specimen number (`M398.1`) or the meteorite's catalog number (`M398`) is also open. The import uses the specimen number because it is the only per-record identifier the data has.
- **One record per sample.** The list shows one row per record, so names such as Toluca appear many times (31 records), as the use case's Assumptions already say (`OI-56`).

---

## The questions test (before you open the pull request)

_[Start a **fresh** agent session in plan mode. Give it only the use case, the business rules it cites, the architecture-of-record's section 8, and this document, and ask:_

> _List every point you would still have to guess to implement `UC-DAT-browse-database`. For each, say what you would guess and whether a wrong guess could violate a requirement. Do not write code._

_For each item, either fix this document or keep the guess with one line on why a wrong guess breaks no requirement. Paste the list and answers into the pull request under How it was verified, in a collapsed `<details><summary>Questions test</summary> … </details>` block.]_
