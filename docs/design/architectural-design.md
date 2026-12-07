# Architectural Design

**Project:** Monnig Meteorite Gallery Tour App
**Team:** Team 06
**Client:** Heather Stepp and Dr. Rhiannon Mayne, Monnig Meteorite Gallery
**Version:** 0.1

---

_**How to use this template.** Instructions appear in italic square brackets. Fill in underneath them and leave them in place until the document is stable. Every section says which checkpoint it is due at. A section that is not due yet stays as it is; do not fill it with guesses to make the document look finished._

_**What this document is.** Your system's **architecture-of-record**: the one map of the whole system, every use case area, every component, every external system, and the few decisions that are expensive to change later. It is **breadth-complete and depth-shallow**. Every part of the system is named, and nothing is designed further than its responsibility. How one use case works inside its component is a design-of-record, which comes in week 7, one per use case area, and it is written against real code._

_**What it is not.** A second copy of your requirements. The specification says what the system must do and how well; this document says how the system is shaped to do it. It **cites** `UC-*`, `CO-*`, `SEC-*`, `PER-*` and the rest by identifier and never restates them. A threshold that appears here and nowhere in the specification is a requirement hiding in the wrong document._

_**The test for what belongs here.** Decide now what is hard to reverse, affects the whole system, and is forced by a quality attribute or a constraint: how many deployables, where the data lives, how users sign in, which external systems you depend on. Leave to per-area design what is local and cheap to change: class names, endpoint shapes, table columns._

_**Structure.** The sections follow **arc42** (Starke and Hruschka), with **C4** diagrams (Simon Brown) for context and containers, written as mermaid so they diff in git. All twelve arc42 sections are here in arc42's order, numbering, and titles. The three subsections whose content another document already owns (the requirements overview, the stakeholders, and the quality requirements overview) are kept as one-line links to that document, so the numbering matches arc42's and nothing is written twice. arc42 orders sections by topic, not by when you write them, so Checkpoint 1 covers sections 1–5, 8, and 9, and sections 6 and 7 come later. The full worked example is Project Pulse's [architecture-of-record](https://github.com/Washingtonwei/project-pulse/blob/main/docs/design/architectural-design.md); read it for the shape, then write your own, because your client's quality attributes are not Project Pulse's.]_

## Identifiers

_[The new identifiers this document creates. Everything else it cites keeps the identifier of the document that owns it.]_

| Space | For | Example |
|---|---|---|
| `KD-<slug>` | Key architectural decisions | `KD-single-deployable` |
| `QS-<slug>` | Quality scenarios | `QS-cross-employee-order-denied` |
| `RISK-<slug>` | Technical risks | `RISK-payroll-api-unavailable` |
| `TD-<slug>` | Technical debt the architecture knowingly carries | `TD-no-rate-limiting` |

_[These are slugs, like every other identifier in your project, so an inserted decision renumbers nothing and a citation says what it points at. Project Pulse uses the same form: `KD-modular-monolith`, `QS-cross-team-denial`.]_

## Revision History

| Version | Date | Author | Change |
|---|---|---|---|
| 0.1 | 2026-11-30 | Cody Pinkston (drafted with Claude) | Initial draft for Checkpoint 1: sections 1–5, 8 and 9, and two seed rows in section 11. Release 1.0 has no database: content ships inside the app, and Firestore is planned for Spring. Subsections marked **Draft** are proposals the team has not yet agreed. |
| 0.2 | 2026-12-02 | Koen Dolezar (drafted with Claude) | §8.2.3: displays are in the same file as their sections, and the gallery map has its own file, from the `UC-TOUR-view-gallery-map` and `UC-TOUR-browse-gallery-section` designs ([tour.md](tour.md)) |
| 0.3 | 2026-12-02 | Koen Dolezar (drafted with Claude) | §3, §5.1, §5.2 and §8.1: the device maps app, opened by Directions, from the `UC-TOUR-view-visitor-info` design ([tour.md](tour.md)) |
| 0.4 | 2026-12-07 | Cody Pinkston (drafted with Claude) | §5.1, §5.2, §8.1 and §8.2.8: the Favorites Store, a third store on the device written on each star tap, from the `UC-DAT-save-favorite` design ([dat.md](dat.md)) |

---

## 1. Introduction and Goals

_Due: Checkpoint 1._

### 1.1 Requirements overview

_[Your [specification](../requirements/software-requirements-specification.md) and your [use cases](../requirements/use-cases.md) are the requirements overview. Link them here; do not summarize them.]_

See the [software requirements specification](../requirements/software-requirements-specification.md) and the [use cases](../requirements/use-cases.md). Which use cases ship in which release is in [traceability.md](../traceability.md) §3.

### 1.2 Quality goals

_[The **three** quality attributes that most shape your system, in priority order. Pick them from section 9 of your [specification](../requirements/software-requirements-specification.md) and cite their identifiers. If you cannot rank them, ask your client which one they would give up first; that answer is the ranking._

_These are usually the top rows of the table in section 9.1, and the two do different jobs. Here, say why each goal matters to your client. There, say which decision it forces._

_Example, from the Cafeteria Ordering System:]_

