# Decisions and open deviations

The user's decisions and the deviations reported to them, word for word from the build plan and the build notes
(both now in `docs/history/`). Don't undo a decision or "fix" a deviation unless the user asks. Add new decisions
here with their date.

## The user's decisions in the build plan (PLAN.md §2, 9 Dec 2026)
1. Source `Clean Quest Log\` (the add-on root, like `Clean Quest Tracker\`), add-on `CleanQuestLog`, local git only.
   Codex reviews through `.claude/hooks/codex_plan_review.py` (claudex-loop isn't installed).
2. The user disables Kerzo. If both are loaded anyway, Clean Quest Log prints one chat notice per session and the
   L key goes to whichever add-on set its override last.
3. The cog opens a compact Blizzard drop-down (MenuUtil) with the 20 idea switches in two groups plus "Turn all on".
   No settings window in v1.
4. Share uses the real share call, enabled only in a group when the quest can be shared; grey otherwise.
5. (After M5, 9 Dec 2026.) The abandon popup stays ours (the mock's), but sits at the top centre of the screen where
   the game's own dialogs appear, not inside the window (4.9); this overrides the mock's position only.

## Later decisions (BUILD-NOTES)
**Show on map** (M3; changed in the in-game check, **the user's decision, 9 Dec 2026**): `ns.ShowOnMap(place)` only
opens the game's world map at the NPC's zone: `OpenWorldMap(Questie.UiMap(zoneID))` (pcall), no toast; "No map
position for name" when there is no map or it can't open. **No waypoint, no TomTom, no route**: the user doesn't
want that yet. The first build set TomTom / `C_Map.SetUserWaypoint` + super-track (PLAN 4.8 line 239, now marked
deferred); in game that made the user's Journey add-on plan a walking route, which they don't want. Waypoints are
deferred to a later milestone the user picks; don't bring them back unasked. The button still shows only when the
giver has coordinates (the mock's rule).

**Questie bridge on QuestieDB's public API** (after M3, the user's request, 9 Dec 2026):
- **Why:** the user asked where the data comes from and whether Questie updates could break us. We read Questie's
  internals (`QuestieLoader:ImportModule("QuestieDB")`), which Questie's own docs don't promise to keep (only
  `Questie.API` is "stable"). QuestieDB 1.1.11 (installed; Questie 12.18.0 keeps its data there since 12.0) has a
  public, versioned API that Kerzo, ShortestPathForever and SkillUpForever already use.
- **Objects:** `Logic.FirstPlace(by, place)`: the first NPC, else the first object (Questie's `Link.lua` 376 and
  Kerzo's `puenteQuestie.lua` 497-507 / 1249-1262 order); items have no place. Used by `Q.Turnin` and the chain rows'
  start / end, so the turn-in line, Starts / Ends and Show on map all work for objects. Deviation from the mock
  (NPCs only): rows "Heroes of Old" (ends at Spectral Lockbox) and "Release Them" (ends at Altar of Suntara) now show
  an Ends place where the mock shows none; `test_chain` pins exactly those.

**The abandon popup at the top centre** (after M5, the user's decision, 9 Dec 2026):
- The user asked why the abandon dialog sat inside the window. Blizzard's own dialog was built first (4 plan and 2
  code rounds with Codex), then dropped the same day at the user's request (relayed from a side chat): back to the
  M5 popup, **restored verbatim** (Buttons.lua and the abandon suite from this session's transcript, the other
  files by reverse edits), with **one change: its place**. It is now a child of UIParent at the top centre of the
  screen, where the game's own dialogs appear (TOP, 0, -`L.pop.top` = 135, as StaticPopup1), DIALOG strata, the
  window's scale; still closed by Esc first and when the log hides. Its size and inner layout still follow the
  mock. No Codex round on the restore (keep it cheap).
- The Blizzard-dialog version (code, tests, notes) is kept outside the repo:
  `%TEMP%\claude\s\406279558694\scratchpad\blizzard-dialog-version\` (may be cleared by the system).

**Working rules** (BUILD-NOTES §1): **One milestone per session** (the user's choice, for cost): finish a milestone,
update the handoff (now `docs/STATUS.md`), then hand the next milestone to a new session. Don't start WoW: the user
tests in the instance they have open.

**The restructure** (9 Dec 2026): `RESTRUCTURE-PLAN.md` §10 holds D1 to D5 (rollback snapshots in
`..\CQL-snapshots\`, approved deletes, this archive, no read-deny rules, runtime items 3 and 5 only) and the user's
instruction to run R1 to R9 unattended with one in-game pass after R9.

**No drop shadow** (the user's decision, 10 Dec 2026): "can you actually just remove it from the add-on, the drop
shadow?" The window has no drop shadow and the cog menu no "Drop shadow" switch (19 switches; decision 3's "20" above
is as it was decided then). Gone with it: `ns.BuildShadow`, `F.shadow`, `F.shadowTex`, `Layout.shadow`,
`Media/Shadow.tga` and make_art's `shadow()`; level L+9 is left free. The mock's `.win::before` shadow (a hollow box
3 / 4 / 3 / 9 units outside the window) showed a light band between the frame and the shadow, and a review page for
fixing it didn't satisfy the user. Don't bring the mock's shadow back, or add another, unless the user asks. An old
`db.ideas.shadow` in saved variables is ignored. The repo before the change: `..\CQL-snapshots\shadow-before\`.

## Open deviations (BUILD-NOTES: reported, not "fixed")
- **From M1:** the cog uses CQT's gear (Kerzo's can't ship; since build 1 a gold glyph on a red square); the search
  box border is Blizzard's art; the elite tag mapping is unchecked in game (161 untagged); the Dash pattern
  is unchecked.
- **From M4:** the divider before "Turn all on" (PLAN lists none); the long-chain title knot sits 4.3 units left of
  the mock's (our fixed content width 380.53, the mock's longchain page has no scrollbar); the drop cap's height
  uses the game's Friz cap (27.0 against the mock's 27.3). Of the four M4 items unchecked in game, the shimmer and
  the shadow are now checked; Read aloud with the rules and switching in combat are not.
- **From M5:** Codex round 2 findings 4 and 5 (above). Codex never said a plain "Go": both rounds were "Go with
  changes" and the round limit (2) is reached.
- **After M5:** the abandon popup sits at the top centre of the screen, not at the mock's (258, 118) inside the
  window (the user's decision; no Codex round on this change).
- **Untested risk:** another session's review found that `MenuUtil.CreateContextMenu` taints gamepad-mode state in
  CleanQuestTracker; our cog menu uses the same call. Not tried here with the gamepad UI on.
- **Answered (9 Dec 2026):** the abandon popup moved from inside the window to the top centre of the screen (see
  "After M5: the abandon popup at the top centre").

M5's Codex round 2 findings 4 and 5, which "(above)" refers to (BUILD-NOTES, "M5: proof"):
4. **Not changed (reported):** accepting a second abandon before the first removal arrives overwrites
   `A.pending`; both quests are abandoned, but the first one's toast and selection move are lost. Needs two
   Accepts inside the server's round trip; the abandon path is the most guarded code, so left as is.
5. **Not changed (reported):** `OpenQuest` on a closed window for the already-selected, still-provisional quest
   reads it twice (OnShow, then the forced select): one extra request and select-read-restore, harmless.

## Themes (THEMES-PLAN.md section 6, the user's answers, 10 Dec 2026)
1. **Classic stays.** Today's look is kept as a fifth theme, `classic`, and is the default setting until a painted
   theme is approved ("go with your recommendation").
2. **Two detail levels per theme.** The user: "is it possible to do the options with their default concepts and
   then do another set which drop the default concepts ... So it'd just be extra options if people wanted like
   different levels of visual fidelity." So each of default, alliance, horde and elune comes as **Full** (the
   concept as drawn, with its extras: lantern, candles, quill, coins, banners, long spikes, leaves) and **Trimmed**
   (extras off, the frame about 15% slimmer).
3. **The XP outline sits inside the bar in every theme, `classic` included.** The user: "I want you to do the dashed
   outline inside the bar for everything." This changes `classic`'s pixels on purpose.

4. **The Default set is approved** (11 Dec 2026). The user: "go off and build what you have right now, and we can
   always change that kind of stuff later if need be." T0 is closed; T1 wires Default (Full and Trimmed) in code.

**T1's build choices** (11 Dec 2026, THEMES-PLAN.md section 8, Codex "Verdict: Go" round 5; the user's to overrule):
- The pick is in the cog menu after "Turn all on": a "Frame" title, Classic / Default, then Full detail / Trimmed
  (greyed in Classic). `ns.db.theme` / `themeDetail` fall back to `classic` / `full`; nothing is built in Classic.
- Full and Trimmed differ only by scale (no extras: decision 2's extras were cut in the 11 Dec consistency pass).
- The art sits over the panes at level +21 (the approved mock draws the left rail over the list's edge); the title
  chrome, the template's title, the close box, the toolbar and the toast go to +22. The NineSlice and the knots hide.
- The drawer skin is **deferred**: the drawer's height varies (about 80-422) and T0's chain border doesn't fit a
  short chain. Its `chain_*` TGAs, and `edge_*`, `xp_cap`, `xp_tube`, `xp_goal_tick`, stay in `Media/Themes/default/`
  unused; the user, 11 Dec: "Keep them for now" (ask again before deleting).
- The closed drawer's tab moves out to the painted edge: +18.7 (Full) / +15.3 (Trimmed); open, it is unchanged.
- The XP bar FINAL is Default's bar (round 5's rules: the blue leaves out a ready selected quest; levelUp lights the
  crest; the selected quest's dashes turn green when it would level you), on P1's footer (bar 771, crest 28 at
  807, 529.2). Classic keeps today's bar with the inset outline (decision 3). No shimmer on the painted bar.
- The ready tooltip's "it's the dashed part" is dropped when no dashes are drawn (the ready XP already levels you).

**GitHub** (10 Dec 2026, the user's request): the repo is pushed to the private `lumi-lightwhistle/clean-quest-log`
(HTTPS remote, like Clean Quest Tracker). This replaces "local git only" in decision 1 above.

## Panes: "P · C0 on frame plate" (11 Dec 2026; `..\CQL-session-prompts\17-build-handoff\BUILD-BRIEF.md`)
1. **Picked.** Flush sections with one 3.4-unit gold seam between each pair; Abandon / Track / Share on a strip at
   the foot of the page; **Close dropped** (the header's x closes); the XP footer bar-only, 46 tall, on the frame
   plate; the level and ready labels moved into a tooltip on the ready (blue) segment; a map-over-chain drawer with a
   rewards tray (milestone 2).
2. **Built on today's frame first** (the user's pick of the milestone, 11 Dec): the sections, seams, plate, strip,
   footer and tooltip, with the panes' tops kept at v 66 under today's toolbar until header-ux round 2 is built, and
   today's XP bar art until the XP bar FINAL is built. The page's text keeps its place (padL 17 + 2.465).

## Build 1: headers (11 Dec 2026; the user's "Yes, build it" for the panes mock P, builds 1 to 3)
1. **The picked header** (header-ux round 2): one header strip on each pane, 22.22 fill + 2.22 gold foot line, the
   panes' tops at v 30.7. List: "All N/M" | "Ready N" tabs, search, the red − / + fold button. Page: "Zone  Level N",
   a "Map" tab at the right end. The cog moves beside the x (red square, gold cog, "Options").
2. **Removed with the toolbar:** the count pill, the "4" ready badge on the book, the toolbar's All button and its
   link button, and the ideas "Tidy toolbar" and "Ready badge" (17 switches now; old saved switches are ignored).
   `ns.BuildBadge` / `ns.RenderBadge` are in `tools/names-removed.txt`.
3. **The three open questions** (answered in the brief): Esc closes the drawer first, then the window (as before);
   the − / + button stays; the page's red "Quest chain · step N of M" line stays a link.
4. **Until build 3:** Map opens and closes today's drawer, and is greyed (with a tooltip) when the drawer can't open
   (no chain, or no Questie). The drawer's tab is hidden, so the wax seal is unseen until the map drawer replaces it.
5. **The book's ring over the header:** the book is lifted above the panes (level +13) and cut to each frame's ring
   hole; in Classic the portrait corner and its gild go with it (+14). Classic also gets a thin gold line above the
   headers, as the painted frame has its own at v 30.4.
6. **Ready filter:** the Ready tab shows only quests ready to turn in, keeps the player's closed zones, and selects
   the first ready quest (log order) when the selected one isn't ready. It is view state (`S.flt`), not saved.

## Build 2: chain and tray (12 Dec 2026; mock P open, builds 1 to 3)
1. **The wider window replaces the drawer.** Map (or the page's red chain line) opens the chain pane inside the
   frame: the window widens by 258 (836 -> 1094) to the right, at once (no tween), its left edge kept; the frame's
   right side (Classic and painted Default Full / Trimmed, baked by `tools/themes/bake.py`) moves out. Shutting puts
   the window back on the anchor it had, unless the player dragged the wide window (then its left / top is kept).
   The sliding drawer, its edge tab, the stone and the wax seal are gone (`tools/names-removed.txt`).
2. **The user's answers:** Esc shuts the pane first, then the window; the page's red "Quest chain · step N of M"
   line opens the pane; only Default matters beyond Classic (Alliance, Horde, Elune and the leather band parked).
3. **Map needs Questie itself** (`ns.PaneCan`: Questie's `API.isReady`, a selected quest, a chain); greyed with a
   tooltip otherwise. The wish (`cdb.drawerWant`) is kept, so the pane comes back when Questie gets ready.
4. **The boxes sit 2.5 left of the brief's**, as P1's outer edges do (the pane x 831.6, w 254.6; the tray under it on
   the frame plate). The map slot (`F.mapSlot`) is 0 high until build 3; its gold foot rule shows only when it has
   height.
5. **Chain rows (option C round 4):** beads, "[lvl] Title", "+XP" (not on done steps), "NPC · Zone"; a click picks a
   step (`S.pick`), a second click lets it go; a new quest resets the pick and the scroll. More than 3 done steps
   fold the done ones (the mock's rule).
6. **The tray** (BUILD-BRIEF §5): chain rewards (XP, steps, reputation summed per faction over every step, the final
   step's items), a picked step, ready to turn in. Items come from the final step's details when the game has read
   them, else from Questie's item index (`Data/QuestieRewards.lua`, built in 2 ms slices); the index can't tell a
   choice from a fixed reward, so its items are labelled "Item" / "Items", never "Choose one". Not built: "an
   objective picked on the map" (build 3).
7. **The "Wax seal" idea is removed** with the tab (16 switches). Unused now and kept until the user says: `Seal`,
   `Chevron`, `PathRing` TGAs and the drawer skin's `chain_*` TGAs.

## Build 3: map (12 Dec 2026; mock P open and BUILD-BRIEF section 4, builds 1 to 3)
1. **The user's answers:** Default theme only; Esc shuts the pane first (as build 2); the map is open by default.
2. **The map spans the pane** (254.6 wide, 169.8 high at the art's 1024 x 683 aspect, its 2.22 rule under it). The
   mock's map is 7.2 narrower and leaves a dark strip at its right (a mock glitch), so the chain rows sit 4.8 lower
   than in the mock. Open deviation.
3. **The game's own art:** the map's art layer (`C_Map.GetMapArtLayers` / `GetMapArtLayerTextures`) and the explored
   overlays (`C_MapExplorationInfo.GetExploredMapTextures`, drawn as Blizzard's `MapExplorationDataProvider`), all
   checked in the Forever UI source; the mock's `art\zone-maps\*.jpg` stand-ins are not shipped.
4. **Pins by Questie's own path, not converted to TGA** (the task said "converted to TGA"): Questie's
   `Icons\LICENSE.md` marks slay, loot, object, complete, available and interact "all rights reserved", so they are
   read from `Interface\AddOns\Questie\Icons\` (as BUILD-BRIEF says) and none is copied. The map needs Questie
   anyway. Open deviation.
5. **Map for any quest once Questie is ready** (`ns.PaneCan` drops "has a chain"): a quest with no chain shows the
   map and "Where to go" (its sub-header reads "Where to go"); Map's greyed tooltip now says "No quest selected." or
   "The map and chain need Questie."
6. **Dungeons** (replaced 12 Dec: entrance zone, see "The test-and-fix pass") show on their own map (`ZoneDB:GetUiMapIdByAreaId`) at zoom 1, not fitted to the art's bounds; their
   label ("X is inside", the dungeon, "Dungeon · entrance in Y") and chips "Inside X" / "Turn in Y". Open deviation.
7. **The fold button (− / +) on every quest**; folded is view state (`S.mapShut`), kept across quests, not saved
   (open after `/reload`).
8. **The page's turn-in icon only where it fits:** the line keeps build 1's one-line rule (key, 5, value); the
   10-unit icon follows 4 after the value only when the line has room, else it's left off and the line is unchanged
   (6184's line in the mock has no room; a wrapped line never has one). The value is the link either way (hover
   colour, "Show on the map"). Open deviation.
9. **Held on the edge:** only the picked step's and the turn-in's pins (the mock's `edge()`); an objective's pin
   outside the folded strip is cut off with the map (its lit area shows the way). The picked place's pin comes first,
   so no "+N" bead hides it; a held pin under a bead has no pointer.
10. **After the independent review (12 Dec):** goals match objectives exact names first, then the longest name
    first ("Wolf Pelt" before "Wolf"), else by index; objectives follow Questie's objects / items / kill credits
    "first" reordering; a chosen zone the quest no longer touches is dropped. **Build 2 changed:** a picked step
    survives a log update (the chain is compared by its rows, not its table, which every model rebuild makes anew);
    it still goes when the rows change or the quest does. Kept on purpose: the art is redrawn on a quest switch
    (cheap, and it picks up newly explored overlays).
11. **Limits:** at most 400 spawn points per zone per objective (`L.map.maxPts`); areas join points within 78 map
    pixels; the arrow redraws every 0.2 s, the art only when the zone, size or quest changes.

## The test-and-fix pass (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\ingame-test-and-fixes.md`)
The user's six bugs, fixed without restyling (the tray, the Map button's look and the XP bar's look belong to the
design round). Findings: `..\CQL-session-prompts\18-test-and-polish\test-findings.md`.
1. **Dungeons:** Questie's dungeon zone IDs have no uiMap here, so a dungeon quest shows its **entrance zone's**
   art (`Q.MapFor`, from Questie's `GetDungeonLocation`) with a door pin at the entrance, the "Inside X" chip and
   the dungeon's name (`GetLocalizedDungeonName`); World map opens the entrance zone. Replaces build 3's item 6.
2. **Smooth wheel** in the list, page and chain: a pixel offset (`S.frac` in the list, whose rows stay pooled and
   are moved, not refilled, until a whole row passes) and an exponential ease of about 0.1 s (`ns.Glide` in
   `App/Lifecycle.lua`). Any other move (search, filter, reveal, the scroll buttons) ends the glide at once.
3. **Row menu** (right-click), the game's `MenuUtil` context menu. Quests: Track / Untrack, Share (greyed in combat
   or when the game can't share), Abandon (the existing popup), Link in chat, Show on map, Show quest chain (when
   Questie has one), Collapse this zone. Zones: Collapse / Expand, Collapse all, Expand all. Also the game's own
   clicks: shift-click tracks; the chat-link modifier with a chat box open links the quest.
