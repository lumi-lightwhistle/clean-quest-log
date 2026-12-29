# Decisions: Map mode and the docked map

Map mode and Blizzard's docked map, word for word: the user's words for Map mode, the dock, the looks, our marks and
the quest areas, the quest's places and Show on map.

## Later decisions (BUILD-NOTES)
**Show on map** (M3; changed in the in-game check, **the user's decision, 9 Dec 2026**): `ns.ShowOnMap(place)` only
opens the game's world map at the NPC's zone: `OpenWorldMap(Questie.UiMap(zoneID))` (pcall), no toast; "No map
position for name" when there is no map or it can't open. **No waypoint, no TomTom, no route**: the user doesn't
want that yet. The first build set TomTom / `C_Map.SetUserWaypoint` + super-track (PLAN 4.8 line 239, now marked
deferred); in game that made the user's Journey add-on plan a walking route, which they don't want. Waypoints are
deferred to a later milestone the user picks; don't bring them back unasked. The button still shows only when the
giver has coordinates (the mock's rule).

## Build 3: map (12 Dec 2026; mock P open and BUILD-BRIEF section 4, builds 1 to 3)
Superseded parts: `docs/history/decisions-archive.md`, Build 3: map (items 1-3 and 5-9: the drawn map, deleted 14 Dec, and the page's turn-in icon).

4. **Pins by Questie's own path, not converted to TGA** (the task said "converted to TGA"): Questie's
   `Icons\LICENSE.md` marks slay, loot, object, complete, available and interact "all rights reserved", so they are
   read from `Interface\AddOns\Questie\Icons\` (as BUILD-BRIEF says) and none is copied. The map needs Questie
   anyway. Open deviation.
10. **After the independent review (12 Dec):** goals match objectives exact names first, then the longest name
    first ("Wolf Pelt" before "Wolf"), else by index; objectives follow Questie's objects / items / kill credits
    "first" reordering; a chosen zone the quest no longer touches is dropped. **Build 2 changed:** a picked step
    survives a log update (the chain is compared by its rows, not its table, which every model rebuild makes anew);
    it still goes when the rows change or the quest does. Kept on purpose: the art is redrawn on a quest switch
    (cheap, and it picks up newly explored overlays).
11. **Limits:** at most 400 spawn points per zone per objective (`L.map.maxPts`); areas join points within 78 map
    pixels; the arrow redraws every 0.2 s, the art only when the zone, size or quest changes.

## The test-and-fix pass (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\ingame-test-and-fixes.md`)
1. **Dungeons:** Questie's dungeon zone IDs have no uiMap here, so a dungeon quest shows its **entrance zone's**
   art (`Q.MapFor`, from Questie's `GetDungeonLocation`) with a door pin at the entrance, the "Inside X" chip and
   the dungeon's name (`GetLocalizedDungeonName`); World map opens the entrance zone. Replaces build 3's item 6.

## Map mode MM1: the user's words (14 Dec 2026; `..\CQL-session-prompts\29-map-mode\BUILD-PLAN.md`)
After the map-mode playground (https://claude.ai/artifact/5EdsAPuFKfjUTGp4tQPwkw) the user picked T3's split panel,
built as a second mode with the shortlisted options in the cog to try in game. The plan's record of the user's words:
- "I'm going to build T3, but just the split panel, and I want you to add in these options to our settings. So as I
  can toggle them in game and feel what it's like."
- Options: right (map on the left) and left (map on the right); the split panel; the quest chain as "drawer over the
  map by the list", "drawer over the map far edge" and "tab in the quest".
- "For that whole looks section, each of those options, I'll add them as a setting in the game." "For the map, I want
  you to offer all of those as well as in-game settings."
- Fixed, not settings: panel width 330; map size Blizzard's (701 x 467); panel header ours; title bar ours with our
  buttons on the right, plus Blizzard's bigger-map (maximise) button, and Blizzard's title ("Map & Quest Log",
  Blizzard's plain gold) where ours says "Quest Log".
- "Can you make the height of the XP bar the same as ... we actually have in game": the game's own XP bar, not the
  mock's taller 16-unit strip.
- "What we have currently in the game today, I actually want to preserve as another option of itself ... its own mode
  ... make it Lumi's mode."
- Since changed (the sections below): Lumi's mode, the drawn map, the pane widths and the corner grip are gone, Map
  mode the one layout; the map is Blizzard's own, docked (Option B); its chips and our drawn areas are gone (one
  "Show quest areas with" setting); Swap is a choice beside the split panel; the window is 1046.6 wide, the panel
  still 330; the cog's options moved to the settings window (15 Dec).

## Map mode: the map is Blizzard's own (14 Dec 2026)
- After MM1 the user asked why Map mode's map lacks what Blizzard's has (Questie's pins for every quest, the pulse on a
  pick, scroll-wheel zoom and drag) and whether we could have Blizzard's map natively, keeping our "go to the quest's
  place" on a pick. Offered A (our own map canvas from Blizzard's MapCanvas parts; Questie's pins redrawn by us) or
  B (the real `WorldMapFrame` docked into Map mode's map slot, its quest panel hidden, our panel in its place). The
  user: "Option B". Moving and resizing that Blizzard frame is approved for this (no method hooks or replacements);
  in-game probes come first (protected parts, combat, Esc, maximise).
- Chips: "I don't think we need to have ... the chips" ("Objectives in ...", "Turn in ...") on Map mode's map.
- Built 14 Dec (`UI/Map/MapDock.lua`). Open deviations from the brief, found by the in-game probes (the user has not
  ruled on them yet):
  - No zoom to the quest's place on Blizzard's map: a pick sets the quest's zone (whole) through
    `C_Map.OpenWorldMap`; the user zooms and drags it. Zooming from add-on code left the canvas's scale tainted for the
    session (Blizzard's own zoom reset reads it before writing, so a secure map change never cleans it), and map pins
    shown in combat would then call the protected `SetPassThroughButtons` tainted. No `PingQuestID` pulse (same reason).
  - The map docks as the game last showed it (windowed or maximised: minimising it from here would taint it; how it
    reads its two settings: `docs/agents/quirks/map.md`). With its quest panel open it stays in
    its own place with a note until the panel shuts.
  - Our maximise button: this window and the docked map shut, then the game opens its map on the zone shown as it was
    last shown (maximised, or windowed with Blizzard's own maximise button); miniWorldMap 0 saved as Blizzard's button
    does, so M opens it maximised from then on.
- 14 Dec, the user: "get rid of Lumi's mode completely ... make map mode the default going forward, and just changing
  the layouts within there." Asked how far: the drawn zone map "Delete it" (the slot shows a note when Blizzard's map
  can't come; the pure place rules stay for MM4); pane widths and the corner grip "Delete them" (Map mode keeps its
  fixed size, 1048.3 x 558; its grip between the list and the page stays). Done 14 Dec: the mode switch, Lumi's
  layout, the pane header and page header (with its Map button), the drawn map, the widths, height and corner grips
  and their saved fields (db.widths / height / mode, dropped at load) are gone; the cog has Map mode options only;
  the title knots stay hidden (Blizzard's plain title; the knots, their idea and art removed 16 Dec 2026, the
  user's OK). Three frozen names stay as small functions
  (`ns.SlideDrawer`, `ns.ShowOnMap`, `Logic.DrawerOpen`). The panel's no-chain state (objectives leading) can't be
  reached any more (the drawer needs a chain) and is left for MM3 / MM4 to reuse or remove.

- MM4 built 14 Dec (`UI/Map/MapMarks.lua`): marks of ours on Blizzard's docked canvas, never touching its pins,
  POI buttons or super-tracked blob, nor Questie's (its first default, "Our areas", in the archive). Our marks sit at
  the game's quest-blob level (2007), over the art and fog, under every pin. Questie's markers are the size they are on
  the game's own windowed map (the canvas is at 0.70 in both); Questie's own scale settings change them.
- 14 Dec, the user: "instead of the 2 columns, I would rather go for the swap by Blizzard": asked, the user picked
  "Add swap as a choice": the split panel stays the default; Swap (Blizzard) replaces the list with the quest, Back
  returns. Two columns was never built.

- 14 Dec, the user (relayed from a side chat): "I think we should stay with what Blizzard does and what the de facto
  is. I don't think we should be drawing our own ... maybe we should remove our version of it where we draw our own as
  the default", then "Yes" to removing them (our rings can't always be right: Questie's spawn data has gaps). Done:
  "Our areas", "Soft glow" and "Other quests: dimmed" are gone; the quest on the map is the game's own area where it
  has one (our QuestPOIFrame DrawBlob for the pick, and for a hovered list row) or pins only. Classic quests show no
  area, never a wrong one.

- 14 Dec, the user (relayed from a side chat): "I think we do need to have the glow in there": a hovered list row's
  quest glows on its spawn points again (UI-QuestPoi-OuterGlow per Questie spawn, not for the pick, which stays the
  game's area only); never doubling Questie's own glow (skipped when Questie's alwaysGlowMap is on and the quest is
  its TrackerFocus; read only). (Since 23 Dec 2026 a row marks nothing: `map-light.md`.) The cog tidied to
  the approved groups (Layout, Look, Quest chain, Map, Questie, Quest list) with plainer words; saved names and
  values kept. "Show XP on" became "Show step text on": that setting (db.chainRows) picks the rows with the step line.

- 16 Dec, the user (a voice call, after an in-memory test in game): the map slot is Blizzard's own windowed canvas,
  697 x 465 (MM1's "map size Blizzard's" had been 701 x 467.33), and the docked map takes the window's Scale, so
  docking makes no new zoom levels; "Window shrinks" (4 x 2.33 units) picked over a wider panel. A tracker's click:
  33-51 ms in its frame (was 92-140), none of it a map set.

- 16 and 17 Dec, the user's picks (`..\CQL-session-prompts\40-tracker-ping`, https://claude.ai/artifact/FvtudHKgA3cx3f2ytnFzui):
  a tracker click (`ns.OpenQuest`) pulsed the quest's spots; three soft pulses, the pick's glow lifted meanwhile. **Since 23 Dec
  its places light once, as every ping does: `map-light.md`, "One look for every ping".** Still so: where the game shows its
  pin, one ring on it alone (never two sets); escort ends and extras choose the map; the pick's glow at 70%; voice "Yes": no
  glow of ours while Questie's alwaysGlowMap is on (it glows every quest, not only its focus); then ("Yes"): Back clears our
  glow and what is lit.

## The XP bar in the game's look (14 Dec 2026)
- 14 Dec, the user: the hover showed the game's blue area and our glow together, which was hard to follow. Now one
  setting, "Show quest areas with: Questie / Blizzard / Both", applied the same way to the picked and the hovered
  quest (the pick glows too, a little stronger). The old area / glow / skip checkboxes and the Questie group went
  (db.mapShows, mapHoverGlow, mapGlowSkip cleared at load). Never doubling is automatic: no glow of ours where
  Questie glows its focused quest, no area of ours for the game's super-tracked quest. Blizzard's area alone was
  not made the default: most classic quests have none, while Questie knows nearly every quest's spawns.

## Other add-ons' frames and buttons on the map (29 Dec 2026)
- A friend's quest list was black: Leatrix Maps' "Use simple map frame" lays its backdrop over the map and the game's quest panel, so over our list
  after a tracker's click. The user: "we need this to work regardless of what add-on people have, as much as possible."
- **Frames** (`UI/Map/MapGuests.lua`): whatever another add-on hung on the map that covers our window beside the map is out of the way while our log has the
  map, whoever made it, and back as it was after. No message: "I don't think we need to have those informational messages". Icons, buttons and layers on the
  map stay. The game's coordinates, which Leatrix has in its footer, stay at the map's foot. Settings > Map: "Hide other add-ons' map frames", on.
  A menu, list or dialog of theirs (strata DIALOG and up) may lie over us, and one placed anew is looked at afresh (the review of 1.6.0).
- **Buttons** on our title bar (`UI/Map/MapTray.lua`), the user's pick "D" of four pictures: one red button before the cog, there only when there are any, and a
  small tray with the add-ons' own buttons in it. Not Questie's, nor any on the map itself. Once, a tip under it: "Leatrix Maps' buttons are in here" ("Your map
  add-ons' buttons" for more than one, or one the game can't name).
  Same day, with MapUtils too: a press in a menu one of them had opened shut the tray and the menu. The user: "Should we just leave it open until they
  actually manually close that button ... I don't want something complicated." So only our button, or the window, shuts it.
  Same day, the pick "A" of three: a row for each add-on, its name before its buttons and a thin line between two; "Other" last, for one the game can't name.
  Mapster's (a long one with a word on it, on the title of the map's border) too, the same evening: its row is as wide as it needs, the others' stay narrow.
- Not ours: Mapster (1.14.0) neither moves nor sizes the maximised map; the same with our log off (seen in game, 29 Dec).
- **The map's own size** (`UI/Map/MapDockPut.lua`): maximised, then L: "the map seems to break". MapUtils has a size and place of its own for the large map and
  set them over ours at every change, so the large map lay over our log. Ours are now set last, in the same frame, whoever answers; the add-on's come back with
  its map. Shut, the map no longer keeps our slot's corner for its own place.
- **The path**: Leatrix hides the game's bar, whose buttons take our path's clicks; then our own do (`MapPath.lua`). No list of neighbours then: it is the game's.
- Turned down: our list in a layer over the map (hiding is enough), a map of our own (loses every add-on's icons), a part for Leatrix alone.
- Can't be helped: a window of another add-on's that isn't hung on the map, only laid over it.
