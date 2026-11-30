# Meeting Minutes: Monnig Gallery App Team Meeting (Use Case Conflicts and Open Issues)

**Date:** Friday, November 20, 2026, 8:00 AM CT (about 75 min), hybrid (Teams plus in person)<br>
**Facilitator / Notes:** Cody Pinkston<br>
**Attendees:** Cody Pinkston, Bradley Helmholz (virtual), Turner DeMott, Edwin Rodriguez<br>
**Absent:** Tanner Temple (traveling for Thanksgiving), Koen Dolezar

---

## Summary

The team worked through the use case conflicts found at the merge, then went through all the open issues from top to bottom. Most conflicts were resolved by group decision, and many open issues were answered or narrowed. Cody also shared the data recovered from the old app. Cody will update the use cases, glossary and open issues, then move on to design.

## Discussion

### Data from the old app
- Cody got the old app's data working. It is the meteorite collection with descriptions, but only about **26 meteorites have descriptions**. The rest of the catalog has none.
- The old app's repository has a service account key and Google service file committed in it. Cody flagged this as a mistake to avoid in our own repo (no secrets in commits) and may investigate access to the old database later.
- Plan: use what exists to build the MVP; if everything has to be rebuilt, the team will do it (preferably split by section).
- Cody will load the data into a free development database such as Supabase while the team works. The data should live in a database, not in the app, so changes don't require republishing to the App Store and Play Store (nobody will be able to maintain the app after graduation).