4. **Track at the limit** shows the game's red "You may only watch 25 quests at a time." The limit is
   `Constants.QuestWatchConsts.MAX_QUEST_WATCHES` (`MAX_WATCHABLE_QUESTS` is nil in this client).
5. **Reward plates** (XP, money) are the game's `UI-QuestItemNameFrame` as three slices at the item cells' scale:
   joined to the icon, the cells' height, the text 8 in from the icon and centred; 5 between the plates.
6. **XP tooltips:** one owner, the bar's hit area, picks the bar or the ready tooltip by the pointer's x, with 1.5
   units of hysteresis at the ready box's ends; the ready box takes no mouse.
7. **Headers:** one centre line per frame (`L.head.mid`: Classic 11.11, Full 9.17, Trimmed 9.44 down from the
   header's top) for every item; text drops by `L.head.ink` x its size so capitals, not the em box, sit on it; the
   tabs hang from the header's top so their underline stays on the foot line; 6.67 in from both ends of every
   header (the fold button, the Map tab, World map were 0.6, 4.6, 9). The pane's header got its icon.
8. **The Map tab's tooltip** follows a click ("Open the map" / "Close the map").

## Non-goals (v1) (PLAN.md §7)
- No hooks on Blizzard's quest log, world map, micro button or quest links: L, `/cql` and `OpenQuest` open the
  window; everything else opens the game's map as today.
- No resizing; no Kerzo features outside the mock (world quests, party progress, campaigns, nameplates, alts).
- No completed-predecessor fallback in the chain walk (Kerzo adds completed quests whose `nextQuestInChain` points
  at a quest with no pre-links; the approved mock was generated without it). If chains look short in game, adding
  it is a later change with its own tests, kept apart from the mock-parity suite.
- No settings window (cog menu only); English text only; no gamepad.
- No Kerzo art or code; no commits, pushes or GitHub repo unless the user asks.