| Priority | Quality goal | Specification handles | Why it shapes the architecture |
|---|---|---|---|
| 1 | Every visitor can use the app, whatever their abilities | `USE-accessibility-standard`, `USE-screen-reader`, `USE-text-scaling` | Making the gallery accessible to everyone is the reason the project exists (`BO-accessability`), and the app it replaces served only visually impaired visitors. Text size, font, color mode, language and text-to-speech each change every screen, so they have to be built into the structure from the start, not added screen by screen. |
| 2 | Gallery content can change without a new app release | `MNT-content-update` (**Proposed**) | Gallery administrators keep the content current (`OI-11`, `OI-44`), and the exhibits change over time (`BR-permanent-exhibit`). **Release 1.0 does not meet this goal**: its content ships inside the app (`KD-bundled-content`). It shapes the architecture anyway, because all content is read through a single component, so moving to Firestore in Spring changes only that component (`KD-firestore`). |
| 3 | Someone new can maintain it after the team graduates | `CO-maintainer-stack`, `MNT-setup-docs`, `MNT-handoff` | Who maintains the app is still unknown (`OI-5`), and nobody at the gallery is a developer. Every piece the system adds is one more thing that person has to understand, pay for, or fix. |

### 1.3 Stakeholders

_[Your stakeholders are profiled in section 3.1 of [vision and scope](../requirements/vision-and-scope.md). Link it here; do not copy it.]_

See [vision and scope](../requirements/vision-and-scope.md) §3.1, and the user classes in the [specification](../requirements/software-requirements-specification.md) §2.2.

## 2. Architecture Constraints

_Due: Checkpoint 1._