### Use case conflicts (decisions)
1. **View favorite / Save favorite:** Store only the **Monnig number** (the meteorite's primary key) and fetch everything else from the database. Minimal caching on the device, since offline use is a rare case.
2. **Reset preferences:** Resets only visual preferences and settings (font size, color scheme, language, etc.) to default. It does **not** clear favorites.
3. **Admin delete (Cody's use case):** Records are never truly deleted. Removing a meteorite moves it to **hidden/archived**, since scientific data should be archived. The "no longer available" display for favorites isn't needed.
4. **3D model vs. pictures:** If a 3D model exists, it takes the place of the pictures at the top of the view page, and pictures can still be viewed. Largely a design decision.
5. **Reading aloud on section screens:** The section screen doesn't need it. The view meteorite/exhibit screen does, with a speaker icon (like Google's definition icons) next to names and descriptions.
6. **Captions toggle:** Kept. It highlights the sentence being read, following along (Bradley's description). Off by default; may land in a later release (1.1 to 1.3) rather than 1.0.
7. **Reset preferences vs. survey:** Reset only sets defaults and does not re-show the survey. Once taken, the survey is never shown again unless the visitor chooses to retake it. Remove the "on next launch" wording.
8. **Duplicate open issue numbers:** Claude will renumber them so there are no duplicates.
9. **Gallery section vs. gallery map:** Home leads to the **gallery map**, then rooms, then sections, then the displays/meteorites. The room/section screens don't need to list meteorites. A visitor shouldn't open a meteorite directly from the map (limited screen space on phones). A separate use case already covers viewing the list of on-display meteorites.
10. **Rooms vs. sections:** The room idea may change to selecting a section directly from the map; this is easy to adjust during design.
11. **"Stop" in the self-guided tour:** The term isn't used; use the room, section, display flow instead.
12. **Settings:** Add a **confirm step** (Bradley agreed) so changes apply after confirming.
13. **Narrate activity:** Not a separate setting. It follows the same pattern as listening to a description (speaker icon). Revisit when interactive features are built.
14. **Reset defaults** also resets captions. The actual default values are still undecided (open issue to add).
15. **On display:** A meteorite assigned to a section or room is on display by default; a database field kept current by gallery administrators. The transcript mentions a conflict number 15 with "no limit," but what it applied to isn't clear. Please confirm.

### Definitions (to add to the glossary)
- **Gallery:** the whole gallery. It has **three rooms**. Each **room** has multiple **sections**. Each **section** holds the exhibits, meteorites and displays.

### Open issues review
- **#1 (main purpose of the app):** Answered in the client meeting: Heather cared most about interactivity, Dr. Mayne about the tour and function. Refer to those notes.
- **#2 (crash-to-Earth interactivity):** Stretch goal, leave open.
- **#3 (ADA standard):** Still unknown.
- **Data source:** Copy of the old app's data plus the Monnig catalog site. May need to re-categorize and redo much of it.
- **#5 (who maintains the app after graduation):** Unknown, must ask.
- **#6 (iOS build and test):** For now Mac owners build and test iOS. A remote Mac will be needed, so flag it to the client. Partly resolved.
- **#7 (gallery tablets):** Monnig is interested but hasn't confirmed.
- **#8 (preferences across launches):** Preferences are kept across launches. Defaults to be decided in a new open issue.
- **#9 (languages):** English and Spanish for 1.0; other languages later. Avoid machine translation if possible; a fluent reviewer would have to come from Monnig.
- **#10 (visitor surveys):** Not in 1.0, close.
- **Gallery administrator:** Only Heather and Dr. Mayne. Admins use a separate portal that touches the same database.
- **#12 (offline):** The full collection need not work offline; always call the database. Load times for the list are still open.
- **#14 (iOS/Android versions):** No answer yet.
- **Photography rule:** Heather doesn't know why the rule exists. The photos are owned by Monnig (or we take them); to confirm.
- **#16 (children):** Children can use the app on their own devices. A survey option may collect data but shouldn't be enforced (children's privacy rules on both app stores). Not in 1.0.
- **#17 (app name):** Close once confirmed with Heather.
- **#19, #20 (accessibility standard):** Not chosen yet.
- **#21 (paragraph breaks in descriptions):** Unknown; many meteorites lack descriptions.
- **#22:** If speech can't resume mid-paragraph, restarting that paragraph is acceptable.
- **#23:** Open.
- **#24:** Mostly open; gallery administrators keep content current.
- **#26 (Spanish voice):** Text-to-speech should be built into the app, so the user's installed voices don't matter. Same for #33 (no device speech engine).
- **#27 (3D scans):** None exist yet, but the gallery has a tool to create them.
- **#28:** Everything on display should have a description, mostly drawn from existing gallery text.
- **#29 (gallery map graphic):** None yet. Take the one from the old app or create a new one.
- **#30:** Sections should be tappable, not just rooms. Zoom and pan are likely out of MVP, so treat the map as a fixed picture for now.
- **#31:** A room screen lists sections; sections show displays and meteorites.
- **#32:** Gallery map is in release 1.0.
- **#34 (voice speed):** Use standard steps (0.75, 1, 1.25, 1.5), no 0.1 increments.
- **#35:** Applies after the confirm step.
- **#36:** One voice is in scope.
- **#37 (language unavailable message):** Open.
- **#38 (3D model for screen readers):** Every model or picture comes with its text description, so no separate description is needed.
- **#39 (favorites):** Saved on device only; no cross-device sync.
- **#41:** Reset preferences does not clear favorites.
- **#42 (captions):** Possibly not in 1.0; off by default; any later narration video won't ship with its own caption file.
- **#43 (display labels show Monnig number):** Leave open.
- **#44:** On-display status comes from a database field kept up to date by administrators.
- **#45, #46:** Pertain to the admin portal; open for now.
- **#47, #48:** Answered by the gallery, rooms, sections, display flow above.
- **#49 (keep "retake setup survey"?):** Left open for the full team. It's cheap to build, but preferences can already be changed, and the new-visitor reset clears everything.
- **#50 (device text already set to large):** Open; check how Flutter handles system text scale.

### Design step
- The design command should be run **per area**, not per use case (one design doc per area, about six).
- Cody will read through the `/design` command by hand, may change it, and may try running it on some use cases over break.

## Decisions
1. Favorites store only the Monnig number; data is fetched from the database.
2. Reset preferences resets visual settings only (not favorites, not the survey).
3. Records are archived/hidden, never deleted.
4. Navigation flow is gallery map, room, section, display, meteorite view.
5. Settings use a confirm step.
6. Text-to-speech is built into the app, with one voice for 1.0.
7. English and Spanish only for 1.0.
8. Captions are off by default and may come after 1.0.

## Action Items

| Owner | Action | Due |
|---|---|---|
| Cody | Update the use cases for today's decisions (including the flow change) and re-enter answers accidentally deleted, then update open issues | Before Monday |
| Cody | Have Claude renumber open issues; add new open issues (defaults, on-display) | Before Monday |
| Cody | Add room/section/gallery definitions to the glossary | Soon |
| Cody | Put the old app data into a development database (such as Supabase) | Soon |
| Cody | Review the `/design` command (per-area designs) and possibly try it over break | Over break |
| Cody | Send Slack reminders, including one before the Monday meeting | 1 to 2 days before Monday |
| Cody | Share the minutes and decisions with absent members (Tanner, Koen) | Soon |
| Team | Confirm with the client: maintenance after graduation, remote Mac, app name, photo ownership, ADA standard, translation review | Next client contact |
| All | Keep Slack notifications on over break | Ongoing |

## Next Meeting
**Monday, November 30, 2026, 8:00 AM.** Some members may join virtually. Review the changes Cody makes and merge them.