_[The constraints the architecture has to honor. They are already written as `CO-*` in section 2.4 of your specification, and `OE-*` in section 2.3; **list the identifiers here, do not restate them.** Add one sentence only where a constraint narrows an architectural choice in a way that is not obvious from its text._

_Your technology stack is a constraint only if something external fixes it: the client's IT department, an existing system, or the person who maintains this after you graduate. A stack your team chose is a decision, and it goes in section 9 with the alternative you rejected.]_

From the [specification](../requirements/software-requirements-specification.md) §2.4: `CO-store-distribution`, `CO-monnig-branding`, `CO-no-in-gallery-photography`, `CO-client-funded-services`, `CO-maintainer-stack`.

From §2.3: `OE-mobile-platforms`, `OE-gallery-tablets`, `OE-gallery-network`, `OE-remote-use`, `OE-catalog-host`.

Where a constraint narrows a choice in a way its text does not show:

- `CO-client-funded-services` rules out any paid service until someone at the gallery approves the purchase, and nobody has yet (`OI-5`). Two things follow from this: release 1.0 has no hosted database (`KD-bundled-content`), and text-to-speech uses the device's own engine (`KD-flutter-tts`).
- `CO-maintainer-stack` is why Flutter is a team decision and not a constraint. Nothing outside the team requires it, and the maintainer who might need something else is not yet named (`OI-5`).
- `CO-store-distribution` makes the app package itself the only deployable (`KD-deployment-shape`). Every change that is not in the package needs a new store review to reach visitors.
- `OE-catalog-host` no longer limits release 1.0. The app never connects to the catalog; its data is built from a copy before release (`SI-monnig-catalog`).

## 3. Context and Scope

_Due: Checkpoint 1._

_[One C4 context diagram: your system as a single box, every kind of user, and **every external system** it talks to (email, payment, an identity provider, a client database, an LLM, a file store). An external system discovered halfway through the build is a schedule risk you could have seen at the start._

_Your specification already lists the external systems. Every system named in a software interface (`SI-*`, section 8.3), a communications interface (`CI-*`, section 8.5), or a dependency (`DE-*`, section 2.5) is a box here. A box with none of those behind it is an interface your specification is missing, so add it there too._

_This is your project's one context diagram. Section 4.1 of [vision and scope](../requirements/vision-and-scope.md) holds the first draft: redraw it here in C4, then replace the drawing there with a link to this section, so there is one diagram to keep current._

_arc42 divides context into a **business context** (who and what crosses the boundary) and a **technical context** (the channels and protocols). This diagram is the business context. The protocols go on the arrows of the container diagram in section 5.1._

_The **trust boundary** is not drawn here. You name it in writing in section 8.1, as Project Pulse does._

_Example:]_

```mermaid
C4Context
    title System Context: Monnig Meteorite Gallery Tour App (release 1.0)

    Person(visitor, "Visitor", "Member of the public, in the gallery or at home; includes children and visitors with disabilities")
    Person(maintainer, "Maintainer", "The team now; after hand-off, the person named in OI-5. Updates content and publishes releases")

    System(app, "Monnig Meteorite Gallery Tour App", "Browse, search and read about the collection, tour the gallery, listen to content")

    System_Ext(speech, "Device speech engine", "The text-to-speech built into iOS and Android")
    System_Ext(website, "Gallery website", "monnigmuseum.tcu.edu")
    System_Ext(maps, "Device maps app", "The maps app on the visitor's device")
    System_Ext(stores, "App Store and Google Play", "Distribute the app")
    System_Ext(source, "Old app data and Monnig catalog", "Copy in docs/data; used only before release, never at run time")

    Rel(visitor, app, "Browses, tours, listens")
    Rel(visitor, stores, "Installs the app from")
    Rel(app, speech, "Reads text aloud with")
    Rel(app, website, "Opens the contact page on")
    Rel(app, maps, "Opens the gallery's address in")
    Rel(maintainer, source, "Imports and reworks records from")
    Rel(maintainer, app, "Updates bundled content in")
    Rel(maintainer, stores, "Publishes releases to")
```

Each external system is backed by the specification: the device speech engine by `SI-device-speech` and `DE-device-tts`, the gallery website by `SI-gallery-website`, the device maps app by `SI-device-maps`, the stores by `CO-store-distribution` and `DE-app-store-accounts`, and the old data and catalog by `SI-monnig-catalog` and `DE-monnig-catalog`. Gallery administrators do not appear in this diagram, because release 1.0 gives them no tool. The admin portal is out of scope (`OI-11`), so a content change goes through the maintainer and a new release.

## 4. Solution Strategy

_Due: Checkpoint 1._

_[Three to five bullets: the few moves that shape everything else. arc42 suggests four kinds: the technology you build on, how the system is divided at the top level, how the quality goals in section 1.2 are met, and any organizational choice that shapes the code (who maintains what, what you buy instead of build)._

_Each bullet is one sentence, and it cites what explains it: the key decision in section 9.2 where one exists, and otherwise the quality goal and the building block in section 5 it shapes. Keep it short; the reasoning lives in section 9. A bullet that cites nothing is either not load-bearing, or it is a decision you have not written down yet._

_Example:]_

- **One deployable, the Flutter app, with no server** (`KD-deployment-shape`): the same code runs on iOS and Android (`INT-two-platforms`), and there is nothing to host, pay for, or keep running after hand-off (quality goal 3).
- **Content ships inside the app for 1.0, and only the Content Repository reads it** (`KD-bundled-content`, section 5.2). Moving to Firestore in Spring then changes that one component and nothing else (`KD-firestore`, quality goal 2).
- **Text-to-speech uses the device's own engine through `flutter_tts`** (`KD-flutter-tts`), which costs nothing (`CO-client-funded-services`). Only the Speech component talks to it.
- **Shared state lives in Provider `ChangeNotifier`s** (`KD-state-provider`). A confirmed preference reaches every screen at once (`FR-PREF-apply-everywhere`, quality goal 1), using the approach the team's first-time Flutter developers can learn quickly (quality goal 3).
- **The app is divided by use case area** (Preferences, Speech, Collection, Tour). Each area owns its own screens and rules, so a change to the tour never touches search (section 5.2, quality goal 3).

## 5. Building Block View

_Due: Checkpoint 1. This section is most of what your TA checks._

### 5.1 Containers

_[One C4 container diagram: the separately running or separately stored pieces inside your system box. For most projects that is a front end, a back end, and a database, and sometimes a file store. Name each container's technology. Every external system from section 3 appears again here, attached to the container that talks to it._

_Label every arrow with what it does and the protocol it uses ("Sends confirmations [SMTP]"). Those protocols are arc42's technical context._

_Under the diagram, one or two sentences on **why the system is divided this way**, citing `KD-deployment-shape`. A reader who sees three containers should not have to guess why there are not seven._

_Three containers is a normal answer. If you have more than five, check each one against section 9: which decision, driven by which quality attribute, requires it to run separately?_

_Example:]_

```mermaid
C4Container
    title Container Diagram: Monnig Meteorite Gallery Tour App (release 1.0)

    Person(visitor, "Visitor", "In the gallery or at home")
    Person(maintainer, "Maintainer", "Updates content and publishes releases")

    System_Boundary(sys, "Monnig Meteorite Gallery Tour App") {
        Container(app, "Visitor App", "Flutter / Dart on iOS and Android", "Every screen and every rule; shared state held in Provider ChangeNotifiers")
        ContainerDb(content, "Bundled Content", "JSON files and images in the app's asset bundle", "Meteorites, rooms, sections, displays, visitor information; read-only")
        ContainerDb(prefs, "Preferences Store", "shared_preferences on the device", "This device's visitor preferences; nothing else")
        ContainerDb(favorites, "Favorites Store", "shared_preferences on the device, its own key", "This device's favorite meteorites, as Monnig #s; nothing else")
    }

    System_Ext(speech, "Device speech engine", "iOS and Android built-in text-to-speech")
    System_Ext(website, "Gallery website", "monnigmuseum.tcu.edu")
    System_Ext(maps, "Device maps app", "The maps app on the visitor's device")
    System_Ext(stores, "App Store and Google Play", "Distribute the app")
    System_Ext(source, "Old app data and Monnig catalog", "docs/data; before release only")

    Rel(visitor, app, "Uses", "touch, VoiceOver, TalkBack")
    Rel(visitor, stores, "Installs the app from", "HTTPS")
    Rel(app, content, "Loads content", "Flutter asset bundle, in process")
    Rel(app, prefs, "Reads and saves preferences", "shared_preferences, on device")
    Rel(app, favorites, "Reads and saves favorites", "shared_preferences, on device")
    Rel(app, speech, "Speaks text", "flutter_tts platform channel, on device")
    Rel(app, website, "Opens the contact page", "HTTPS in the device browser")
    Rel(app, maps, "Opens the gallery's address", "maps link, on device")
    Rel(maintainer, source, "Imports records from", "JSON export, before release")
    Rel(maintainer, content, "Edits and commits", "git")
    Rel(maintainer, stores, "Publishes builds", "App Store Connect, Play Console")
```

The whole system is one deployable, the app package: the Bundled Content is compiled into it, and the Preferences Store and Favorites Store are the device's own key-value storage (`KD-deployment-shape`). The three data stores are separate containers only because they are stored separately and change in different ways. Content changes only when a new release ships (`KD-bundled-content`), preferences change whenever a visitor confirms Settings, and favorites change whenever a visitor selects the star in the meteorite view (`UC-DAT-save-favorite`). The Favorites Store is kept apart from the Preferences Store so that no preferences save or reset can overwrite it (`OI-41`). In Spring, Cloud Firestore and Firebase Storage are planned to replace the Bundled Content as a managed service outside the package (`KD-firestore`). They are not drawn here because release 1.0 does not have them.

### 5.2 Use case areas and components

_[One row per use case area in your [use cases](../requirements/use-cases.md), taken from the area column of [traceability.md](../traceability.md) section 1, plus one row per **cross-cutting component** that no single area owns (authentication, notifications, file handling, an integration with an external system). A use case area with no row is a part of your system with no home; a component with no area and no cross-cutting reason is one nobody asked for._

_**Responsibility** is one sentence, what the component owns, not how it works. **Depends on** names other components and external systems, never classes. **Status** is `provisional` until the component has been built through at least one use case, and `proven` after that. At Checkpoint 1 every row is `provisional`; Checkpoint 2 turns at least one to `proven`._

_Project Pulse's component tables also name each component's package. They can because its code exists; yours does not yet, so a row here is a name and a responsibility, and packages come with the design-of-record in week 7._

_Example:]_

| Use case area | Component | Responsibility | Depends on | Status |
|---|---|---|---|---|
| `PREF` | Preferences | Owns the visitor's language, text size, font style, color mode, voice speed and captions setting: their defaults, the first-launch setup, saving, and reset | Preferences Store | provisional |
| `TTS` | Speech | The only component that talks to the device speech engine: reads text aloud in the selected language and at the selected speed, and handles stopping, pausing, skipping and "no voice" | Preferences, Device speech engine, the `audio_session` plugin (call, audio-focus and headphone events) | provisional |
| `DAT` | Collection | Owns browsing, searching, filtering and viewing meteorites, including the on-display list, and the visitor's favorites | Content Repository, Favorites Store, Speech, Preferences, Localization | provisional |
| `TOUR` | Tour | Owns the gallery map, rooms, sections, exhibits, the self-guided tour, and visitor information with its "Plan a visit" link | Content Repository, Speech, Preferences, Localization, Gallery website, Device maps app | provisional |
| `ADM` | _(none in release 1.0)_ | The admin portal is out of scope, and when it is built it will be a separate system (`OI-11`). Until then, content changes go through the maintainer (section 3). | n/a | n/a |
| (cross-cutting) | Content Repository | The only component that reads meteorite and gallery content. In release 1.0 it reads the Bundled Content, and in Spring it will read Firestore (`KD-firestore`). | Bundled Content | provisional |
| (cross-cutting) | Localization | Holds every interface string in English and Spanish (`FR-LANG-*`, SRS §10), so no screen contains literal text | Preferences | provisional |

The Old app data and Monnig catalog appear in no Depends on cell, because no component uses them at run time. The maintainer turns them into the Bundled Content before a release (section 3). The App Store and Google Play are also in no Depends on cell, because they distribute the app and the code never calls them.

_[Check before Checkpoint 1: every area in your use case file appears in the first column, and every external system in section 3 appears in some Depends on cell.]_

## 6. Runtime View

_Due: Checkpoint 2. [One sequence diagram, for the use case your proving slice builds, from the user's action through every container and external system it touches. Leave this section empty until the slice exists; a sequence diagram of code nobody has written describes a guess._

_Draw it as a mermaid `sequenceDiagram`, and name the participants exactly as the containers in section 5.1 name them. If the use case calls an external system, show what happens when that system fails or does not answer; arc42 counts error scenarios among the most useful runtime views. Under the diagram, a sentence or two on anything a reader would not guess from it. Cite the use case by its `UC-*` identifier; do not restate its steps.]_

## 7. Deployment View

_Due: Checkpoint 3. [Filled in once your pipeline exists, after week 11. Three things:_

- _**Where each container runs.** Every container in section 5.1 is mapped to the host, service, or device it runs on, in each environment you have (at least development and production). A table is enough; a diagram helps once there are more than two hosts._
- _**How a change gets there.** From a merged pull request to production: what builds it, what tests it, and where it is released first._
- _**What survives a restart.** Which state is in the database or a file store, and which is lost when the application restarts._

_Section 4.4 of [vision and scope](../requirements/vision-and-scope.md) says who can operate the system and where its users are. Cite it; this section says how the deployment meets it.]_

## 8. Crosscutting Concepts

_[arc42 leaves this section an open list of concepts. This template fixes its first entry, 8.1 Security, because Checkpoint 1 asks for the trust boundary; 8.2 holds every other concept.]_

### 8.1 Security

_Due: named at Checkpoint 1, detailed at Checkpoint 2._

_[Four short paragraphs. The last three each cite the `SEC-*` requirement they answer:_

- _**Trust boundary:** the line between what you control and what you do not. Name the container that is the boundary and what sits outside it (the browser, every external system). Every request that crosses it is authenticated and authorized, and it covers every path your deployable answers, framework endpoints included. Project Pulse's Security & Compliance section shows the shape in three sentences._
- _**Authentication:** how a user proves who they are, and who issues the credential (your system, the client's sign-on, a third party)._
- _**Authorization:** the roles, and the rule for what a user may see beyond their role (a patron sees only their own orders). The second part is where most real breaches happen._
- _**Sensitive data:** what personal or regulated data the system stores, in which container, and which external systems receive any of it. How long it is kept and how it is disposed of are already in section 7.4 of your specification; cite them._

_Secrets (passwords, API keys, connection strings) never appear in this document or in the repository. Say where they will live, not what they are.]_

**Trust boundary.** The boundary is the Visitor App itself, on the visitor's own device. Nothing outside the app can send it anything: release 1.0 has no server, no API, and no incoming network traffic. Only three things leave it, each on the visitor's request. Text goes to the device speech engine, which is on the device. The gallery's contact page opens in the device browser over HTTPS (`SEC-https-only`). The gallery's address, never the visitor's location, goes to the device maps app (`SI-device-maps`). Everything the app displays comes from its own package, which the stores sign. That makes the release pipeline (the repository and the store accounts) the real boundary to protect, because anyone who can publish a build controls what visitors see (`DE-app-store-accounts`, `MNT-handoff`).

**Authentication.** None in release 1.0. Visitors do not sign in (`FR-CONTENT-no-visitor-account`), and there is no administrator tool, so `SEC-admin-authenticated` has nothing to apply to yet. The maintainer's identity is checked by GitHub and the two store consoles, not by this system.

**Authorization.** There is one role, Visitor, and it is read-only (`FR-CONTENT-visitor-read-only`). This is enforced by structure, not by a check. The content is read-only assets inside the package, and the app holds no credential that can write to any content source, because no such source exists in 1.0 (`SEC-no-write-credentials`). No visitor can see another visitor's data, because no visitor data ever leaves its own device. When Firestore arrives in Spring, its security rules must allow public reads only and refuse every write from the app (`KD-firestore`).

**Sensitive data.** None is collected (`DI-no-personal-data`, settled for 1.0 in `OI-16`). The only data the app stores is the visitor's preferences, kept in the Preferences Store, and their favorites, a list of Monnig #s kept in the Favorites Store, both on the device (`DI-preferences-on-device`) and deleted with the app. No external system receives any visitor data. The text sent to the speech engine is gallery content, not visitor data. Release 1.0 has no secrets. In Spring, the Firebase app configuration identifies the project but is not a secret, and any administrator or service-account credential stays out of the app and the repository (`SEC-no-write-credentials`).

### 8.2 Other concepts

_Due: Checkpoint 1, a subsection for every concept in the table below; then kept current, adding the file that shows each rule once code exists and a new concept whenever one appears. [Anything every component must do the same way. Your agent starts every session with no memory of the last, so a convention that is not written here gets reinvented each time. Write every concept now, while each is still cheap to choose; the last column says when a missing one would start to hurt._

_One short subsection each: the rule in one sentence, why, and the file that shows it done right once one exists. Put the one-line instruction in your charter too, citing this subsection, because the charter is what your agent always reads. Project Pulse's Crosscutting Concepts section is a worked example; its headings differ from this template's.]_

| Concept | The question it settles | When it usually bites |
|---|---|---|
| _Error handling_ | _What does a failure look like to the caller, and where is it caught?_ | _The second endpoint_ |
| _Time and time zones_ | _Whose clock decides a deadline, what zone is stored, and can a test set the time?_ | _The first deadline or "submitted late"_ |
| _API conventions_ | _What shape does every response take, and how are endpoints named?_ | _The second endpoint_ |
| _Code conventions_ | _Which libraries and idioms does every file use, and which are banned? (Formatting belongs to a formatter, not here.)_ | _The first file an agent writes_ |
| _Validation_ | _Where is input checked, and which check is the one that counts?_ | _The first form_ |
| _Configuration and secrets_ | _What differs between development and production, and where does it live?_ | _The first deploy_ |
| _Logging_ | _What is logged, at what level, and what must never be?_ | _The first bug you cannot reproduce_ |
| _Persistence and concurrency_ | _Where does a transaction begin and end, and what happens when two people edit at once?_ | _The first shared record_ |
| _Auditing_ | _Who changed what, and when?_ | _The first "who did this?"_ |
| _Testing_ | _Which kinds of test, at which layer, with what data?_ | _The first pull request_ |

Every subsection below is marked **Draft**: it was proposed on 2026-11-30 and the team has not yet agreed to it. Remove the mark when the team accepts a rule, and add "Shown in" once a file follows it. Put the one-line form of each rule in the charter only after it is accepted.

#### 8.2.1 Error handling (Draft)

The Content Repository is the only place that catches a failure to load content. It turns that failure into one typed result. Screens show it with one shared error view that has a retry control (`FR-DATA-load-failure`). A missing field goes through one shared formatter that shows "[NOT INDICATED]" (`FR-DATA-missing-field`). No screen shows an exception's own message. The Speech component does the same for speech: it returns a typed result (`noVoice` or `engineError`) and the screen shows a message in the selected language (`UC-TTS-listen-to-content` 4a, 5a). **Why:** with content bundled, a load failure means a broken asset, which is rare, but the same path has to work unchanged when content moves to Firestore and the network can fail. **Shown in:** not yet.

#### 8.2.2 Time and time zones (Draft)

The app has no deadlines and no clock-based logic. A date of find is stored as the record gives it, which may be only a year, and is formatted for the selected language (SRS §10). Gallery hours are display text in U.S. Central time and are never calculated. **Why:** nothing in release 1.0 depends on the current time, so nothing should read it. **Shown in:** not yet.

#### 8.2.3 API conventions (Draft)

Release 1.0 calls no API. The content files are its interface. There is one JSON file per kind of record (meteorites, rooms, sections with their displays, the gallery map, visitor information), with field names in camelCase as in SRS §7.2. The Content Repository returns typed model objects, never raw maps. The import that converts the old data's field names (`METEORITE_`, `SPECIMEN__`, `ON_DISPLAY`, ...) into these names runs before release, never in the app. **Why:** when Firestore replaces the files, its documents use the same field names, so no screen changes. **Shown in:** `app/tool/build_content.dart` (the import), `app/assets/content/` (the files), `BundledMeteoriteRepository` and `BundledGalleryRepository` (the only readers).

#### 8.2.4 Code conventions (Draft)

- Follow Dart's official style, enforced by `flutter_lints`, and format with `dart format`.
- Shared state uses Provider only (`KD-state-provider`). No second state-management library is added.
- Every interface string comes from the localization files (gen-l10n), never a literal.
- Every color and font comes from the app theme, never a literal (`CO-monnig-branding`, `FR-PREF-apply-everywhere`).
- Every control and image has a semantics label (`USE-screen-reader`).

**Why:** the team is new to Flutter, and an agent starts every session with no memory, so one written way to do each thing keeps screens consistent. **Shown in:** not yet.

#### 8.2.5 Validation (Draft)

Content is checked before release, not in the app. The import rejects any record with no `monnigNumber` or `meteoriteName`, or with a duplicate `monnigNumber`. In the app, parsing a model never throws on a missing or wrongly typed field: the field becomes empty and is shown per `FR-DATA-missing-field` (`ROB-no-crash-on-bad-data`). The only visitor input is search text and filter choices, and the screen that owns each one checks it. **Why:** the old data is known to be uneven (`OI-56`), and a crash in the gallery is worse than a blank field. **Shown in:** not yet.

#### 8.2.6 Configuration and secrets (Draft)

Release 1.0 has no environment-specific configuration and no secrets. Development and production builds differ only in signing, and signing keys and store credentials stay with the account owner (`OI-5`), never in the repository. **Why:** nothing to configure means nothing to get wrong at hand-off. The Firebase configuration will be added in Spring under `KD-firestore`. **Shown in:** not yet.

#### 8.2.7 Logging (Draft)

Use `debugPrint` or `dart:developer` `log` for development diagnostics. Release builds log nothing off the device, and release 1.0 has no analytics or crash-reporting service. **Why:** `DI-no-personal-data` and the store rules for children's apps (`OI-16`); any service that sends data off the device needs a decision first. **Shown in:** not yet.

#### 8.2.8 Persistence and concurrency (Draft)

Content is read-only and loaded once per launch into memory. The full collection is about 3,000 records and about 1.5 MB of JSON (`SCA-full-collection`). Preferences are written to the Preferences Store only when the visitor confirms Settings (`OI-35`), and a write replaces the whole set. Favorites are written to the Favorites Store each time the visitor selects the star, the whole list each time, and only after the write succeeds does the screen change (`UC-DAT-save-favorite` \*a). No preferences save or reset writes favorites. There is one visitor per device, so there are no concurrent edits. **Why:** with read-only content and per-device preferences, there is no shared record to protect. **Shown in:** not yet.

#### 8.2.9 Auditing (Draft)

Not applicable in release 1.0, because no one can change anything at run time. Content changes are git commits to the bundled files, reviewed by pull request, so git history records who changed what and when. **Why:** this becomes a real concern when the admin portal lets administrators edit live content, which is out of scope (`OI-11`). **Shown in:** not yet.

#### 8.2.10 Testing (Draft)

- **Unit tests:** model parsing and the Content Repository, against a small test file that includes empty, oversized and wrongly typed values (`ROB-no-crash-on-bad-data`).
- **Unit tests:** preference defaults, saving and reset.
- **Widget tests:** each use case's main flow and every extension, with a fake Content Repository and a fake Speech component, so tests never call the real speech engine.
- **Manual pass before release:** VoiceOver and TalkBack (`USE-accessibility-standard` oracle), and one iOS and one Android device (`INT-two-platforms`).
- **Full collection:** the `PER-*` checks run against the full collection file (`SCA-full-collection`).

`flutter test` runs on every pull request. **Why:** the use case extensions are where defects hide, and the speech engine and devices cannot run in CI. **Shown in:** not yet.

## 9. Architecture Decisions

_Due: the table and one decision at Checkpoint 1; more as they are made._

### 9.1 Architecturally significant requirements

_[Not every requirement shapes the architecture. The **architecturally significant requirements** are the few that do: quality attributes and constraints where a wrong guess costs a redesign, not a bug fix. Functionality can be delivered by many structures; these are what choose among them._

_Your quality goals from section 1.2 are usually the top rows; cite them by identifier and do not explain them again. This table can also hold what is nobody's goal but still forces structure, such as a `CO-*` constraint._

_List three to six, ranked by importance to your client times difficulty to achieve. Reuse the specification's identifiers, never new ones. **At least one row is a `SEC-*` attribute.** Every system your team builds this year holds some personal data, and if no security requirement appears here, that data's protection was never designed; it will be added later, which is where security bugs come from.]_

| Rank | Requirement | Specification handles | Importance × difficulty | Drives |
|---|---|---|---|---|
| 1 | Accessible to every visitor (quality goal 1) | `USE-accessibility-standard`, `USE-screen-reader`, `USE-text-scaling` | High × High: the standard is not yet chosen (`OI-3`), and every screen must honor every preference | `KD-state-provider`, `KD-flutter-tts` |
| 2 | Content changes without a new release (quality goal 2) | `MNT-content-update` | High × Medium: knowingly not met in 1.0 | `KD-bundled-content`, `KD-firestore` |
| 3 | Maintainable after hand-off (quality goal 3) | `CO-maintainer-stack`, `MNT-setup-docs`, `MNT-handoff` | High × Medium: the maintainer is not named (`OI-5`) | `KD-deployment-shape`, `KD-state-provider` |
| 4 | Same behavior on iOS and Android | `INT-two-platforms` | High × Medium | `KD-deployment-shape`, `KD-flutter-tts` |
| 5 | No paid service without the gallery's approval | `CO-client-funded-services` | High × Low | `KD-bundled-content`, `KD-flutter-tts` |
| 6 | No credential that can change content | `SEC-no-write-credentials` | Medium × Low in 1.0; rises with Firestore | `KD-deployment-shape`, `KD-firestore` |

### 9.2 Key decisions

_[One entry per key decision (`KD-*`), in the form below; it is what the wider industry calls an architecture decision record (ADR). Checkpoint 1 requires exactly one: **`KD-deployment-shape`**, whether your system ships as one deployable or several, and why. Every team makes this decision, and it is where over-engineering usually shows up first. Add others when you make them; do not invent them to fill the section._

_A decision without a **rejected alternative** is not a decision, it is a description. Name what you did not do and why not, so the next person does not redo the argument._

_A decision that turns out wrong is not deleted or rewritten. Mark it **Superseded by `KD-<new-slug>`** and write the new decision as its own entry, so the reasoning behind both stays readable._

_Example:]_

**`KD-deployment-shape`: one deployable, the Flutter app, and no server.** Accepted.

- **Driving requirements:** `CO-store-distribution`, `INT-two-platforms`, `CO-maintainer-stack`, `CO-client-funded-services`.
- **Context:** Visitors install the app from both stores. The gallery has no developer on staff and no approved budget for hosting (`OI-5`). Visitors only read content, and no visitor data is stored anywhere but their own device.
- **Decision:** The system is one Flutter app, built from one codebase for iOS and Android and published to both stores. There is no custom backend. In release 1.0 there is no hosted service of any kind (`KD-bundled-content`). In Spring, a managed Firebase project is planned as the only addition (`KD-firestore`).
- **Rejected:** A custom backend, meaning a REST API server with its own database. It would add hosting cost, a deployment, uptime and security patching, all with no one at the gallery to run them, to serve read-only content that a managed store or the app package can serve directly. Separate native iOS and Android apps were also rejected: two codebases would double the work and break `INT-two-platforms`.
- **Trade-off:** Every change visitors see, content included, has to go through store review until `KD-firestore` is in place. Anything that needs a server later, such as shared favorites, leaderboards or a survey (minutes 2026-11-09 and 2026-11-13, `OI-10`), will need a new decision.

**`KD-bundled-content`: release 1.0 ships its content inside the app.** Accepted for release 1.0; to be superseded by `KD-firestore`.

- **Driving requirements:** `CO-client-funded-services`, `SCA-full-collection`, `ROB-offline`.
- **Context:** No one has approved paying for a hosted database or decided who owns it (`OI-5`), and the team is short on time before the December MVP. The data already exists as JSON in `docs/data`: 3,075 records, 26 of them with descriptions (`OI-56`). Cloud Storage for Firebase now requires the paid Blaze plan. Firestore's free Spark plan allows 50,000 document reads a day, and listing the whole collection once costs about 3,000 reads, so about 16 full loads would use up a day's quota. A 30-student group (`SCA-group-concurrency`) could exceed it in a single visit.
- **Decision:** The meteorite records, gallery structure (rooms, sections, displays), visitor information and images ship as JSON files and image assets in the app package. They are built from `docs/data` before each release and read only through the Content Repository (section 5.2).
- **Rejected:** Firestore and Firebase Storage in release 1.0. That option needs a billing owner nobody has named, and the free read quota is too small. It is deferred, not dropped (`KD-firestore`). Reading the Monnig catalog live was also rejected: it offers no API the team can use (`OI-4`), and the gallery does not control its uptime.
- **Trade-off:** `MNT-content-update` is not met in 1.0, so every content change needs a new release (section 11). In return, the whole app works with no network (`ROB-offline`), loads content without waiting on the network, and costs nothing to run. The app package grows with every image added.

**`KD-firestore`: move content to Cloud Firestore and Firebase Storage in Spring.** Planned; not in release 1.0. It depends on the gallery approving the Blaze plan and naming the project's owner (`OI-5`, `OI-59`).

- **Driving requirements:** `MNT-content-update`, `CO-client-funded-services`, `SEC-no-write-credentials`.
- **Context:** Content has to change without a store release (quality goal 2), and a later admin portal has to edit the same data the app reads (`OI-11`). Nobody can operate a server.
- **Decision:** Meteorite and gallery records will move to Cloud Firestore, and images to Firebase Storage, with the same field names as the bundled files (section 8.2.3). Only the Content Repository changes. Security rules will allow public reads and refuse every write from the app. To keep reads within quota, the app will read each collection once per launch, not once per screen. Offline caching is still not required (`OI-12`).
- **Rejected:** A custom backend (see `KD-deployment-shape`). Keeping bundled content permanently was also rejected, because it never meets `MNT-content-update`.
- **Trade-off:** It adds a hosted dependency with a billing account and quotas that someone at the gallery must own. Availability is then Google's, not the device's (`AVL-gallery-hours`).

**`KD-flutter-tts`: text-to-speech uses the device's built-in engine through `flutter_tts`.** Accepted for release 1.0. This supersedes the answer recorded in `OI-26`, which said text-to-speech would be built into the app.

- **Driving requirements:** `FR-TTS-read-description`, `INT-two-platforms`, `CO-client-funded-services`, `FR-LANG-supported-languages`.
- **Context:** Text-to-speech must read in English and Spanish on iOS and Android. Time before the MVP is short, and no paid service is approved.
- **Decision:** The Speech component calls the device's own engine through the `flutter_tts` plugin, which uses AVSpeechSynthesizer on iOS and Android's TextToSpeech. It uses the device's voice for the selected language.
- **Rejected:** A speech engine bundled with the app. It would not depend on the voices a device has installed, but it needs voice models for both languages on both platforms, makes the package larger, and takes integration time the team does not have before 1.0. It can be reconsidered later. A paid cloud speech service was also rejected: it needs a network, has a running cost, and has no approved payer (`CO-client-funded-services`).
- **Trade-off:** The voice, and whether a Spanish voice exists at all, depends on the visitor's device. The "no voice for the selected language" path in `UC-TTS-play-in-selected-language` 4a is a real case again (`OI-37`). Whether every voice speed works on both platforms has to be tested (`OI-33`).

**`KD-state-provider`: shared state is held in Provider `ChangeNotifier`s.** Accepted.

- **Driving requirements:** `FR-PREF-apply-everywhere`, `CO-maintainer-stack`, `MNT-setup-docs`.
- **Context:** Every member of the team is new to Flutter. Preferences and the loaded content are needed by every screen, and a confirmed preference must change every screen at once without a restart.
- **Decision:** Shared state lives in `ChangeNotifier` classes, one per area that has shared state (preferences, content, speech), provided above the app with the `provider` package. A screen reads that state with `context.watch` and changes it by calling a method. State used by only one widget stays in that widget's `setState`.
- **Rejected:** Riverpod and BLoC. Both are capable, but each adds concepts (providers as globals and code generation, or streams of events and states) that first-time Flutter developers would have to learn before building anything, and this app's state is small. Using only `setState` was also rejected: it would mean passing preferences down through every constructor, and `FR-PREF-apply-everywhere` would be easy to break.
- **Trade-off:** Provider gives less structure as an app grows, and it catches fewer mistakes at compile time than Riverpod. If the app outgrows it, a change of approach is recorded as a new decision that supersedes this one.

## 10. Quality Requirements

### 10.1 Quality requirements overview

_[Section 9 of your [specification](../requirements/software-requirements-specification.md) is the overview. Link it here; do not copy it.]_

### 10.2 Quality scenarios

_Due: one scenario at Checkpoint 2; one per top-ranked requirement in section 9.1 by Checkpoint 3._

_[A quality attribute says how good; a scenario says how you will know. Each one is: a **source** does a **stimulus** in an **environment**, the system gives a **response**, and a **measure** tells you it worked. The measure cites the specification's attribute for its number; it never introduces one._

_**Verified by** names the test, or the repeatable manual check, that shows the measure holds. Leave it empty until that test exists; an empty cell is an honest "not yet verified".]_

| ID | Source and stimulus | Environment | Response | Measure | Verified by |
|---|---|---|---|---|---|
| _`QS-cross-employee-order-denied`_ | _A signed-on patron requests another patron's order by its ID_ | _Normal operation_ | _Refused before any order data is read_ | _Every such request is refused and returns no order fields (`SEC-employee-own-orders`)_ | _An integration test that signs in as one patron and requests another patron's order_ |

## 11. Risks and Technical Debt

_Due: Checkpoint 2, kept current after._

_[**Technical** risks and debt only. Business risks are `RI-*` in [vision and scope](../requirements/vision-and-scope.md); do not copy them here. Project risks, such as a teammate dropping the course, belong in neither document. Seed this list from the technical `RI-*` items and from any [OPEN-ISSUES.md](../requirements/OPEN-ISSUES.md) entry whose answer could change the architecture._

_A **risk** might happen: an external system you have never called, a client dataset you have never seen. **Debt** has already happened: a shortcut you took on purpose and intend to pay back. Each row says how you would find out, or how you would fix it._

_A risk written as a category ("security", "performance") is not a risk. Write the mechanism: what fails, and what that breaks.]_

| ID | Type | What could go wrong, and what it breaks | Mitigation or fix | Cites |
|---|---|---|---|---|
| `TD-content-needs-release` | Debt | Content ships inside the app in 1.0 (`KD-bundled-content`). Fixing a typo, adding a meteorite, or changing gallery hours takes a rebuild, store review and visitor update, so `MNT-content-update` is not met. | Pay back with `KD-firestore` in Spring. Only the Content Repository reads content, so the fix stays in one component. | `MNT-content-update`, `OI-51`, `OI-59` |
| `RISK-no-spanish-voice` | Risk | Text-to-speech uses the device's engine (`KD-flutter-tts`). A device with no Spanish voice installed cannot read Spanish content, and some voice speeds may not work on one platform. | Build and test `UC-TTS-play-in-selected-language` 4a. Check Spanish voices and all four speeds on one iOS and one Android device early in `v0.2.0`. Reconsider a bundled engine if the gap is common. | `DE-device-tts`, `OI-33`, `OI-37` |

## 12. Glossary

_[Domain terms live in your [project glossary](../requirements/project-glossary.md). Link it and add nothing here unless you need an architecture term your team uses in a special sense.]_

---

## Working this document with your agent

_[Delegate: drawing the C4 diagrams in mermaid from your use case list and your specification's interfaces; checking that every use case area has a component and every external system has a component that depends on it; checking that every identifier this document cites exists in the document that owns it; drafting the rejected alternative for a decision you have already made._

_Keep human: the ranking in section 9.1 and every `KD-*`. The decisions are the part of this document your client and the team that inherits this system will hold you to, and they depend on facts about your client that are not in any file._

_**The specific failure to watch for: over-engineering.** Ask an agent for an architecture and it will propose the one it has seen most often in writing, which is built for a company a thousand times your size: microservices, a message queue, Kubernetes, a cache in front of a database that holds ten thousand rows. Every one of those is a real answer to a problem you do not have, and each one adds something that can break at 2 a.m. with nobody to fix it. For every container and every decision the agent proposes, ask which requirement in section 9.1 forces it. If the answer is none, cut it.]_
