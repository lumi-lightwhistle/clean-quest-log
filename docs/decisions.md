# Decisions and open deviations

The user's decisions and the deviations reported to them, word for word from the build plan and the build notes
(both now in `docs/history/`). Don't undo a decision or "fix" a deviation unless the user asks. Add new decisions
here with their date.

## Index by area
The sections below (and their numbered items or bold lead-ins) that concern each area of `docs/areas.md`.
- **Frame**: "Panes: P · C0 on frame plate"; "Pane sizes and long titles" (widths, the lock, the corner, Edit Mode's
  blue); "The painted theme removed, the XP bar rebuilt" 1; "Later decisions": **No drop shadow**; history:
  "Themes", **T1's build choices**.
- **Header**: "Build 1: headers"; "Design round build C: the Map tab B1 and the pane's header"; "The test-and-fix
  pass" 7, 8; "Pane sizes and long titles" (the search at the header's left); "Open deviations": **From M1**.
- **List**: "The quest list matches Clean Quest Tracker"; "Design round build B" 2; "The test-and-fix pass" 2-4;
  "Pane sizes and long titles" (M1, long titles); "The painted theme removed" 5 (the list's left edge).
- **Page**: "The test-and-fix pass" 5 (reward plates); "Build 3: map" 8 (the turn-in icon); "Open deviations":
  **From M4** (the drop cap).
- **Footer / XP bar**: "Panes: P · C0 on frame plate"; "Design round build D: the XP bar"; "Footer round F6";
  "The chain pane" 9, 11; "The painted theme removed, the XP bar rebuilt" 2-4; "The XP bar's intervals and square
  ends"; "The test-and-fix pass" 6.
- **Chain pane**: "Build 2: chain and tray"; "Design round build B" 1, 3; "Design round build C" 4; "The chain pane:
  the whole chain, the party, the step's objective, Esc"; "The chain's beads and rail"; "Later decisions": **Show on
  map**.
- **Zone map, no-chain objectives**: "Build 3: map"; "The test-and-fix pass" 1 (dungeons); "Design round build A" 4, 9.
- **Selection panel, tabs**: "Design round build A: the selection panel P3"; "The chain pane" 8, 10, 12; "The chain
  panel's tabs".
- **Popups**: "Later decisions": **The abandon popup at the top centre**; "Open deviations": **From M5**, **After
  M5**.
- **App lifecycle, keys**: "Quest requests from trackers open this window"; "Scrolling and the first open"; "The
  chain pane" 5 (Esc); "Build 1: headers" 3 (Esc).
- **Data, Questie**: "Later decisions": **Questie bridge on QuestieDB's public API**; "Build 2" 3 (Map needs
  Questie); "Build 3" 4 (Questie's pins).
- **Settings, ideas**: "The user's decisions in the build plan" 3; "The cog menu: step XP switch, idea groups gone";
  "Open deviations": **From M4** (the divider), **Untested risk**.
- **Everywhere**: "The type scale "Six""; "The cleanup"; "Non-goals (v1)"; "Later decisions": **Working rules**,
  **The restructure**; **GitHub**.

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

**The restructure** (9 Dec 2026): `docs/history/RESTRUCTURE-PLAN.md` §10 holds D1 to D5 (rollback snapshots in
`..\CQL-snapshots\`, approved deletes, this archive, no read-deny rules, runtime items 3 and 5 only) and the user's
instruction to run R1 to R9 unattended with one in-game pass after R9.

**No drop shadow** (the user's decision, 10 Dec 2026): "can you actually just remove it from the add-on, the drop
shadow?" The window has no drop shadow and the cog menu no "Drop shadow" switch (19 switches; decision 3's "20" above
is as it was decided then). Gone with it: `ns.BuildShadow`, `F.shadow`, `F.shadowTex`, `Layout.shadow`,
`Media/Shadow.tga` and make_art's `shadow()`; level L+9 is left free. The mock's `.win::before` shadow (a hollow box
3 / 4 / 3 / 9 units outside the window) showed a light band between the frame and the shadow, and a review page for
fixing it didn't satisfy the user. Don't bring the mock's shadow back, or add another, unless the user asks. An old
`db.ideas.shadow` in saved variables is ignored. The repo before the change: `..\CQL-snapshots\shadow-before\`.

## The cleanup (13 Dec 2026; `docs/CLEANUP-PLAN.md`, report https://claude.ai/artifact/Bf3b7NTm8HVctPemW5Cdoe)
The user said yes to every behaviour change (B1-B7) and every delete (D1-D9, D2b) of the plan: "can you just do all
of C, all of B and D? Just do everything in like one go". So, overriding the "kept until the user says" notes below:
the 8 old textures (Seal, Chevron, PathRing, DungeonIcon, BeadDone, BeadCurrent, BeadNext, PathDot), `ResizeArrow`
and `CursorBlank`, `Cog.tga`, the painted themes' unused TGAs, sources and scripts, the hidden classic XP bar and the
unused names (D5, D6, D8, D9) are deleted; the "End caps" and "Shimmer" switches go (B2); the dead `triggerEnd` branch
goes (B3); the XP dashes may march as an animation if it looks the same in game (B4); `/cql perf` if the client has
no add-on profiler (B5); rebuilds only on change with their own triggers (B1); map art keyed by the explored areas
(B7); a local commit per milestone (B6). The milestones run back to back on branch `cleanup/c1-c9`.
Outcome (14 Dec, in game): this client has no `TextureCoordTranslation` animation, so B4 stays undone (the march as
before); it has `C_AddOnProfiler`, so no `/cql perf` (B5).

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

## Themes (docs/history/THEMES-PLAN.md section 6, the user's answers, 10 Dec 2026)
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

**T1's build choices** (11 Dec 2026, docs/history/THEMES-PLAN.md section 8, Codex "Verdict: Go" round 5; the user's to overrule):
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
   joined to the icon, the cells' height, the text 8 in from the icon and centred; 5 between the plates. Replaced by
   medallions and ink rows (the rewards round, 14 Dec 2026, last section); Blizzard's block keeps its own.
6. **XP tooltips:** one owner, the bar's hit area, picks the bar or the ready tooltip by the pointer's x, with 1.5
   units of hysteresis at the ready box's ends; the ready box takes no mouse.
7. **Headers:** one centre line per frame (`L.head.mid`: Classic 11.11, Full 9.17, Trimmed 9.44 down from the
   header's top) for every item; text drops by `L.head.ink` x its size so capitals, not the em box, sit on it; the
   tabs hang from the header's top so their underline stays on the foot line; 6.67 in from both ends of every
   header (the fold button, the Map tab, World map were 0.6, 4.6, 9). The pane's header got its icon.
8. **The Map tab's tooltip** follows a click ("Open the map" / "Close the map").

## Design round build A: the selection panel P3 (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\design-round\BUILD-PICKS.md`)
The user's picks: **P3 Card**, the XP as the game's XP icon with a white number, **no** level/difficulty chip, the
dungeon tag as a chip. Built 1:1 from `site/dr.js` `model()`, `P3()` and `panel()`; Codex review owed after 16 Dec.
1. It **replaces build 2's rewards tray and build 3's "Where to go"**, at the foot of the chain pane: 150 high on the
   footer's foot (sec.b0), a gold seam above it across the pane; the chain's scroll area ends at that seam
   (`F.trayLift`, 104). The footer's seam stops at C2 while the pane is open (the panel runs down beside it).
2. **Grows only when its lines need it**, as the mock's `Math.max(H0, r.H)`: a dungeon chain with items and "Leads
   to" is 152, a dungeon objective with items 164; everything else stays 150, so the chain doesn't jump.
3. **States**, in this order (Logic.Tray): a picked step, a picked objective (map pin), the turn-in ("end"), the quest
   with no chain, the chain's rewards. Picking a place stays on the map's pins; the "Where to go" rows are gone.
4. **No chain**: the panel runs up to the map's foot; "Objectives" (N of M done), each goal with its count and a
   4-high bar, then the card. A quest with no goals and no objective text gets the card alone.
5. **Items**: 30-unit buttons, the game's `WhiteIconFrame` tinted by quality, `ButtonHilight-Square` on hover, the
   stack count, the game's tooltip (`SetQuestLogItem` for a logged quest's items, else `SetItemByID`). "or" only
   between choose-one items (the mock put it between every item; it never had fixed items beside choices).
6. **Chips**: "Dungeon · <instance>" (also "Raid · <instance>") with `DungeonIcon`; "Group" with `EliteIcon` for an
   elite quest with no type tag (as the list's icons).
7. **Money and reputation**: money as the game writes it (`ns.MoneyText`, coin icons); reputation from Questie, on
   the chain and on the quest's own states (the mock showed it on the chain only; the brief asks for both).
8. **Not as the mock** (the client can't): the badge's letter spacing (no tracking in FontStrings) and the italic
   "or" (no italic Friz). Bars: `UI-StatusBar` tinted `C.barFill` (Blizzard art first) for the mock's gold texture.
9. **After the in-game check** (the user's "Yes, fix both", 12 Dec): with no chain, a goal's row picks its place as
   the old "Where to go" rows did (`ns.PickPlace`; again lets go; the picked row keeps the hover light), so a dungeon
   quest's objectives can be picked without a pin. Each reputation gets its own line (right of the items under the
   money, or after money and the first one), never cut off; past two lines right of the items the card grows 14.5 a line.

## Design round build B: XP in the chain rows and the quest list (12 Dec 2026; `BUILD-PICKS.md` build B)
The user's pick: **the game's XP icon and a white number** in both, as the panel shows it (playground switches
`cxp=icon`, `lxp=icon`; mock `dr.js` `xpAs()` / `xpMark()`, `dr.css` `.xpw`). Codex review owed after 16 Dec.
1. **Chain rows**: `Interface\Icons\XP_Icon` 12 square, 2.5 before the number (11, `C.xpWhite`, no "+"), the
   number still 6 from the row's right and 3.8 down; the icon is centred on the number. Done rows show neither.
2. **Quest list**: a ready quest's right text is the number (11.5, white, no "+") after the same 12 icon and 2.5 gap;
   the row's right-hand width counts the icon, so the type icons and the title's room move left by 14.5 less the
   "+" (8.75 in the test stub). `Logic.RightText` returns a third value, `isXP`. A ready quest with no XP keeps its
   tag word in ice blue, as before (no icon).
3. **The title's room** stays the mock's 52 (`L.chainRow.title.room`) and grows only when a long number and its icon
   would come within 4 (`L.chainRow.xp.clear`) of the title: the mock's room was set for "+N", not the icon.
4. Not touched: the XP bar's "+N" texts (build D), the Map button (build C), the map beads' "+N" (a count of places, not XP).

## Design round build C: the Map tab B1 and the pane's header (12 Dec 2026; `BUILD-PICKS.md` build C)
The user's picks: the Map button **B1 Tab** (playground `m=B1`), and **no** map icon before the zone in the chain
pane's header (`mapico=0`: it repeated the lit Map tab). Mock `dr.js` `MAPSEG.B1`, `dr.css` `.drB`, `.hovbg`,
`.hl.on.hov`; renders `design-round\renders\map\B1_*.png`. Codex review owed after 16 Dec.
1. **The Map tab** keeps build 1's tab (the map scroll icon 13, "Map" 12, lit 2 % to 15 % gold and underlined while
   the pane is open) with B1's changes: **no rule before it**, `pad` 7.2 each side (`L.pageHead.map.pad`), and a
   **hover state**: shut, a white fill 0 % to 6 % and the label #f0e6c8; open, the gold fill 5 % to 22 % and the label
   #ffe46b (`C.headOnHover`); the underline only while open. Greyed (no Questie, no quest), it takes no hover fill.
   No gold line bridges into the pane's header (that was B2).
2. **Not as the mock: the tab ends 6.67 from the header's right end**, the test pass's inset for every header's last
   item (item 7 of the test-and-fix pass), where the mock's B1 ran flush to C2 (the mock predates that inset).
   **Changed by the user, 12 Dec** (after the in-game check): the tab is flush to C2 as the mock's B1
   (`L.pageHead.endGap = 0`); the 6.67 inset stays for the headers' other end items (the fold button, World map).
3. **Greyed** stays the header's off colour #6f695e with the icon desaturated at 60 %, as before; the mock greyed the
   whole tab (grayscale, 62 %), a neutral grey about #767676.
4. **The pane's header**: the map icon and its 5.6 gap are gone (`L.wing.icon`, `iconGap` removed); the zone starts
   6.67 in, as every header's first item.
5. The cog's builder moved from `UI/Header/Toolbar.lua` to `UI/Header/TitleBar.lua` (`ns.BuildCog`, still called
   last by `ns.BuildToolbar`, so the build order and the frame tree are unchanged) to keep Toolbar.lua under 400 lines.

## Design round build D: the XP bar (12 Dec 2026; `BUILD-PICKS.md` build D)
The user's picks: the look **X3 Ice**, the level moment **as they changed it**, the bar's text **on hover (R4)** and
the tooltip **T1**. Mock `dr.js` `LOOKS.X3`, `DRV`, `ctext`, `tipLines`; `dr.css` `.march`, `.glint`, `.lsweep`,
`.cpulse`; renders `design-round\renders\tip\T1_*.png`. The marching dashes are the user's own ask, so they override
the "no looping glints" rule for the dashes; the motion stays calm. Codex review owed after 16 Dec.
1. **Painted themes only** (the XP bar FINAL, `UI/Footer/XPFinal.lua`): the design round drew that bar. Classic's
   bar, its "+N" line and its two tooltips are unchanged.
2. **X3 Ice**: the ready part is `xp_fill_i`, cut from the mock's `dr_b_ice.png` (hud_b's luminance recoloured) by
   `tools/themes/xp_final.py`. The selected quest's dashes are 1.7 wide, 3.6 on and 2.4 off, `#dff8ff`, over
   `rgba(98,211,239,.24)` (green when it would level you: `#b6ff9e` over `.42`). Their long edges march toward the
   crest, one period every 2.4 s, by scrolling the `xp_dash` tile's texture coordinates in one OnUpdate (`F.xpf.fx`)
   that is set only while something moves and, as every OnUpdate, runs only while the bar shows. A calm glint (a
   34-wide band, `rgba(220,235,255,.42)`, added) crosses the ready part in the first 11 % of every 9.6 s.
3. **The level moment** (ready XP enough to level): the ready part is plain green from the start (no fade or change
   from the ice); one soft band 46 wide (`rgba(230,255,210,.55)`) sweeps across it in 1.6 s of every 8 s, eased
   (cubic-bezier(.45,.05,.35,1)); the crest stays lit (halo and core, as before) and warms once as the sweep lands
   (`xp_pulse`, opacity .25 to .85 at 23 % and back by 36 %). No boundary glow, flare or flashing.
4. **R4**: the centre text shows only while the pointer is on the bar, on a soft dark plate (`rgba(8,6,4,.8)`, 13
   past the text each side, its ends fading over 9). It appears at once; the mock faded it in over .12 s.
5. **T1**: one tooltip for the whole bar (`Logic.XPTip5`, `ns.XPTooltip5`): "Level N" and the XP, a mini bar,
   Earned, Ready to turn in · N, the selected quest, a rule, then "After turning in" / "Then to level N+1" (or "Turn
   them in to reach level N+1"). The part under the pointer (earned, ready, the selected quest's dashes) is lit and
   opened up: earned adds "P% of level N · M to go", ready lists its quests largest first, the selected quest adds
   "Selected · done, hand it in / not done yet [· it would level you]". One owner, `ns.XPHover`, now takes a list of
   parts: the part the pointer was on is tested first, 1.5 wider, so every edge keeps the test pass's hysteresis.
6. **Not as the mock** (the ready-XP part superseded 12 Dec, see "The chain pane" item 9): the ready XP and its
   count are the bar's (a ready selected quest is the dashed part, not
   in "Ready to turn in", as the FINAL tooltip had it; the mock counted it in both). The opened-up lines are indented
   with four spaces and keep the tooltip's font size (the mock: 12 units and 10.5). The mini bar (180 tooltip pixels)
   is flat strips without the mock's thin grey edge; its selected part is the mock's dashed fill as a flat colour.
   The lit row's light is our own frame over the tooltip (nothing is added to GameTooltip). The notch round the
   crest's point and the dashed diamond are redrawn at X3's stroke and dashes but stand still (the mock marched them).
7. `xp_fill_b` is no longer used; deleted at the user's word (12 Dec), with `xp_notch` and `xp_diamond`.
8. **Changed by the user, 12 Dec, after seeing it in game** (the dashes looked jittery; the hover plate unwanted):
   - R4's plate is gone: the centre text just shows on hover and hides off it (`C.xpfPlate`, `L.xpf.plate` dropped).
   - The dashes are a little bigger (4.2 on, 2.6 off, 1.9 wide; `L.xpf.dash`, `.period`) and run along the top,
     round the right end and back along the bottom, one period every 2.3 s (was 2.4): none at the left end, where
     the fill before goes on. The right end's corners are arcs of radius 3 (`L.xpf.round`; at the crest the notch's V,
     its corners radius 1, under the crest's frame), and the fill's right end is rounded to match (`xp_ghost_cap`).
   - The jitter was the 64-texel tile shrunk into about 11 pixels and only the long edges moving. The tile is now 16
     texels (8 tall, the stroke the middle 4 rows), and the path (`Logic.RoundPath`, open) is laid in pieces, each an
     ordinary texture whose texture coordinates run the tile along it (`Logic.Stripe`, wrapped along, clamped
     across), all scrolled together, so the dashes flow unbroken round the corners. Line regions were tried first:
     this client draws short slanted lines as specks or not at all, so the corners vanished.
   - The user then saw the bottom row a pixel thinner than the top: each row's box met the pixel grid on its own.
     The stroke is now a whole number of screen pixels and the two rows a whole number apart, inset alike (under half
     a pixel) from the fill's edges (checked in game at 4K: both rows 3.0 px, same sub-pixel phase).
   - `xp_notch` is no longer used (deleted, item 7).
   - When the selected quest would level you (the crest not lit), the crest's diamond moves with the bar (the user's
     pick of the options, "flowing + breathing"): its dashes go round it clockwise on the bar's beat (a whole number
     of dashes round it, corners radius 1) and its green fill breathes from 0.6 to 1.4 times `C.xpfDiamond`'s opacity
     and back once a beat (`L.xpf.breath`). The path code lives in `UI/Footer/XPDash.lua` (`ns.XPStroke`,
     `ns.XPDashPath`, `ns.XPDashMarch`), shared by the bar and the diamond; `xp_diamond` is no longer used (deleted).

## The quest list matches Clean Quest Tracker (12 Dec 2026; the user's eight asks, via the panel/Map/XP session)
The list's rows now agree with CQT v0.10.1 (read from its code: `Tracker/Tracker.lua` `T.TypeLetter`, `T.Title`;
`Tracker/Progress.lua` `Q.CompleteColor`; `UI/Frame.lua` `F.Scroll`; `Core/Core.lua` `Motion`). No Codex review
(none until 16 Dec).
1. **Level tag with type letter**: `[59D]` dungeon, `[59R]` raid, `[59+]` group (`Logic.TypeLetter`, `Logic.RowTitle`),
   CQT's rules exactly: the game's quest tag ID (81 D; 62, 88, 89 R; 1 +), else `isElite` with no tag is +; other
   tags (PvP, class, escort...) none. The snapshot now keeps `q.tagID`. A complete quest's title ends in
   " (Complete)", the game's `COMPLETE` string, as CQT's `T.QuestName` (the user asked for "(Completed)"; CQT's
   wording kept so the two agree).
2. **Title colours**: a complete quest (`q.ready`) in CQT's finished green `#1aff1a` (`C.done`); else the game's
   difficulty for that quest ID (`C_PlayerInfo.GetContentDifficultyQuestForPlayer` + `GetDifficultyColor`), as CQT;
   `ns.QuestTitleRGB`. Row light's hover and selected band use the same colour.
3. **Left slot = chain only**: the ready ("?") icon is gone; the slot shows `ChainLink` (13, centred in the 14.4
   slot) when Questie has a chain for the quest, whatever the Type icons idea; the right-hand chain icon is gone.
4. **No objective count** ("0/10") in the right column.
5. **No instance icon** (and no "Dungeon" / "Raid" word with Type icons off): the letter replaces them. PvP's icon
   stays. Then, at the user's ask, **no group (elite) icon** either, nor the "Elite" word with Type icons off: the
   `+` says it. The page's "Group" chip is untouched.
6. **Quest XP in the list is a setting**, "Show quest XP in the list" under "Quest list" in the cog's menu
   (`db.listXP`, **off by default**, not an idea, so Turn all on leaves it); on, build B's look (XP icon + white number).
7. **The thumbs drag** (the list's, then at the user's report the page's and the chain pane's too): each was a bare
   texture, which takes no mouse, so nothing handled a drag. `ns.ThumbDrag` (App/Lifecycle.lua) lays a
   mouse-enabled grip over a thumb (`F.listGrip`, `F.pageGrip`, `F.drawerGrip`; shown with it, `ns.ShowGrip`); a
   left drag moves the pane directly (no glide), the pointer's travel along the track mapped to the pane's, clamped;
   it ends any glide (`ns.StopGlide`). The grip is ApplyLevels' one exception: its parent's level + 4 (`raise`, kept
   by `ns.SetTreeLevel`), over its pane's rows and buttons and under the seams.
8. **Smooth wheel as CQT's**: a notch runs 0.2 s from where the list is to its target, easing out
   (1 - (1 - t)^3); notches during it add up into one new run (`ns.Glide`'s optional duration; the page and the
   chain keep their 0.1 s exponential glide). One OnUpdate, only while gliding; range and clamping unchanged.

Not as CQT, on purpose: CQT's fallback with no content-difficulty API (or its difficulty colours off) is a flat
gold; CQL falls back to the level's colour (`GetQuestDifficultyColor`, then `Logic.DifficultyRGB`), as before. The
level number stays the log's `info.level` (CQT prefers `info.difficultyLevel`; the same for non-scaling quests),
so the list and the page agree. CQT's colours are user settings; CQL uses their defaults. Complete means
`IsComplete` or `ReadyForTurnIn` (CQT: `IsComplete`).

## Footer round F6: the XP bar inlaid in the lip (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\footer-round\`)
The user's ask: take back the XP bar section's height for the description box and make the bar part of the window's
bottom edge. Canvas https://claude.ai/artifact/AyhTvQtWzMaMrCbrS7cTrZ; the user picked **F6 "Inlaid in the lip"**,
then (round 3) "make the glyph flush with the right edge, try and maintain current day sizes".
1. No rim and no footer band: the panes end at sec.bot 535.2 (list and page +32.4); the footer seam is the
   channel's top edge; the footer is the 13.6 band down to the lip (its plate stays under the channel).
2. The channel keeps today's 12, resting on the lip (538.6 to 550.6), from under the left claw (14.5), its left end
   rounded (a circle-masked cap); the crest keeps today's 28, centred (813.5, 544.6), flush with the right claw.
3. Classic too: asked what Classic should do, the user picked "Same as Default": every theme draws the XP bar FINAL
   (Default's art). Classic's old bar is built but never shown (ns.RenderXPClassic draws it for the tests); its
   ideas End caps and Shimmer now change nothing on screen (Spark still does, on the inlaid bar).
4. After the user's first look in game ("Some clipping"): the footer seam crossed the crest and the frame's bottom
   rail hid its lower point, so the bar's top layer (crest, glows, centre text, hit frame) sits at L+22, over the
   seams and the frame art, as in the mock.
5. With the Map pane open the user asked "It should go up to the seam no?", after "Shouldn't stretch, should remain
   the same width and not intersect into the quest chain panel": while wide, the notch's point and the crest sit
   L.xpf.open further right; first 1.8 (the point on C2's gold line), then, asked which gaps to close, "Crest into
   the seam": 4.1, so the point covers the seam up to the chain pane's edge (831.6) and stops there. The left end
   stays under its claw; shut is unchanged.
6. Then: "The expbar shift when opening map - it should not shift at all. Should remain the same - can you move it
   even MORE right": one place, open or shut, no L.xpf.open; the crest's point at 831.6 (the chain pane's edge, so
   no further), fill bw 789.1, crest x 817.6. Shut, the crest lies over the right claw's inner edge.

## The chain pane: the whole chain, the party, the step's objective, Esc (12 Dec 2026)
The user's asks, relayed by the design-round session: "see the full quest chain ... maybe a toggle on or off", "a
party icon with the number of people in your party who are on whatever stage of that chain, but concise enough that
it fits", the step's objective in the box below, and "remove the 'Leads to' section ... it's redundant. Leave 'This
step gives'".
1. The whole chain, always. First built as a cog switch ("Show the whole chain", off by default); in game the user
   found it "doesn't do anything": the chain merged same-titled steps into one row (the mock's rule; Crown of the
   Earth is 8 quests, steps 4-11, one row), so three done steps plus that row was all there was. Then the user:
   "That setting should be default and not changeable. Remove any logic not needed after ... always have the
   visibility for all quests in the chain ... always scrolled to the exact quest that we are on". So: no switch
   (an old `db.fullChain` is dropped at load), no trimming of done steps, no title merge (`Logic.Chain` makes a row
   per quest: `id`, `step`, `range` = the step as text; `lo`/`hi`/`levelHi`/`count`/`ids` went; test_chain merges
   the rows back the mock's way to keep checking against data.js). Whenever the chain comes into view (the window
   shown, the pane opened, another quest, its rows changed: `ns.JumpChain`) the current quest's row is at the top
   (held back at the content's end); an ordinary redraw keeps your scroll.
2. The party: `Data/Party.lua` ports Clean Quest Tracker's detection (`Tracker/Party.lua`): the old
   `IsUnitOnQuest(logIndex, unit)`, `C_QuestLog.IsUnitOnQuest`, the party-progress tooltip data when those answer
   "secret", then Questie's sync (`QuestieComms:GetQuest`), in that order; a member counts on a row when on its
   quest. Only Questie's sync can see a member on a step you aren't on yourself (done or
   later steps): without Questie, only the current step can show a count. CQL sends nothing and does not hook
   Questie (CQT post-hooks its comms; CQL's 1 s watchdog, `ns.CheckChainParty`, redraws the pane when the counts
   change instead). Shown as CQT's own icon (`Media/PartyIcon.tga`, copied byte for byte via `tools/art-src/`) and
   the count in CQT's badge colour at the sub line's right, the lighter shade when the whole party is on the step;
   no setting (it only shows in a group). This supersedes the non-goal "no party progress" for the chain rows only.
3. A picked step's objective: "Objective" (label colour) and Questie's words (`objectivesText[1]`, Logic.Chain's
   `r.obj`) under "who · where", wrapped to at most 3 lines (cut with "..." past that), the rule moving down.
4. "Leads to" went everywhere (the chain's rewards, a step, the turn-in, "Last step of the chain"); an objective's
   "Then turn in to ..." stays (it isn't in the rows), now `t.after`. Its 17 went back to the rows: the panel's
   floor is 133 (was 150); a step's objective of up to 3 lines still fits in it.
5. Esc (the user: "it shouldn't close the map section ... everything should just close, and the map section should be
   a remembered value"): the Esc catcher's steps are the abandon popup, then the whole window; the Map pane is no
   longer a step. Esc shutting the pane went through `ns.SetDrawer(false)`, which saved "shut": that is what made it
   seem forgotten. The pane's state was already saved per character (`cdb.drawerWant`, written only by the Map tab,
   the page's chain link and turn-in line, and Show on map / Show quest chain) and restored at login and on every
   show, at once (the pane never slides); nothing else changed. The popup keeps its own Esc step (a confirmation).
6. The step line (the user, from the playground https://claude.ai/artifact/Y8GGXQ4xS8XQiL6NSxFvS7: "Offer What to do
   and Where as options in game"; rows: "Only yours and the picked one"). "NPC · Zone" left the rows: with eight
   steps of Crown of the Earth called the same, five in a row said "Corithras Moonrage · Teldrassil", and the panel
   already shows the giver. Your step's row and the picked one have a second line, the step line: what to do
   (`Logic.ShortObjective`: the objective up to "and bring ..." / ", then ...", without an ending "in X" / "at X" /
   "atop X"; the default) or where (`Logic.StepWhere`: the zone, "A to B" when the hand-in is in another; an arrow
   is not in Friz Quadrata), picked in the cog menu's "Quest chain" (`db.chainLine`, `ns.ChainLine`). The other rows
   are one line, 19 high (`chainRow.h1`), their party count left of the XP. The panel kept "NPC · Zone" until item 8.
7. Which rows have the step line (the user: "the option to always show the second line", "upcoming and future
   quests also"): the cog menu's "Quest chain" has a second radio group, "On your step and the picked one" (the
   default), "On steps not completed" (yours and every step after it) and "On every step" (`db.chainRows`,
   `ns.ChainRows`). The user's word for a done step is "Completed", in the menu and the mocks.
   `Logic.ShortObjective` now also stops at the first sentence's end (". " before a capital).
8. The panel for a picked step: From | To (the user, from the playground
   https://claude.ai/artifact/2cykt7AtxDkBREZqk8de1q, 12 Dec 2026). The badge "Step N of M" with no status word
   (the old "Done" / "In your log" / "Next" / "Later" went with it); the title without "[lvl]"; "Level N" at the
   badge line's right in the difficulty colour (nothing else: "just say level 54"; first its own line, then the
   user: "the level actually appears on the right hand side of ... step 2 of 7"); two columns, "From" and "Hand in to",
   each a caps label, the NPC and the zone (no coordinates; a hand-in to the giver is "The same person"); "Do" and
   the objective cut short (`Logic.ShortObjective`, the whole text when that cuts to nothing); on a step in your log
   your progress, the first goal not met and its count with its bar, or "Ready to turn in" in green; then "This
   step gives", XP and the last step's items. No party line: the user asked for compact options first (a mock). The
   panel is about 145 high for a step (was 133), so the chain's list is shorter while a step is picked.
   `Logic.StepWho` went; the chips and item buttons moved to `UI/Drawer/Panel/TrayItems.lua` (Tray.lua passed 400 lines).
9. The XP bar no longer moves with the selection (the user: "whenever I select different quests ... the ready XP bar
   changes ... the only thing that should be changing is the dashed line area"). Build D's rule took a ready
   selected quest out of the blue and drew it as the dashes after it, so selecting a ready quest shortened the blue
   (and lowered the ready count) and selecting another lengthened it again. Now the blue and its count are every
   ready quest (`Logic.XPBar`'s `R`, `N`); a ready selected quest's dashes lie over its own share at the blue's end
   (`ol.over`: no ghost fill, `UI/Footer/XPFinal.lua`), nowhere when the rest of the ready XP levels you; one not
   yet done keeps its dashes after the blue. So the crest lights (`levelUp`) whenever all the ready XP levels you,
   whatever is selected; the diamond is for a quest not yet done that would. The tooltip lists every ready quest
   under "Ready to turn in" and its mini bar shows a ready selected quest inside the ready part. Pointing at nested
   parts picks the narrowest (`ns.XPHover`), so the dashes on the blue open the selected quest's row.
10. The party on a picked step: the user's pick A, "Count on the badge line", from the mock
   https://claude.ai/artifact/QK1bykdPxdcArz3LFPZVwh (13 Dec 2026): the chain rows' party icon and count (CQT's badge
   colour, the lighter shade for the whole party) left of "Level N", nothing when no one else is on the step. Its
   hover box (`F.trayPartyHit`) shows "On this step", each member in their class colour with their class, then
   "N of M in your party" or "The whole party". `ns.Party.Who` (Data/Party.lua) gives the names; `OnStep` counts
   them. Drawn by `K.TrayParty` (UI/Drawer/Panel/TrayItems.lua).
11. The XP bar's segments: 15, not 20 (the user, 13 Dec 2026: "too many ... a bit squished"). The game's own bar
   (wow-ui-source `forever`, Blizzard_StatusTrackingBar/Camelot: `STATUS_BAR_NUM_SEGMENTS = 20` over a 1,192 wide
   container) has segments about 60 wide and 14 high; 20 over this bar's 789 made them about 39. 15 gives about 53
   by 12, the game's shape. `Layout xpf.segs`; 14 dividers.
12. The selection panel's polish and motion: the user's picks "All + glide-fade" (13 Dec 2026) from the review
   https://claude.ai/artifact/Jc84eBXRjEGDKCDWn6Enr5 (every state the panel has, today beside the proposal). Spacing:
   10 in from both sides (was 9 and 12), a 6 foot (was 9: the last line carries about 4 of its own), 6 between
   blocks (title, columns, objective, goal: was 3.5 to 7.5), the no-chain objectives 23 apart. Sizes: four, not
   eight: 9 capital labels, 10.5 everything read (the level, the party count, "... gives", the dungeon/group chip
   on a 14-high chip: the user's "yes" to 10.5 there), 11.5 numbers and heads (the XP, a count), 13.5 the title.
   Motion (UI/Drawer/Panel/TrayMotion.lua): on a chain, when what the panel shows changes (a pick, a place, another
   quest), its top eases to the new height over 0.2 s (1 - (1 - t)^3) with the chain's scroll area ending at its
   seam all the way; the old words fade out over 0.07 s, then the new ones are drawn (measured first on
   `F.trayMeasure`) and fade in over 0.25 s (3p^2 - 2p^3), in place, running on past the box (the user, later on
   13 Dec: "lengthen the fade in", "remove any of the layout shift off the text"; was a 0.13 s fade rising 2). A
   second click mid-way runs on from where the panel is. The pane opening, a first draw and a quest with no chain
   draw at once. Layout tray.motion. A new pick is kept in view (the user, 13 Dec: a step near the bottom went under
   the growing panel): its row glides up with the seam, 10 clear of it, over the same 0.2 s (ChainRender keepPick);
   other draws leave the scroll alone. Later the same day (the user, from in-game screenshots): no progress bar
   under a picked step's goal or an objective's count (the count says it; the panel 12 shorter there); a step
   Questie knows no NPC or object giver for shows From "An item" (dim, the quest's zone) when it starts from an
   item, and with no giver at all "Hand in to" takes the left column (an empty From read as a glitch).

## The cog menu: step XP switch, idea groups gone (13 Dec 2026; the user, via the top session)
- "Make an option in the option dropdown for showing and hiding the quest XP against each item in the quest chain
  list." Built as "Show quest XP on each step" under Quest chain (`db.chainXP`, `ns.ChainXP` / `ns.SetChainXP`), on
  by default; off, a row draws no XP icon or number and its title takes their room, as a completed step's does.
- "Remove all of those options [Inside the window, Frame and headers]. The only ones I want to keep are quest list,
  quest chain, and frame." The two idea groups and "Turn all on" left the menu. The 16 ideas and `db.ideas` stay:
  each keeps its saved switch (all on by default and in the user's save of 13 Dec), still settable with
  `ns.SetIdea` / `ns.SetAllIdeas` from `/run`.

## Scrolling and the first open (13 Dec 2026; the user, via the top session)
- "Smooth scrolling for all 3 panes": the page and the chain pane glide as the list does, 0.2 s eased out
  (`ns.Glide`'s default, App/Lifecycle.lua).
- The chain pane drew a beat after the window on the first open; not seen after a /reload (13 to 14 ms, the pane in
  the same frame). The user: "Preload it anyway". `ns.Prewarm` draws the closed window once after login, when
  Questie is ready (or after 60 s without it): the model, the chain and the zone's map art (checked in game: the
  tiles report loaded while the window is closed).

## The chain panel's tabs (13 Dec 2026; the user's picks in the chain overview round, `..\CQL-session-prompts\24-chain-overview\BUILD-PLAN.md`)
- Picked: with a chain shown and no step or map place picked, the selection panel shows no chain name and is four
  tabs: **Overview O8** (the lead reward big with its line, a "Before it" row always shown, "None" when empty, and
  the number strip pinned at the foot: XP and Rep with their icons, 9 caps labels, 10.5 white numbers, 12 gutters),
  **Route R2** (legs on a rail, a new leg where the place changes, built from where each step really sends you:
  objectives' spawn zones and trigger areas, then the giver's and ender's zones; the filed zone only as a fallback),
  **Rewards W1** (a row per step with items) and **XP & rep G1** (your XP bar with the chain's XP to come, your
  standing rows). The picked tab is saved (`db.chainTab`, `ns.ChainTab` / `ns.SetChainTab`).
- The rep icon is `Interface\Icons\Achievement_Reputation_01`. The game's "Dungeon" atlas (green "Raid" for raids)
  replaces `Media/DungeonIcon.tga` wherever a dungeon is marked (panel chips, the page's tag, the Route's beads);
  its art fills 75% of the tile, so it is drawn 1.4x its box, centred (Layout `swirl`). The TGA stays in the repo.
- Numbers: Layout `tray.tabs` (strip at y 6, 10.5 labels, gold line 1.11 under the label and its count, rule at
  21, body 27 down and 100 high, 25 per wheel notch); its `over`, `route`, `rewards` and `gain` blocks.
- Open deviations (built as the mock's code, not its plan text, or where the game differs):
  1. Route opens with the leg before yours at the top (the mock's code); the plan text says yours first in view.
  2. The gold tab line spans the label and its count (the mock).
  3. No -0.5 letter spacing on the caps labels: the game has none.
  4. The XP box's tooltip uses the mock's lines, not `ns.XPTooltip`.
  5. A step that gives more than one item counts as a choice (the mock's rule; the database can't tell choose
     from get).
  6. Route beads reuse the chain rows' Bead textures (no new TGAs).
  7. XP & rep shows "Nothing more to gain from this chain." when there is neither; a faction the client doesn't
     know yet shows as Neutral.
  8. Levels shows one number when the chain's steps are all one level.
  9. Raids are a fixed list of area IDs (`Logic.RAIDS`).
  10. The page's Raid tag still has no icon (unchanged; only Dungeon had one).
- Later the same day, from the user's in-game screenshots (the Drakefire Amulet chain, 16 steps), checked in game:
  - Before it: "show each ... quest reward as one item ... up to 4, and then just do a plus and then how many other
    rewards there are, because we have a rewards tab". An icon per item, side by side, nothing overlapping (Layout
    over.before, 16 square, 4 apart, `max` 4), then "+N" in the label colour; its hover lists the rest by step. A
    choice no longer fans anywhere: the lead shows its first item, its hover lists the choice.
  - "The reputation isn't being shown": Forever has no `GetFactionInfoByID` (it errored, so every standing read
    Neutral) and the tab showed only reputation still to come (none on the last step). Standings now come from
    `C_Reputation.GetFactionDataByID`; the tab lists every faction the chain gives reputation, its whole-chain amount
    on the right (as the Overview's strip; dim when all of it is earned), the part still to come as the bar's ghost;
    the hover gives the whole chain, earned so far, you now, and still to come / after the chain when any is left.
    Header factions with no standing of their own (the database gives "Alliance" a share of every capital's) are
    left out of the strip and the tab.
  - The box before the percentage was the arrow, which the game's fonts lack: "55% to 59%", "+110 to Honored".
  - The tabs: "we have the divider, but whenever we click on one of the tabs, it highlights that particular section
    of the divider". One rule; the picked tab's part of it gold, as thick as the rule.
  - Found in the review: Route showed the descenders of the leg above under the strip (legs now 26 apart, the line
    12 down, opening 2 above the leg before yours); Rewards' "Pick 1 of 3" was cut off ("Pick one"); XP & rep ran 0.5
    over its body and showed a thumb (4 after the XP bar, was 5); item names that load after the draw stayed "?" in
    the hovers (the tabs draw again when such an item loads, and hovers read the name the client has then).
  - "Show each step's own items when clicked" (the user, after asking whether Abandoned Hope's three pieces belong
    to the chain: they do, step 9's choice, Wowhead agrees): a picked step's panel lists that step's items (it
    listed only the last step's). One rule for a choice everywhere (`Q.PanelItems`): a quest in your log, the
    game's choices; otherwise more than one item from the database is a choice. Still wrong for a quest with a
    choice and a fixed item (Jail Break!: one of two blades, plus Ward of the Elements): the database can't tell.
  - No "or" between a reward's items (the user, same day: "not even aligned correctly ... take away the or"); the
    words say it, the user's labels: "... gives" (all given, or one), "... gives one of" (a choice), "... gives one
    of 2, plus 1" (a choice and more besides: the choices, then a faint line centred in a wider gap, then the rest;
    take B, "make sure it's even on each side") and "... gives one or more of" (several from the database, which
    can't tell). The tabs say the same: Rewards "One of" / "One of 2, plus 1" / "One or more" right of the icons
    (the label column cut "One or more"; it keeps "The end" / "Yours"), the Overview's lead
    "One of N" ..., the hovers "Choose one:" ("And:" before the rest) or "One or more of:". A logged quest's panel
    now shows what it gives besides its choices (it showed the choices only).
  - The picked tab's gold part of the rule runs 4 past its label each side (the user: "a wee bit extra ..."); the
    tabs start 4 in, so the first tab's gold starts with the rule.
  - The Overview's lead (the user, same day: the group's list in its hover "makes it look like it's a broken
    tooltip"): the first item's icon with its own game tooltip and its name, then "+N more" in the label colour
    (the Rewards tab has them all, and keeps "One of" / "One or more"). Before it was already an icon per item.
  - A type and size review of the four tabs against the chain work (chain rows 12 / 10.5, the panel 9 caps / 10.5 /
    11.5 / 13.5, item buttons 30): Rewards icons 26 (the Overview's lead), 4 apart, rows 32, "Yours" / "The end"
    10.5 (were 18, 1.2, 22 and 9: "looks very small ... the icons are small"); Route's steps line and "Done" /
    "You're here" 10.5 (were 9, the only plain 9 text in the chain work), legs 28.5 apart; Before it icons 20
    (were 16). XP & rep and the Overview's strip already matched the panel (10.5 values, 9 caps keys, 11.5 XP).
  - Later still (the user, after the in-game look): the tab reads "XP & Rep" (a capital R). The chain list's band
    shows only on the step you picked, not on your step by default ("difficult ... to discern that we've actually
    selected that quest"); your step keeps its bead and title colour. A picked step or place has a close X at the
    badge line's right (the window's red exit art, 15 square, centred on the line, 6 after "Level N"): "another
    avenue ... to indicate to the user that this is a view that they can kind of back out from"; a click on the
    row still lets it go too. The beads and rail went to their own round (https://claude.ai/artifact/7jWy5m4FSfR4WtwyndU4g1).

## The chain's beads and rail (13 Dec 2026; the user's picks in the beads round, https://claude.ai/artifact/7jWy5m4FSfR4WtwyndU4g1)
- The ask: "polish them up ... the sizes, the states ... whether we even need all of the certain states ... the dashed
  line". The user liked takes A and C: "I would like them to be user available options in the game", C the default.
- Two looks, the cog menu's "Step beads: numbered" / "Step beads: plain" (db.chainBeads, "num" by default):
  - Numbered (C): 12 discs with the step's number, yours gold with a halo, a 1.5 rail that meets the beads (gap 0);
    the user's changes to C: the rail ahead dashes 3 / 2 in whole dashes, the rail behind you dim green. The numbered
    done beads stay as they are (green with the number, no tick). Ahead stays C's dim grey (#4d463c).
  - Plain (A, the user's parts): the flat disc, 8; yours the gold halo; done green with a tick; ahead the grey ring;
    a 2 rail, 1.5 short of each bead; ahead dashes 3 / 2 in whole dashes; under yours like the rest ahead; behind you
    dim green; ahead grey as before; titles at 21; nothing new when ready to hand in.
  - Later the same day (the user, after the in-game check): plain is the default, and its rail is 1.5 wide (was 2;
    behind you and ahead alike, as the numbered one's).
  - Both: three states (done, yours, ahead): "next" draws as ahead (its gold ring and gold rail went). The row's
    title colours are unchanged (the next step's title keeps its brighter shade; the playground drew it grey).
  - A numbered bead shows the step's number, as "Step N of M" (quests on one step share it); the Route tab's beads
    match the list (the same art and rail; plain at 3 / 4 size; numbered with the leg's first step, so a number is
    always a step's: the in-game check, 13 Dec, found the leg's own count read as a step).
- Built: `UI/Drawer/Chain/ChainBeads.lua` (K.SetBead, K.SetRail, Logic.DashFit: each gap's texture coordinates fit a whole
  number of dashes, so no dash butts into a bead); Media BeadNumDone / BeadNumCurrent / BeadNumLater /
  BeadDoneTick / BeadCurrentHalo / PathDash (tools/make_art.py). BeadDone, BeadCurrent, BeadNext and PathDot are no
  longer drawn (kept in Media).

## Pane sizes and long titles (13 Dec 2026; the user's picks in the pane-size round, `..\CQL-session-prompts\23-pane-sizes\BUILD-PLAN.md`)
- The ask: draggable panes and a narrower window, "make it so as the inner text description bit is not as wide and is
  actually more about as wide as [Kerzo]'s quest log description area ... and then make everything kind of scale
  around that". Playground: https://claude.ai/artifact/NU8Nmn9TBSfs26cPdEsRdK.
- The pick, word for word: "Your own sizes: list 290 · page 330 (text 286) · chain 290 · window 926 (633 with the map
  shut) · H1 · snap on · titles: Keep (Complete) + full name on hover". No Codex review; M1, M2, M3 in this order.
- M1 (built): a ready quest's " (Complete)" is its own string after the name, always whole (as Blizzard's quest log);
  the name is cut to make room; a cut title shows its whole name and (Complete) in the game's tooltip, in its colour.
- M2 (built): `Core/Widths.lua` `L.SetWidths(list, page, chain)` re-derives every box from the three widths; the
  default `L.DEFAULT_WIDTHS` is list 287.6, page 327.8 (text 283.7), chain 290.2, window 632.7 / 926.3: the
  playground's window widths (its panes measured 2.4 wider than the add-on's boxes, so its "text 286" is 283.7
  here). `db.widths` (nil = the default) is checked against the limits (list 250-470, page 300-620, chain 230-360,
  never wider than 1094). The painted rails are two crops of the baked rail meeting under the plaque and boss (no new
  TGAs); the page's buttons narrow to fit (98 wide at the default). The suites keep the mock's widths (the harness
  sets them); `tests/test_widths.lua` checks the default.
- The search box at the narrow list (seen in game 13 Dec: "..." for a hint): the user's pick "Icon, opens on click",
  then "Similar to the kind of methodology we've been doing with the clean quest tracker version of the search ... I'm
  not saying exactly, but I'm saying to reference it." Built (`UI/Header/Search.lua`): a glass before the fold button;
  clicking or focusing grows a well over the tabs in 0.2 s (the tabs fade), a lit gold line on the header's foot line
  (bronze, the text too, while a filter rests after Enter or a click away), "Search quests" hint, "shown/total" and the
  game's clear X. Leaving it empty or the X shuts it. Kept from before (unlike CQT): the first Esc clears the text, the
  second leaves. The X now clears and shuts (it kept focus before). The box is still `CleanQuestLogSearchBox`.
- The search moved to the header's left (13 Dec 2026), the user: "I think we should have the search icon on the
  left-hand side. It should be bigger. It should be more high-quality search icon, kind of like what we have today in
  the Clean Quest tracker. It should be vertically center aligned in there, and the tabs should then be on the
  right-hand side. Whenever we search, then obviously the search then takes precedence, by doing a lovely smooth
  animation over everything and becomes the de facto there, very much like how we do today in the Clean Quest
  tracker." Mock https://claude.ai/artifact/45ZQqrwQiZQt4Nazenzqcw (`..\CQL-session-prompts\27-list-search\site`);
  built from its recommended take without waiting for a pick (the user asked for the change): the glass is Clean
  Quest Tracker's own `Search.tga` (copied byte for byte via `tools/art-src/`, as the cog), 18 in the 20 button, at the
  tabs' old start (62.11, past the book's ring), on the header's centre line, the labels' colour; All | Ready end 3.3
  before the fold button. Open: the well grows rightwards from the glass to the tabs' end over 0.25 s (the tracker's
  smooth; was 0.2), ease-out; the tabs fade out by 87.5 % of the way and slip 14 right; the header behind goes dark
  (the tracker's band, its panel colour at 0.93); the glass in the well stays put, gold while typing, bronze at rest.
  The fold button stays outside the well (as the tracker's box stops short of its cog). Unchanged: filtering as you
  type, the count, Enter, the X, the two-step Esc, the bronze rest. With the search box off, the tabs stay right.
- M3, with the user's condition (13 Dec): "See up at the top right where you got the close icon and the cog icon.
  Can you do the same thing again, but with a lock icon, which will go from open lock to close lock. Whenever you
  open that up, only then can you move the window around and resize the frames ... That way we don't have random
  borders flashing as we are just navigating between the frames on a normal day." Built (`UI/Frame/Resize.lua`): a
  padlock on the cog's red face left of it (`GlyphLock` / `GlyphUnlock`, drawn by tools/make_art.py in the cog
  glyph's style), shut whenever the window opens (not saved). The title strip moves the window only while it is
  open (a change: it always moved before). Open: H1 handles on C1 (list | page trade), C2 (page | chain trade, wide
  only) and the right edge (the page, or the chain pane while wide; the window grows to the right, its left edge
  kept); snap within 8 to the mock's and the default widths and to list = chain; limits as M2; a double click puts
  290 / 330 / 290 back and saves nothing; saved account-wide in `db.widths`; no drag in combat; every pane re-placed
  and re-drawn each frame (`ns.Relayout`, tested equal to a fresh build at the same widths). This reverses the v1
  non-goal "No resizing" at the user's ask. Checked in game 13 Dec.
- M3 polish (its gold and arrow replaced the same day: "The unlocked borders in Edit Mode's blue" below), the user (13 Dec): "whenever we enter unlock mode, that we somehow highlight ... or show like a
  grabbable wee thing on the borders"; "a horizontal to horizontal arrow instead of the diagonal one"; the cursor "a
  little bit off" from where the border lights; and "some sort of in-game representation about how many pixels each
  window is ... for the people that are very pedantic, which is like me." Built: while unlocked each border shows
  faint gold and a grab pill (`GripPill`) at its middle; under the pointer a gold left-right arrow (`ResizeArrow`)
  rides just above the game's own pointer, whose tip sits on the border (first the pointer was hidden with a clear
  cursor texture, `CursorBlank`; the user: "it looks like you're hiding it by using a black box", so the pointer
  stays); each border's gold and pill are centred on its handle (the edge's
  were 3 off). While a border is hovered or held, each pane's width is drawn across it with end ticks and a gold-
  edged tag, in the numbers the user picked (290 / 330 / 290, `L.Shown`, chosen over screen pixels); drags step in
  whole shown numbers and list = chain snaps as shown. Not chosen: the game's diagonal `UI_RESIZE_CURSOR`, which has
  no left-right twin in the client.
- M4, the corner grip (13 Dec; `..\CQL-session-prompts\23-pane-sizes\CORNER-PLAN.md`), the user: "a grapple bit on the
  very bottom right. Corner of the entire thing ... resize almost the whole thing, but within reason, you know, like
  with like some limits." Asked "scale the whole window, or width and height?", the user picked width and height;
  the height limits "480 to 760" (today 558); no Codex. Built (`UI/Frame/Corner.lua`, `Core/Widths.lua`
  `L.SetHeight`): while the lock is open a grip sits just inside the window's bottom-right corner (the chain pane's
  while wide); dragging it sizes the last pane as the right edge does and the height (whole units, snap to 558
  within 8, 480-760), the top-left kept; the panes grow (more rows; text keeps its size), the strip, buttons, footer,
  XP bar and the selection panel's foot move down; a double click puts the default widths and height back and
  saves nothing; no drag in combat; saved account-wide in `db.height` (nil at the default). Hovered or held, the
  readout adds the height (a line down the last pane's right side). The list's row pool now covers the tallest
  window (it was 26 rows, 4 units short of the list's foot even at 558); the frame plate scales up evenly past its
  500-unit texture instead of reading past its edge.
- The grip's look, after seeing it in game: Blizzard's chat size grabber (`UI-ChatIM-SizeGrabber-*`), but its Up art
  in Edit Mode's blue was lost on the gold corner, so it uses the bright Highlight art at rest, 24 units, inside the
  corner, drawn over the XP bar's crest (the crest covers the corner while the map is shut). The user then: "Very
  hard to see the bottom border bit whenever it's overlaid over the crest. Is there any way to kind of like really
  enhance its visibility?" So it sits on a badge like the readout's tags: dark ink on a thin blue rim.
- The same day, the user: "Please ensure that all the borders that you have there are the same thickness. I can see
  that the panels borders, whenever they're blue, they are thicker than the one on the very far right. I want them
  all to be even." The right edge's blue rail is now the seams' 3.4 (it was 2), its glow likewise.

## The painted theme removed, the XP bar rebuilt (13 Dec 2026; the user, via the build-A session; screenshots of the bar and the list's left edge)
1. "Remove the Default Full and Trimmed theme variants ... I just don't like them anymore." The painted Default theme
   is gone: `UI/Frame/ThemeArt.lua` and `Core/ThemeGeom.lua` left the TOC and the repo (in git history), the cog's
   "Frame" group went, `ns.Theme` / `ThemeOn` / `SetTheme` / `SetThemeDetail` went, `L.ring` and `L.head.mid` hold
   Classic's values only, and a save's `theme` / `themeDetail` are dropped at load: Classic is the only frame. The
   TGAs, `tools/themes/` and the art sources stay until the user says.
2. The XP bar "fully fleshed out, fully taking up the scope", filling the footer's section on its own (F6's 12-high
   channel sat 1.6 above the lip and under the seam): the channel is the whole section, sec.foot to the lip (538.6 to
   552.2), from the frame's left edge (sec.xl; no rounded end, no gap under the claw) to the crest; the fill seated in
   it 1.11 (2 px) from the top and the bottom ("it goes under the border above it. Seat it properly").
3. "The centre of the glyph on the right should sit exactly in line with the vertical border where it breaks into the
   quest area": the crest's centre on C2's (829.9) and on the section's middle (545.4), open or shut (the bar still
   never moves with the Map pane). Shut, it sits on the frame's right edge and reaches about 8 units past the window.
4. "The interval dividers look inconsistent (different shades) and make the bar hard to read ... taking inspiration
   from WoW Forever's own XP bar": the old `xp_div` was half see-through, so it took each part's colour, and 1.5 units
   drew 2 or 3 px. Now the game's posts (from the user's 4K crop of the game's bar, `10-xp-bar\site\art\hud_ref.jpg`:
   a 2 px light post between 1 px dark edges, the same on full and empty segments) in the frame's gold: a 4 px dark
   post with a 2 px gold core lit from the left, whole screen pixels (`ns.XPPixel`), the well's full height from the
   seam to the lip, opaque over every part. 15 segments kept (the user's pick). Picked from four renders at 1:1 over
   the user's screenshot (metal posts in the fill, metal / bronze / gold posts the full height); Blizzard's source was
   not downloaded (the crop was enough).
5. "The bar on the left-hand side of the quest list overlaps the outer window border": the Panel trim idea's three
   1-unit rings (black, #9a7a44, black) drawn outside the list; on its left they lay on the frame's rail. The list's
   rings leave out their left side, the page's their right (the frame's right edge, C2's seam when open); the top and
   bottom stop at that side.

## The XP bar's intervals and square ends (13 Dec 2026; `..\CQL-session-prompts\25-xp-intervals\`)
**Picked (round 3, 13 Dec), word for word:** "go with the smooth wedge. With 10 intervals, wedge size of medium, the
wedge shape is a triangle, the wedge metal is the border's own rows mirrored. The bar edges should be flush to the
border, and the last mark should be even." Built: each mark is two teeth grown out of the border, one from the
footer's gold seam (`xp_tooth_seam`), one from the frame's bronze rail (`xp_tooth_rail`): a triangle 14 px wide at its
base and 10 px deep (8.6 after its cut tip), coloured with the border's own rows mirrored (the seam's for the top,
the rail's for the bottom), lit from the left, the border's dark line running on round it as its outline; 16 px
images drawn at their size in screen pixels (`tools/themes/xp_final.py tooth()`, the mock's algorithm). The fill is
flush to the border (`xpf.well.pad` 0: no dark band above and below; the fill's own darker rows stay). The bar's length
runs to where the crest's side crosses the middle of a top tooth's part in the fill. The crest sits one pixel under the
section's middle (`xpf.crest.y` 545.96): asked "is it possible for the glyph, the left and right points, to be the same
kind of vertical alignment as the center of the exp bar", measured: its points' lit rim was a pixel above the bar's
centre. The user also asked to see the selected-quest-levels-you state on the mock (added). Rounds 1 and 2 (my faint
line and ticks, the independent agent's 12 designs) were rejected for theme fit: "None of them kind of seem to fit the
overall theme". The first build's history, kept below: built before the pick (the user was asleep).
**Round 1's brief.** The user, on the rebuilt bar's 14 full-height posts: too many, "too cramped", "too visually
overwhelming", "doesn't look correct"; fewer, sitting a little within the bar as a hint, not its full height; near the
right end "there should be one more"; "no rounded ends", the fill flush with the left edge so even a few XP shows
growing. The mock (https://claude.ai/artifact/YSwAuBjQxLfwcuA1rxLmgm, at 1:1 over the user's screenshot) offers
15 / 10 / 5 / 4 / 3 intervals; ticks from the top, the bottom, both edges, centred notches, faint lines, full posts;
short or half; gold 2 px / 1 px, the game's 4 px post, a dark cut; the last mark even or at the crest's point; square
or rounded ends. The user went to bed before picking, so the top session asked for the recommendation to be built so
it is ready in the morning; swap it for the user's pick when they choose (all of it sits in `Layout xpf.segs` /
`xpf.post` and `place()` in `UI/Footer/XPFinal.lua`).
1. Built first (the recommendation, replaced by the pick above): 10 intervals (tenths of a level, about 60 units apart: the game's own segments are about
   60 wide), short ticks rising from the fill's bottom edge, a third of its height in whole pixels (7 px at 1.8), drawn
   as the game's post (4 px dark, 2 px gold core). From the bottom they sit in the fill's shaded half and never cut its
   bright top band; the dark edges keep them readable on purple, ice, the dashes and the empty channel.
2. The "missing" interval: nothing was miscounted (`Core/Widths.lua` moves `fill.bw` and `crest.x` by the same amount).
   The 15th mark was the crest's left point, and the crest is a diamond: at the well's top and bottom its outline is
   6.8 units (12 px) further right, so the last segment looked 85 px against 73 and ended on a slanted gold edge, not
   a post. Fixed: the bar's length (`Y.bw`, what `Logic.XPBar` fills and the posts divide) runs to where the crest's
   side crosses the ticks' middle height (3.79 units past the point); the fill past the point stays under the crest.
3. Square ends: the selected quest's part is a plain box (no `xp_ghost_cap`; `Y.ghostR` stays, hidden) and its dashes
   turn square corners (the right end's stroke runs half a stroke past the top and the bottom); the crest notch's V
   and the crest's diamond keep their rounding. `Logic.XPBar`'s end clamp was half the fill's height (10 px: 1 XP and
   about 250 XP drew alike); it is one screen pixel now (`ns.XPPixel()`), so a little XP shows at once and grows. The
   fill starts at the frame's left edge (6.1); nothing is drawn over its first units.

## The type scale "Six" (13 Dec 2026; the user's pick in the type-scale round, `..\CQL-session-prompts\27-type-scale\`, https://claude.ai/artifact/CQPa5nFT7RCwikaSSu6KjJ)
The user: "too many font sizes going on ... make some more consistent overall, like a proper design system would.
If we need to reduce some font sizes ... that's also good". The review found 14 sizes; the user picked the
recommended "Six" ("go off and build that using your recommended, which is 6"). Fonts are unchanged: Friz for text,
Morpheus for the quest's title and heads, both Blizzard's own (the game's QuestTitleFont is Morpheus 18, QuestFont
Friz 13, GameFontNormal Friz 12).
1. Six roles in `Core/Type.lua` (`ns.Type`, `L.type`), with line advances: title Morpheus 18 / 21, heading Morpheus
   14 / 17.5, reading 13 / 16.5, body 12 / 15.5, small 10.5 / 13.5, tag 9 / 11. Every font size in
   `Core/Layout.lua` and the page's text specs (`UI/Page/PagePane.lua` P) names a role.
2. What moved: list rows 12.5 -> 12; the right-hand number, step XP, the panel's XP and heads 11 / 11.5 -> 12;
   header and search counts and the XP text 11 -> 10.5; map beads 7.5 -> 9, dungeon note 10 -> 10.5; the popup 13.5
   -> 12; the toast 15 -> 13. The page: title 19 -> 18, heads 16 -> 14, text and goals 14 / 13.5 -> 13, chips, the
   turn-in line, the chain link and reward plates 13 -> 12; the wheel is still three text lines (52.5 -> 49.5). The
   panel's title 13.5 -> 14, and a long title stays 14 and is cut (it was 11.5).
3. Earlier picks this changes, on purpose: the panel polish's 11.5 / 13.5, the header round's 11 counts, the page's
   sizes from the first mock (the offline tests now read the scale, not the mock's boxes, for those).
4. Not in the scale: the chain beads' digits (sized to their art), the drop cap (spans two text lines), the window's
   title art, the cog menu and tooltips (the game's own fonts).

## Quest requests from trackers open this window (13 Dec 2026; the user, via the top session)
(Widened and partly replaced on 15 Dec 2026: "All roads lead here", next section.)
- The user: "whenever someone, from any add-on, I guess, or no matter what, if they click on like a quest from like
  their quest tracker, whether it's Blizzard's own or mine, ... if they have my quest log installed, that actually it
  opens up mine". This lifts the v1 non-goal "no hooks on Blizzard's quest log" for requests to show a quest.
- Built (`App/Redirect.lua`): Forever's log is the world map's quest panel (Mainline `QuestMapFrame`). Three post-hooks
  (hooksecurefunc; nothing of the game's replaced): `QuestMapFrame_OpenToQuestDetails` (Blizzard's tracker, Clean
  Quest Tracker's click, the quest timer), `QuestUtil.OpenQuestDetails` ("View in quest log" in both trackers' menus,
  the detail popup), and a quest selected with `C_QuestLog.SetSelectedQuest` while the map is shut followed within
  0.5 s by `OpenWorldMap` (Questie's tracker on Forever: select, then `C_Map.OpenWorldMap`). The window opens at the
  quest (`ns.OpenQuest`) and the game's window that opened for it this frame is shut with `HideUIPanel` (its work runs
  in the game's forbidden panel delegate, so the map isn't tainted by it).
- Left to the game, on purpose: combat (the game refuses an add-on's `HideUIPanel` then, so the map opens as before),
  the gamepad UI (no gamepad support here; Questie and CQT both warn of gamepad taint), a quest the list leaves out
  (`OpenQuest` false), a map or popup that was already open, "Show quest map" / "Show on map" from a Blizzard menu
  (a menu is open while its item runs: the map was asked for), the micro button and anything else that opens the
  log without a quest (`ToggleQuestLog`). The L key and `/cql` are unchanged (`App/Keys.lua`).
- Known side effect: the game's map still opens and shuts in that one frame, so its open and close sounds play.
- Clean Quest Tracker needs no change. Its own `QuestMapFrame_OpenToQuestDetails` call runs the map's code from an
  add-on, which Questie's notes say taints the map for the session; calling `CleanQuestLog.OpenQuest` first (the old
  `CQT-open-in-log` worktree) would avoid that. The user's call.

## All roads lead here: every way into the game's quest log (15 Dec 2026; the user, via the top session)
- The brief: "all roads lead to us": while CQL is installed, everything that opens a quest or the quest log in the
  game's UI opens this window (with the docked map, at the right quest); the game's log never shows; native and stable.
  The bug it started from: a tracker click opened the window with the map shut ("The map is shut" note).
- Why the map stayed shut: `QuestMapFrame_OpenToQuestDetails` -> `OpenQuestLog` -> `SetDisplayState(WITH_LOG)` leaves
  the map's quest panel (`QuestMapFrame`, Forever's log) open on `WorldMapFrame` after `HideUIPanel`; `C_Map.OpenWorldMap`
  only `ShowUIPanel`s it, so the panel came back and the dock gave up. Only the game's secure code may shut the panel
  (`QuestMapFrame_OnHide` writes the map's state), and no C API does it.
- Built (`App/Redirect.lua`): one router `R.Route(questID, how)`; post-hooks give the quest and the intent:
  `QuestMapFrame_OpenToQuestDetails` (trackers, CQT, "Show quest map", quest timer), `QuestUtil.OpenQuestDetails`
  ("View in quest log": the popup is shut), `ToggleQuestLog` (the "!" button: a toggle), `ToggleWorldMap` (M with the
  window open shuts both), select + `OpenWorldMap` (Questie). A choke point catches the rest: OnShow on the panel, the
  map and the popup, checked on the next OnUpdate against what really shows (M or the shrink / side-panel buttons with
  the game's "quest log open" setting, `OpenQuestLog` from anyone).
- The dock (`UI/Frame/MapDockPanel.lua`) takes the map whatever the panel's state and parks the panel: the same size,
  anchored off the screen; put back where the game had it once the map is hidden or the game shuts it. The canvas
  still fills the slot (the map's right gap is measured). A new allowed call on a Blizzard frame: moving
  `QuestMapFrame` (no Show / Hide, no scripts). No more "away" note.
- Changed from 13 Dec: "Show quest map" from a menu, a map already open, the micro button and a quest the list leaves
  out now open this window (the last one as it was). Combat: a click opens the window and docks the map unless the map
  or panel is protected; the popup stays the game's (HideUIPanel is refused). Closing the window in combat leaves the
  map open with its panel parked and shuts it once combat ends. Left to the game: the gamepad UI.
- My calls, for the user to overrule: M opens this window when the game would show its quest log beside the map
  (windowed with "quest log open"); otherwise M is the game's plain or full-screen map. A plain map opened after a
  request (Questie's "Show on map") also comes here while the game's panel is still left open (it keeps the map
  asked for). Untouched on purpose: chat quest links (a tooltip, not the log), map / minimap POI clicks (super-track
  only), accept / complete / turn-in (the NPC's quest frame, not the log), the Esc chain and UIPanel layout (as built).

## Non-goals (v1) (PLAN.md §7)
- The unlocked borders in Edit Mode's blue, no arrow (13 Dec 2026), the user: "it sits on top of the Blizzard cursor
  and it kind of like lags behind ... Maybe we don't even need the icon" and "make them like Blizzard blue of sorts,
  you know, like almost like they're in edit mode ... whenever we click the unlock, that those railings become like
  this Blizzard blue". Done the way Blizzard's Edit Mode does it (its source, `Blizzard_EditMode`: every movable
  frame gets a blue highlight, brighter under the pointer; the cursor is never changed): the drawn arrow and its
  per-frame OnUpdate are gone (the game's pointer alone, so nothing trails it); each border while unlocked is
  `C.editBlue` (#3fb0ff) at 0.85 where it was gold at 0.4; under the pointer a brighter blue glow 1.5 wider each side;
  the grab pills redrawn blue (`GripPill.tga`); the widths readout's lines and edge blue, its numbers white. Plain
  colour textures, not Edit Mode's `editmode-actionbar-highlight` atlas: its art couldn't be seen offline (the atlas
  site refused), so it's a choice for the in-game look. `ResizeArrow.tga` stays in Media, unused.
- No hooks on Blizzard's quest log, world map, micro button or quest links: L, `/cql` and `OpenQuest` open the
  window; everything else opens the game's map as today. (Lifted for requests to show a quest, 13 Dec 2026: "Quest
  requests from trackers open this window" above.)
- No resizing; no Kerzo features outside the mock (world quests, party progress, campaigns, nameplates, alts).
- No completed-predecessor fallback in the chain walk (Kerzo adds completed quests whose `nextQuestInChain` points
  at a quest with no pre-links; the approved mock was generated without it). If chains look short in game, adding
  it is a later change with its own tests, kept apart from the mock-parity suite.
- No settings window (cog menu only); English text only; no gamepad.
- No Kerzo art or code; no commits, pushes or GitHub repo unless the user asks.

## Map mode: the map is Blizzard's own (14 Dec 2026)
- After MM1 the user asked why Map mode's map lacks what Blizzard's has (Questie's pins for every quest, the pulse on a
  pick, scroll-wheel zoom and drag) and whether we could have Blizzard's map natively, keeping our "go to the quest's
  place" on a pick. Offered A (our own map canvas from Blizzard's MapCanvas parts; Questie's pins redrawn by us) or
  B (the real `WorldMapFrame` docked into Map mode's map slot, its quest panel hidden, our panel in its place). The
  user: "Option B". Moving and resizing that Blizzard frame is approved for this (no method hooks or replacements);
  in-game probes come first (protected parts, combat, Esc, maximise).
- Chips: "I don't think we need to have ... the chips" ("Objectives in ...", "Turn in ...") on Map mode's map.
- Built 14 Dec (`UI/Frame/MapDock.lua`). Open deviations from the brief, found by the in-game probes (the user has not
  ruled on them yet):
  - No zoom to the quest's place on Blizzard's map: a pick sets the quest's zone (whole) through
    `C_Map.OpenWorldMap`; the user zooms and drags it. Zooming from add-on code left the canvas's scale tainted for the
    session (Blizzard's own zoom reset reads it before writing, so a secure map change never cleans it), and map pins
    shown in combat would then call the protected `SetPassThroughButtons` tainted. No `PingQuestID` pulse (same reason).
  - The map docks as the game last showed it (windowed or maximised; the game reads miniWorldMap / questLogOpen only on
    its first show after a login, and minimising it from here would taint it). With its quest panel open it stays in
    its own place with a note until the panel shuts.
  - Our maximise button: this window and the docked map shut, then the game opens its map on the zone shown as it was
    last shown (maximised, or windowed with Blizzard's own maximise button); miniWorldMap 0 saved as Blizzard's button
    does, so M opens it maximised from then on.
- MM2 built 14 Dec (`UI/Frame/MapChain.lua`): the cog's Map mode options > Quest chain: "Drawer over the map, by the
  list" (default), "Drawer over the map, far edge", "Tab in the quest". The drawer is the chain pane and its panel,
  236 wide, as tall as its content (never past the map), over the map; the map's chain button (top corner by the list)
  shows and hides it, "No chain" on a single quest. The tab: Quest | Chain · step N of M ("Chain · none" greyed) over
  the page; the chain shows in the page's place. The page's "Quest chain" line and the row menu's "Show quest chain"
  open it in every place; "Show on map" in Map mode selects only (the map is in view). The drawer's wish is Lumi's
  (saved); the tab opens on Quest. The panel's tabs close their gaps on the narrower panel.
- 14 Dec, the user: "get rid of Lumi's mode completely ... make map mode the default going forward, and just changing
  the layouts within there." Asked how far: the drawn zone map "Delete it" (the slot shows a note when Blizzard's map
  can't come; the pure place rules stay for MM4); pane widths and the corner grip "Delete them" (Map mode keeps its
  fixed size, 1048.3 x 558; its grip between the list and the page stays). Done 14 Dec: the mode switch, Lumi's
  layout, the pane header and page header (with its Map button), the drawn map, the widths, height and corner grips
  and their saved fields (db.widths / height / mode, dropped at load) are gone; the cog has Map mode options only;
  the title knots stay hidden (Blizzard's plain title). Three frozen names stay as small functions
  (`ns.SlideDrawer`, `ns.ShowOnMap`, `Logic.DrawerOpen`). The panel's no-chain state (objectives leading) can't be
  reached any more (the drawer needs a chain) and is left for MM3 / MM4 to reuse or remove.

- MM3 built 14 Dec (`UI/List/ListBz.lua`, `UI/Page/PageRewardsBz.lua`): four looks under Map mode options, each
  default "Ours". Blizzard's parts are the client's own atlases (Options_ListExpand_*, UI-QuestPoi-*,
  questlog-reward-*, questlog-icon-checkmark-yellow; probed in game), no art shipped. The list keeps its 18-unit rows:
  objectives are rows of their own (Up / Down skip them; a click picks their quest), titles one line. Not built from the
  mock: marking a choice reward, Blizzard's smaller page fonts and button order. "At the chain's end" with no known
  items shows the whole chain's XP and first reputation (the mock's reading).

- MM4 built 14 Dec (`UI/Frame/MapMarks.lua`): marks of ours on Blizzard's docked canvas, never touching its pins,
  POI buttons or super-tracked blob, nor Questie's. Probed in game: the game draws a quest area (QuestPOIFrame
  DrawBlob) only for quests with a shape (Forever's newer ones; classic quests such as 128 have none) and an empty
  draw can't be told, so the default is "Our areas" (the mock's T3 had the Blizzard-style area). Our marks sit at the
  game's quest-blob level (2007), over the art and fog, under every pin. Questie's markers are the size they are on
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
  its TrackerFocus; read only). A Questie section in the cog (only with Questie): the glow, the skip. The cog tidied to
  the approved groups (Layout, Look, Quest chain, Map, Questie, Quest list) with plainer words; saved names and
  values kept. "Show XP on" became "Show step text on": that setting (db.chainRows) picks the rows with the step line.

## The XP bar in the game's look (14 Dec 2026)
- The user's pick H1 + N1 (mock: CQL-session-prompts/xp-game-bar): the game's XP bar height (fill 10 = its 18 px; the user: no gap, part of the frame), the footer cut to
  the bar's height (the seam on its top, its foot on the lip; the window 558 -> 554.4, the panes unmoved), its
  twenty dividers and frame lines, its purple (0.58, 0, 0.55) on the client's UI-StatusBar texture. Kept: ice blue ready
  part, the dashed selected part. "Remove the glyph": no crest, diamond, halo, pulse or level sweep; turning green is
  the only sign that the ready or selected XP would level you. The crest/tooth/fill TGAs are now unused (not deleted).

- D4 dividers (14 Dec): `xp_divider`, bronze from the seam to the lip, 5 px wide, whole screen pixels.
- E10 ends (14 Dec): built, then dropped the same day: drawn ends overlapped the frame (the user).
- The window's border on top (14 Dec, the user: "the outer border … should be on top of all of the artwork"): the
  NineSlice at L+24, over the panes (+12), seams (+20) and the bar's top (+22); the title, close button, portrait
  ring, cog / lock / maximise and toast at L+26 (the ring's corner metal +27). The footer seam and the bar run
  `xpf.tuck` (3) under the border each side, as Blizzard sets its bars into frames (border over the fill); the bar's
  maths keeps the visible span. Fixes the seam's 3 px gap on the right (it ended at sec.xr, the bar at c2). Replaces
  F6 point 4 (the bar's top over the frame art), which only served the crest, now gone.

- 14 Dec, the user: the hover showed the game's blue area and our glow together, which was hard to follow. Now one
  setting, "Show quest areas with: Questie / Blizzard / Both", applied the same way to the picked and the hovered
  quest (the pick glows too, a little stronger). The old area / glow / skip checkboxes and the Questie group went
  (db.mapShows, mapHoverGlow, mapGlowSkip cleared at load). Never doubling is automatic: no glow of ours where
  Questie glows its focused quest, no area of ours for the game's super-tracked quest. Blizzard's area alone was
  not made the default: most classic quests have none, while Questie knows nearly every quest's spawns.

## The XP bar: earned + ready only (14 Dec 2026)
The user, after the XP colour round (https://claude.ai/artifact/NJr9mmdkaB1NYCs9ruKnfF, source
`..\CQL-session-prompts\xp-colour-swarm\v2\`; plan `..\CQL-session-prompts\xp-colour-swarm\BUILD-PLAN.md`). Supersedes
the selected-quest parts of "Design round build D", "Footer round F6" and every later XP bar section (the dashed part,
its ghost fill, the green dashes, the "(+N XP)" in the centre text, the tooltip's selected row, the march and glint).
- The selected quest is not on the bar at all. The bar shows two things: your XP (earned) and the XP your completed
  quests will give you (ready). The ready part turns green when earned + ready reaches the level's max (it levels
  you). Selecting a quest no longer redraws the bar.
- Colours "Rested & ice" with a lime level-up: earned `#1f4fbf`, ready `#3fc0e8`, levels you `#a8f07a` (1.55:1 over
  the ice, the clearest step of the round). The tooltip's swatches and mini bar match.
- Texture: a soft rounded tube in the style of ElvUI's Melli (the user's pick), as CQL's own `xp_bar.tga`, drawn by
  `tools/themes/xp_final.py` from a profile we wrote (EllesmereUI's file is all rights reserved: nothing taken from
  it). It replaces the client's UI-StatusBar on the bar.
- Where the colours meet: a feather 24 screen px wide (13.3 units at 1.8), centred on the earned part's end, never
  more than 1.4 x the shorter part; none with no ready XP. Green when levelling (it fades blue into lime).
- Shimmer: the "glass top light" only, still: white, added, .20 fading to nothing over 4 screen px a pixel under the
  fill's top, over the whole fill. Nothing on the bar moves (the user's no-unseen-animation rule).
- Dividers: both offered, a setting (db.xpDividers, the cog's Look > "XP bar dividers"): "Bronze posts" (the D4
  posts, the default) or "Hairlines" (a dark .55 and a light .07 screen pixel per segment, over the fill's rows).
- Centre text on hover: just the numbers ("13,354 / 21,300"). The cap's "Maximum level" and the level 60 stone stay.
- The Spark idea is dropped (its switch, textures, colours, layout key; a saved `spark` is ignored): 13 ideas now.
  `UI/Footer/XPDash.lua`, `xp_dash.tga` and `xp_glint.tga` are deleted (`ns.XPPixel` moved to `XPBar.lua`).

## The list / page grip's drag (14 Dec 2026)
- The user: "If I drag and I drag it below a certain point on the quest log, it jumps back up to the default position.
  And then if I do the same where I kind of go up, it does the same", and asked for the drag to be "very tactile ...
  to the highest degree of polish possible". The cause: a drag past a 0.1 / 0.9 share was read as "no split" and laid
  out at 0.4. Now `L.SplitHeight` holds any number at the limits (the list's 90, the page's 150) and only a missing
  or NaN split means 0.4.
- The feel (`UI/Frame/MapGrip.lua`): the grab's offset kept (the seam moves exactly as far as the cursor); past a limit
  the seam leans at most `give` (6) further under growing resistance, its glow dimming, and settles onto the limit in
  0.14 s once let go (the limit is what is saved); back inside, it follows again. Glow 0.55 hovered, full held. A
  double-click glides to 0.4 in 0.2 s; a drag's click never counts toward a double-click. A drag ends and saves when
  the button is let go off the grip (`IsMouseButtonDown`) or the grip hides (Swap, the window shut). The cursor is
  never changed (the Edit Mode decision above). Only the user's own click or release starts a glide.
- The tooltip was "Drag" / "to trade the list's height for the quest's" / "Double-click for the default"; now "Drag to
  resize" / "Double-click to reset", hidden for the drag.

## The list's rows, the breadcrumbs and the header's edges (14 Dec 2026)
- The user: the quest title "should start flush with like the zone name. Left aligned, and then the chain icon should
  kind of then be moved to the left". Now the title starts where the zone's name does (26.4) and the chain icon sits
  centred under the zone's fold button (`L.quest`).
- The breadcrumbs' Blizzard texture "doesn't fit inside of our area. It's kind of breaking out". Now Blizzard's nav
  bar is its buttons' 30 high with its inset border (3 below and at the sides) centred in the band, and the map's
  filter button with its red reset badge sits whole at the band's end, the badge level with the bar's top
  (`L.mm.crumb`; the filter button is moved and put back like the nav bar, `UI/Frame/MapDock.lua`).
- The header is not "flush with the top" nor "on the right hand side ... make sure that our inner contents are flush
  with the frame on all sides". Map mode now lifts the headers' row 2.6 (`L.mm.lift`) so it meets the frame's top bar,
  and the window ends 6.1 past the panes as it starts 6.1 before them (`L.SetWidths`' trim: the mock's 1.7 kept for
  C2's seam, which Map mode has none of): 1046.6 wide, the panel still 330.
- The handle (14 Dec, the grip art round: `..\CQL-session-prompts\32-grip-art\`, a playground of 13 handles, 11 painted
  by Codex): the user picked "13 Scroll Rod - Large - Soft". The pill (which read olive: its blue art under the gold
  tint) gives way to `GripRod.tga`, a dark wood rod with bronze ferrules and finials and a leather-wrapped grip, drawn
  across the panel 10 units high on the seam; hovered and held an added-light copy of it brightens it (0.22 / 0.38).
  "Soft" glow: the seam's glow 0.3 hovered, 0.55 held (0.3 leaning on a limit). The grip's hit is 12 units high.
  `GripPill.tga` is no longer used (kept until the user says).
- A wider grab (14 Dec, the user via the main session: "more forgiving", the art no bigger): the grip takes the mouse
  8 units up into the list's foot and 10 down into the page, across the panel (21.4 high in all, was 12). The list's
  rows stop 4 above the seam, so its last row loses at most 4 of its 18; the page's text starts 13 below, so nothing
  on it is covered. Over the page's Quest | Chain strip it reaches 3 down only, clear of the tab labels.

## The header bar, round 2 (14 Dec 2026)
Relayed from the main session (the user's words, as given): "make the chevron buttons more compact if at all
possible ... Keep Blizzard's own art and keep it fully inside the band"; the collapse-all button "doesn't update its
text between 'Collapse all' and 'Expand all' ... right-align it so it is the same size as the window's close X above
it and shares its right edge"; the title bar's buttons "cog, lock, maximize, X. Keep the spacing even."
- Done: Blizzard's nav bar and the map's filter button drawn at 0.875 (their 12-point text at our small, 10.5): the
  bar 26.25 high, every crumb 12.5 % narrower, both still inside the band (restored to 1 when the map leaves).
- The fold button's tip says what a click does now, again when it changes under the mouse. In Map mode (map left) it
  is the close box's red face (19.66) with the same right edge, 2.4 past the header's end onto the rail; mirrored, it
  keeps its place at the header's end.
- The title bar runs cog, lock, maximise, close, 2.67 apart (L.SetMapLayout).

## Level headers across the seam (15 Dec 2026)
Relayed from the main session: the band over the map (crumbs, filter button) and the list's header (glass, All |
Ready, fold button) are different heights, their feet not level across C1. "Make the two bands exactly the same
height ... pixel for pixel"; shrinking the left, growing the right or meeting in the middle were all fine, "pick
whichever looks best", the contents centred in each.
- Measured in game: the band 39.77 high, the list's header 24.44, the same top. Three takes shown in game: middle
  32.22 (crumbs as they were), left down 24.44 (the crumbs would drop to 0.67, about 8 pt), right up 39.77 (the list
  loses 15.3). Picked the middle: both 32.22 (`L.mm.head`; `L.SetHeadHeight`, Core/Widths.lua), the crumbs still
  0.875 and just inside the fill, the window 546.85 high (7.55 shorter: the map keeps its size), the list's header 7.78
  taller with its items on the new middle. Level in game, map left and mirrored (foot line on the same pixel rows).
- Side effect: the panel is 15.3 shorter, so a pinned rewards block of three items stays the compact strip even with the
  grip at the top (the full block needs 178 of 344 at most half); Swap's page view still shows it in full.
- Round 2 (the user, same day): "just ... the inner bit ... We don't have this like outer bezel bit at all ... flush with
  the top frame and then flush with the bottom border, which means we can kind of shrink it a bit more without having
  to reduce font size". Now the nav bar's inset border (WorldMapNavBarTemplate's InsetBorder* textures) is hidden while
  docked and shown again on release; the bar (26.25 at 0.875) fills the band's fill, so both headers are 28.47 and the
  window 543.1. And over C1 in the headers' row: "a different divider here, which is kind of like a gray, kind of like
  embeveled, kind of like what we did for the quest rewards section ... the vertical border bit, as a separator
  between the two headers": the gold seam now starts under the headers' row; over it, the header's fill and foot line
  with a grey groove (dark 1.11 + pale lip 0.56, fading at both ends; `L.mm.join`, C.headGroove / headLip).
- Round 3 (the user, same day): "Is it possible to remove that and just have the inner accordions as flush as possible
  without the extra stuff around it?" Built: the nav bar's tiled background and bevelled overlay are hidden too while
  docked (back on release), so the crumbs sit on the header's own fill (take A of three shown in game; B also trims
  each crumb's soft top/bottom bevel, C keeps Blizzard's dark bar with its edge strips cut). "the icon there for ready
  is gone": the Ready tab has no icon. "shift them all to the left a wee bit ... so as our button can fully show": the
  title bar's four buttons sit `L.mm.max.shift` (5.2) further left, so the fold button under the close box clears the
  frame's rail. "make sure that's center aligned properly": All | Ready measured centred in the band already (ink rows
  214-228 in a 199-244 fill, 14 px either side in its tab); a take with the pair centred between the glass and the
  fold button was shown. The user's pick: "Keep A + T1" (crumbs on the header fill, the pair by the fold button).
- Same day (the user): "the core button to be vertically centered aligned ... If we have the red X on that button ...
  Just allow that to overlay our the top": the map's filter button is centred in the band's fill (`crumb.filter.y`
  gone); its red reset badge falls where it falls.

## Swap's right-click Back and the page's type (14 Dec 2026)
The user: in the Swap view a right-click should do the same as Back, "a quick way to backtrack". Then, of the hint
options (CQL-session-prompts/34-swap-back): "use the mouse glyph ... vertically center aligned with the rest of that
row ... after the button, say the word or, and then we have that glyph", then "add the text ... and then after that,
it'll say the quest page".
- Right-click counts on our own frames on the quest's side only (page, strip, header row, Back); never the docked map,
  whose right-click is Blizzard's zoom out (UI/Frame/Swap.lua). The row reads "Back  or  [mouse]  the quest page".
The user on the page: "I don't want the Morpheus font for the quest title. It looks a little bit too weird. I'd rather
it just be a normal title where it's not all uppercase, and I don't want description to be all uppercase either, and I
don't want rewards to be all uppercase either", in "the font that is used in the ... body".
- The title is Friz at the scale's 14 (`heading`) in C.title; Description and Rewards are written as is (Friz 13, ink).
  This undoes the capitals of the page review's "Ledger caps" and the Morpheus title; the drop cap stays Morpheus.
- Later the same day, asked what font Blizzard's quest pane uses for its titles (QuestTitleFont, Morpheus 18) and whether
  to match it, the user picked "Morpheus 18, as Blizzard": the page title is Morpheus at the scale's `title` (18) again;
  Description and Rewards stay Friz as written.
- The turn-in line: "make it so as the map icon is actually on the left-hand side of that line ... consistent with what we
  have for the quest chain bit below. And then maybe make it a slightly different color, maybe like a tinge of blue". The
  icon sits as the chain link's (L.link), the whole line in C.turnin (blue), C.turninHot under the pointer.
- The chain panel (same day): the sub-header gets a grey hairline under it, "stronger in the middle and then kind of fades
  out as it kind of goes towards the edges"; "Step N of M" a size down (small) under "Quest chain" (body); the step titles
  "a slither bigger" with the second line kept: on the scale that is body (12), the user's pick over an off-scale 11.25.

## The rewards block (14 Dec 2026)
Our rewards block (db.mapRewards "cql"), from a playground of three rounds (`CQL-session-prompts/33-rewards`, the
artifact "CQL rewards"). The user's picks: "Go for row under heading. For the reputation, go for figure plus count.
And then for fixed items, just go for ink rows", on round 3b's "soft hollow, deeper ... flush with ... the rewards title
and also the reward below ... a wee bit of padding for the inside".
- XP, money and reputation are medallions (Codex's bronze ring, `Media/MedalRing`, round a circled icon; the figure
  beside it) in a row under the heading's rule, wrapping when the row is full. Reputation is ONE medallion however many
  factions ("can be 5 or even 6 ... long names"): the biggest gain (or the smallest loss) as its figure, the count on a
  badge (`Media/CountBadge`) when more than one, every faction in its tooltip (gains green, losses red).
- Choices: two columns of ink rows (a 28 icon with its quality ring, red when unusable; the name in quality ink, two
  lines at most) under "CHOOSE ONE · 1 of N" in small caps, in the soft hollow (`Media/RewardHollow`, nine-sliced, the
  playground's "hollow2" made in `tools/make_art.py`): its edge on the page's edges, 9.6 / 10.6 of room inside.
- Fixed items: ink rows under the hollow ("ALSO" when there are choices); a lone one takes the full width.
- No chosen-reward glow or picking: the log is read-only ("we're never going to be accepting in here").
- The old plates and cells (`K.MakeReward`, `K.MakePlate`, pools labels / cells / plates) are gone; Blizzard's block
  (`PageRewardsBz.lua`) keeps its own slots.

## The page's turn-in line and chain line clicks (14 Dec 2026)
The user: "Turn in to Calor, Duskwood" (Worgen in the Woods) and "Sven Yorgen" (Sven's Camp, complete) gave "no
highlight and no ping" when clicked; the "Quest chain" line should close the chain on a second click, a toggle that
shows open and shut as the map's chain button does.
- A click on the turn-in line turns the docked map to the NPC's zone (`D.Focus`: `C_Map.OpenWorldMap`, also after the
  user browsed away; a map the game shut opens again) and marks the NPC (`UI/Frame/MapPing.lua`): Blizzard's own map
  ping rebuilt in our frame on the canvas (its `MapPinPingTemplate`: `UI-Minimap-Ping-Expand` grown 0.5 to 1.2 over
  0.575 s while it blinks twice, two loops, at the ping pin's scale and level; what `PingQuestID` shows), and the game's
  POI glow (`UI-QuestPoi-OuterGlow`, added, warm) under it while the turn-in stays picked. The game's ping itself is
  not called (`PingQuestID` / `PingPin` acquire pins from our code: taint, as above). No sound.
- Where: Questie's finisher pins for the quest on that map (read only: `QuestieMap.questIdFrames`, a frame's data /
  x / y / UiMapID; one per spawn, at most 4), else the NPC's place from Questie's data with the game's turn-in POI
  drawn there (disc + "?", greyed while the quest isn't ready: Questie draws no finisher before then). The same with
  every "Show quest areas with" choice. Not built: calling Questie's own `MapIconFlash` (it hides every other Questie
  icon and sets its waypoints' solo mode). Look chosen without a mock: it is the game's own ping.
- Hover: C.turninHot, underlined as the chain link (one-line form), the icon lit (its copy added at 0.6), a tooltip:
  "Turn in to NPC", the zone and coordinates, "Click to show NPC on the map".
- The chain line: a toggle (`ns.HideChain`, the Quest tab in the tab place). Open reads as the map's button lit: the
  chain icon lit (added copy) and the underline kept; it follows the button, the row menu and Esc (`ns.SyncChainLink`
  on every drawer render); its tooltip says Show / Hide.
- The two lines moved to `UI/Page/PageLinks.lua` (PageBlocks.lua was over 400 lines).
- Then the user: "whenever they click that one, that it just makes it close the quest chain box" (the drawer hid the
  ping): a turn-in click shuts the chain's drawer (`want` off and saved); the tab place has no drawer to shut.
- The ring at Blizzard's size was too faint on the 4K screen: it is added (ADD), 64 grown 0.5 to 1.5, over two added
  warm glows (64, alpha 1). Then the user: "make it do the ping twice at max ... And then slow it down by about 1/5":
  one loop (two flashes) and `L.mm.ping.pace` 1.2 on the grow and the blinks (about 1.4 s in all). Game-checked.

## The rewards pinned, bigger medallions (14 Dec 2026)
From the playground `CQL-session-prompts/35-rewards-pin` (artifact "CQL rewards pinned"). The user: "go with recommended,
but for the medallion size, start with 24. The figure beside it, go with 12. For the reputation icon, go with the
handshake. ... For the count badge, go with the big dark disk, but ensure that ... the number fits with inside of it
comfortably."
- Pinned is the default (db.mapRwPin "pin"; "Pin rewards to the bottom" in the cog, now for ours and Blizzard's block
  alike; "flow" puts them back at the text's end). `UI/Page/PageRewardsPin.lua`: its own
  frame over the page's foot under a hairline; the scroll area (and its fade, its bar) ends above it.
- The step-down ("Recommended"): the whole block if it fits in half the page (and the text keeps 66 above it); else the
  compact strip (medallions beside "Rewards", "CHOOSE ONE · 1 of N · ALSO k", 24 icons in rows); else the medallions
  alone pinned, the items at the text's end; else all of it in the flow (`Logic.RwPinMax` / `RwPinPick`).
- Medallions 24 across (icon inset 4.08), the figure Friz 12. Reputation's icon is the chain panel's handshake
  (`Achievement_Reputation_01`, the game's own 64 px icon). The count badge is Codex's dark disc
  (`tools/art-src/count_disc.png` into `Media/CountBadge` by `tools/make_art.py`, its rim widened to read at 16): 16
  across, centred 1 in and 2 up from the ring's corner; the number white, outlined, Friz 10.5.
- The badge's number dead centre (15 Dec 2026). The user: "is it possible for the number to be in the dead center, both
  vertically and horizontally of that badge all the time, no matter what number it is, going between 1 and 9?" Friz's
  digits sit off their box (up to 1.6 px high and left at 4K), so each is nudged by its measured offset (Layout
  `rw.medal.nx[n]`, `ny`). Vertically the game snaps text to whole pixels: every nudge from -0.15 to -0.45 lands on
  the centre, so -0.3 (the middle). Checked in game: all nine within half a pixel both ways.
- The divider above the pinned rewards (round 2, 15 Dec 2026): the user picked "Engraved, weight 2, long ends" from
  the dividers line-up. A 2-unit line of dark brown (C.rwGroove, 0.6) with a 1.2-unit pale lip under it (C.rwLip, 0.75),
  6 in from each side of the page, full across the middle half and fading to nothing over a quarter at each end (three
  textures a line, horizontal gradients); the pin's top 7 -> 9.2 to make room, as the mock. Was a 0.7 hairline.
- The pinned block moves with the page (15 Dec 2026). The user: "whenever we do the right click to close the quest
  description page, like the whole page and everything on it should do the shrink and move as a part of that ... the
  current divider actually stays put". Swap's slide moved only the page's text frame; the pin is placed on the window,
  so it now slides the same x (`ns.ShiftPin`, called from SwapMotion.lua's shift; a draw mid-motion keeps the shift).
- Checked in game 15 Dec: the groove draws as built (the dark line 137,95,44 then the lip 245,219,170 over parchment
  220,170,100; a wide zoom blurs the two into the parchment, so check it at native size). 80 ms into Back the text and
  the pinned block had both moved 26.9 units. The right-button squeeze (a Scale animation on F.page) shrinks only the
  page's own art in this client, not its child frames: the text and the pinned block both stay full size (as before).
- Softer dividers on the quest page (15 Dec 2026, relayed). The user: "is there any way for all of the dividers that we
  have on the quest page be a bit better? Maybe kind of like following the pattern that we have elsewhere, where it's
  kind of stronger in the middle and it kind of fades out towards the edges. I just want them to be softer, overall.
  As you can see here in the rewards section divider bit, it is cutting through the reputation badge." Every divider
  on the page is now a soft rule (`K.SoftRule`, `PageInk.lua`): two even halves, clear at both ends and full only at
  the middle, as the chain panel's rule. That covers the title's and the headings' ink rules, the pinned block's
  Rewards rule, the compact strip's divider (top to bottom) and both lines of the engraved groove (was full across its
  middle half, "long ends"). Colours and peaks as before (rule 0.55, groove 0.6). The pinned Rewards rule sits a
  heading's gap (3) under a reputation count's badge when the medallions share Rewards' line (the badge hangs 6 under
  them; only then is the block 6 taller).
- The engraved divider's lip (15 Dec 2026, relayed). The user: "for the engraved divider that we have at the top of
  the rewards section, where it's kind of got that white sheen, is it possible to kind of maybe not make it so white?
  Is it possible to make it like a lighter shade of the top bevel bit?" C.rwLip is the groove's own brown made light:
  hue 30 and saturation 0.68 as C.rwGroove, lightness 0.77 (236,196,156; was 255,238,198), alpha 0.75 as before.
- The reputation medallion setting (15 Dec 2026, relayed). The user: "add in an option to the settings regarding if
  they want to be able to see the reputation medallion in the quest rewards area." `db.repMedal` (unset = shown, false
  = hidden; `ns.RepMedal`): the settings window's Quest page, Rewards, "Reputation medallion" ("The reputation a quest
  gives, each faction in its tooltip"), greyed without Questie (its only source) or with Blizzard's rewards block. Off,
  the medallion goes from the page's flow and the pinned block alike.
- The pinned block slides inside a still clip (15 Dec 2026). The user found Back "kind of broken" after the slide: the
  block slid 30 units past the page's right edge, over the window's border, where the text stays inside its scroll
  area's clip. Now F.rwPin sits in its own clip frame (child of F.page, SetClipsChildren, placed where the block rests),
  so it is cut at the page's edge like the text. Checked in game at 10x slow: both cut at the edge; tooltips still open.
- Measured in game (15 Dec): right-click Back animates (the page fades 0.95 to 0 as the text and the pin slide 4.3 to
  30, the list fades in). The squeeze (SwapSqueeze, a Scale animation on F.page) shrinks the page's own art only: the
  text and the pin keep their size with or without the pin (hidden entirely: the same), and F.pageArea is placed on the
  window (ns.Place(area, f, ...)) as in HEAD, so this is how it has always drawn here.
- The squeeze on a quick right-click, measured per frame (15 Dec): the hold starts on the press and Back on the release
  at once; the page is gone (alpha 0) by the 5th frame while the squeeze is under half way (< 1% smaller), so a quick
  click hardly shows it; held, the parchment's corner moves in ~3 px, the text stays crisp. As built (SwapPress.lua,
  SwapMotion.lua unchanged but for ns.ShiftPin); scaling the text too would bring back the row's "jittery" text.
- The squeeze back to the page alone (15 Dec 2026). The user: the squeeze no longer felt as when it was first built
  ("pressed in, then away"). Cause: a later change (02:23) squeezed the text's clip and the pinned rewards' clip with
  the page. In game a Scale animation on a frame that clips its children hides every icon inside it while it plays
  (turn-in, chain, reward medallions vanished at 98.5% and 90%) and leaves the text full size, cut at the clip's edge.
  SwapPress.lua squeezes F.page alone again, as first built; test_swapmotion checks the clips never get one. Checked
  in game after /reload: held at 98.5% every icon stays and Back shows pressed; right-click Back lands on the list.
- The "away" punch back (15 Dec 2026). The open/back session's smoothing (DECEL 0.05,0.7,0.1,1 to 0.33,1,0.68,1) also
  drove the outgoing content's move, so the page's text left at 4.3 of 30 units in Back's first frame instead of ~13:
  the "pressed in, then away" the user missed. The outgoing move has the first build's curve again (AWAY in
  SwapMotion.lua); the incoming content and the fades keep the gentler ones. In game, Back per frame: text 14.1 at
  page alpha 0.94, 23.1 at 0.53, 25.9 at 0.04, then 30.
- The page's pushed look (15 Dec 2026). The user: holding the right button, "only the parchment paper in the back"
  moves; "it doesn't feel like my right click is pressing". No animation reaches inside the page's clips here (a
  Scale hides their icons, a Translation does nothing), so the press is by placement: while held, the text area and
  the pinned block sink 1 unit right and down (`swapMotion.sink`, Blizzard's pushed label) and a dark wash
  (`C.pagePress`, 16%) lies over the whole page; let go, both come up at once and Back takes over. The parchment's
  squeeze stays. The wash is shown before the squeeze starts: a frame shown while its parent's Scale plays drew as a
  small square. In game: held, parchment (207,157,94) to (173,132,78), text 2 px right and down; let go and after
  Back, exactly as before; no errors.
- A quick right-click finishes its press (15 Dec 2026). The user: "Yes, this feels right" (the pushed look), then
  "Yes, finish the press": let go over the page before the press has fully shown (`swapMotion.press`, 0.09 s), it
  stays pressed for the time left, then comes up and goes Back (`ns.SwapPressTakesBack`, called by Swap.lua's
  right-click; C_Timer). Held longer, Back goes at once on release as before. Measured in game on a quick click: the
  squeeze reaches 1.00 at 89 ms with the page sunk, washed and fully shown, then Back fades it (0.95 at 97 ms).
- The press leaves with the page (15 Dec 2026). The user saw a flicker on letting go: the wash and the sink came up
  as Back began. Now a right-click Back keeps them (SwapPress.lua goes Back itself, then sinks the text area again
  after Back's relayout placed it afresh) and they come up at the motion's end (ns.SwapPressDone), when the page has
  gone; let go off the page, they come up at once as before. In game, a quick click per frame: wash on and text sunk
  (57.6) on every frame from 0 to 179 ms while the page fades 1.00 to 0; afterwards wash off, text back at 56.57.
- Performance and smoothness review of both motions (15 Dec 2026). The user: the crossfade "doesn't load in as snappy
  as before" and the rewards, divider and frame look "really jittery"; asked to make both far more performant and
  smooth. Measured in game first: no performance problem (8-12 ms frames, ~107 fps, one relayout on the first frame,
  3 placements a frame after). What was wrong: (1) the crossfade's list faded out evenly over the whole 0.2 s while
  drawn over the page, so its rows lay over the page's text for most of the fade (the muddle seen as jitter), and the
  page came in on the gentler curve; (2) the slide moved by fractions of a pixel: text snaps to pixels, textures don't,
  so the rewards' numbers and icons stepped apart; (3) every frame re-anchored the page's text frame, even with nothing
  moving. Now (SwapMotion.lua): the crossfade's page comes in on the first build's snappy curve (SNAP) and the outgoing
  pane is gone in the first 30% (`swapMotion.out`); the slide stands on whole screen pixels (ns.XPPixel); a layer is
  re-anchored only when its pixel changes. In game: crossfade open, list 0.28/0.10/0.04 and page 0.41/0.64/0.74 over
  the first 3 frames, 0 placements a frame after the first (was 3); slide positions all multiples of the 0.556-unit
  pixel. test_swapmotion checks both, and that a crossfade frame re-anchors nothing.
- Both motions as one dissolve (15 Dec 2026). The user: still "a jitter in the middle ... like it's going in steps",
  the crossfade's overlay not holding on a quick click; "make this 100 times smoother ... gliding along butter".
  Recorded per frame: the slide faded one pane out before the other in, so the middle frames were near-empty (Back:
  page 0.34, 0.10, then list 0.18, 0.36); the strong ease-out jumped 41-45% in a frame; the pinned rewards' medallions
  and the press wash sit above the list's frame levels, so they floated over it. Now (SwapMotion.lua): the list lies
  over the page, so only its alpha moves (out as a page opens, in on Back) and the page under it stays whole; the
  rewards' clip and the wash show as much as the page does (1 - list alpha); everything moves on one curve that starts
  from rest (GLIDE, cubic-bezier 0.2, 0, 0, 1: 2% in the first frame, half way at 20%); the old staging's `out` and
  `turnOut` are gone. In game per frame: page 1.00 on every frame of both styles; slide open list 0.97, 0.82, 0.65,
  0.51 ... and text 29.4, 24.4, 19.4, 15.6 ...; quick-click Back's wash 0.97, 0.77, 0.59 ... with the list coming in.
  Frame pacing seen (not changed, the user's settings): vsync off, the frame rate capped at 120 (~115 fps).
- Fade through: the writing never doubles (15 Dec 2026). The user: the crossfade "doesn't go to like 100% opacity at
  any one point ... it just stops like halfway there and then just completely disappears"; on a quick click "the text
  and stuff stays on afterwards for a bit"; do what the best do, and restructure if needed. Recorded per frame: the
  dissolve drew the list's writing over the page's (both readable mid-motion), GLIDE's tail left the outgoing pane at
  10-30% for over half the motion before it was cut, and the header's controls switched at once; the list's surface is
  dark slate, the page bright parchment. Now (SwapMotion.lua) Material's fade through and shared axis (MDC-Android
  FadeThroughProvider, threshold 0.35; MaterialSharedAxis X; standard easing 0.4, 0, 0.2, 1): the slate crossfades over
  the whole motion, the outgoing writing goes in the first 35% of the eased progress and the incoming comes after it,
  never both; the slide runs the whole motion; a turn starts where it stands (`swapMotion.seam` scaled by the outgoing
  writing). In game (~8.5 ms frames): fade open, the list's writing gone by ~60 ms, the page's 0.03 to 1.00 after it;
  slide text 30 to 0 (Back 0 to 30); four fast open/Back pairs, worst overlap of the two writings 0.000.
- The list's controls on one frame (15 Dec 2026). The user, through the golden-tests chat: "I'm ready for the hit to
  be taken if what you think is the best pattern and structure", "Yes, send this decision. Go ahead." `F.listCtl`
  (Toolbar.lua) holds All, Ready, the divider, the search and the fold: Swap's page hides it as one, the motion fades
  it with the list's writing (each control was hidden on its own, so the row popped). Goldens rebaselined once for it
  (`golden.py --remap`: only F.listCtl and the controls one level under it).
- Back on the release (15 Dec 2026). The user: "a quick right click will actually finish the animation. So if we do it
  quickly, that's why it feels like it's not as snappy". The wait for the press ("finish the press", above) is gone:
  Back starts on the release and the squeeze goes on to its end as the page leaves. In game: Back 1.3 ms after the
  button came up.
- A deeper page squeeze (15 Dec 2026). The user: "make the squeeze just a little bit more pronounced ... a little bit
  too subtle". The page 98.5% to 97.5% (`swapMotion.page`), the wash 16% to 20% (`C.pagePress`); the sink stays 1 unit,
  Blizzard's pushed-text offset. In game, held: the parchment draws in, every icon stays, Back pressed.
  Then the user: "now it's become jittery because of the text. Maybe we need to revert that": the page is back at
  98.5% (the text doesn't scale with the parchment, so a deeper squeeze moves the paper under still text); the 20%
  wash stays (a still layer). Recorded in game, a quick click per frame: the text sinks 1 unit on the press, stays
  sunk through Back and comes up at 157 ms with the page gone; its writing fades out over ~40 ms.
  Checked in game at a test squeeze of 0.9 (then 0.985 again), both rewards looks: only the parchment shrinks; the
  text, the medallions and Blizzard's pinned block keep size and place. Nothing scales the page's text.
- Codex's reviews (the rewards round's six, this build's two): with the medallions alone pinned, "Rewards" stays with
  the items in the flow (one heading); header-only factions left out of the rep medallion; an empty item tooltip falls
  back to the item, then its name; a pooled part's open tooltip follows a re-render or shuts when it hides; the rep
  medallion's hit area takes in its figure and badge; "CHOOSE ONE" drawn on the hollow, above its shading.
- Checked in game 15 Dec (Worgen in the Woods, faked items): Swap pins the full block (2 choices + 1) or the compact
  strip (10 + 2); the split's least page pins the medallions alone, its most the strip; the badge reads 4 (Alliance
  out); the figure's hover opens the rep tooltip. Found there: after SetItemByID on an item the client lacks, the
  tooltip ignores SetText until SetOwner again, so each fallback starts afresh.

## Map mode's window as one piece: Esc and layering (14 Dec 2026)
The brief: Esc closed the docked map and left the window open with a "map has been closed" note; another add-on's
window covered our frame while the map, its pins, the chain button, the breadcrumbs and the filter drew on top.
- Esc (the user: "escape should just exit the entire thing. Even if we are inside of a quest, escape shouldn't do the
  back"): one Esc closes the whole window, with the abandon popup, Swap's quest page, the Map pane and the docked map.
  This replaces the popup's and Swap's Esc steps (above). The game's Esc (`CloseAllWindows`) shuts its UI panels, our
  docked map with them, and `UISpecialFrames` in the same press, so a step could never keep the map. Reopening shows the
  window as it was (as after the X), the map docked again.
- Never `RegisterGameMenuEscHandler` (tried first): its `table.sort` runs in our code, and the game's own Esc handlers then
  run tainted; in game every Esc was refused (`SpellStopCasting`, `SpellStopTargeting`, "CleanQuestLog has been blocked").
- The game shutting the docked map in any way (M on a windowed map, Esc, another panel) closes our window too
  (`MapDockWatch.lua`); no note. M on a maximisable map still maximises it and our window steps aside (as before).
- Layering: the window, the docked map and the layer over it (`F.mmOver`) share the window's strata (MEDIUM); the
  map's filter button (HIGH by its template) goes to that strata while docked and back on release. In game, toplevel
  frames of one strata draw in raise order (`GetRaisedFrameLevel`), not by frame level: our face drew over the map at
  levels 11 vs 32 after a click on it. `ns.Stack` (`UI/Frame/Window.lua`) raises the three in order whenever one of
  ours was raised out of turn: after each click (GLOBAL_MOUSE_DOWN, the next OnUpdate), each dock tick, and on show,
  dock and new levels.
- The game's panel manager raises its open panels in order (left, the map; then center, right) when one opens: a
  panel it raised after the map (the character pane opened over the window) is raised again after ours, so it stays
  on top. New allowed calls on Blizzard frames: `Raise` and `SetFrameStrata` on `WorldMapFrame` and its filter button
  while docked, and `Raise` on an open UI panel (what a click on it does); a protected panel is left alone in combat.
- Game-checked: the character pane both ways round (it opened over us; a click on our title or map brings all of ours
  over; a click on it sends us under), Esc from the list and from a Swap page, X, L, `/cql`, M, no blocked action.
  Forever Leveling BiS is HIGH strata, so it always lies over our MEDIUM window (whole, map included). Combat and the
  abandon popup's Esc: offline only.

## Swap's open and back (15 Dec 2026)
The brief: make opening a quest and going back in Swap feel tactile and high quality, subtle, in the game's idiom,
interruptible, never animating unseen. Playground: `CQL-session-prompts/35-open-back/` (published as "Open and back
feel"). The user's picks, word for word:
- "press both; squeeze row subtle; motion fade; open 200 ms, back 160 ms; ease decel; mid-click turn; right-click btn +
  page squeeze subtle; return mark none; sound book" and the same with "motion axis 30u", and "I want instant, the
  crossfade, and the slide and fade. So they have an option to choose from" (instant = "the way it is today").
- "The squeeze should be on the right click close" (the page squeezes while the right button is held; the row's
  squeeze on a left press stays, as picked).
- Built: `db.swapMotion` "instant" / "fade" / "slide" (the cog, Layout: "Swap opens and goes back": At once,
  Crossfade, Slide and fade). Default "slide" (my call: the user's last pick; one click in the cog changes it).
  `UI/Frame/SwapMotion.lua` (the motion), `SwapPress.lua` (the presses); sizes `L.mm.swapMotion`.
- In game the panes (their art) fade in place and only what they hold slides (the list's rows, the page's text,
  inside the clips they already have), so nothing slides over the docked map; the mock slid the whole pane. The
  pinned rewards and the button strip fade with their pane. The press and the sounds go with the motion: "At once" is
  exactly as before (no press, no sound). Sounds: IG_SPELLBOOK_OPEN / CLOSE (the mailbox letter's book).
- "Strong ease-out" is CSS's cubic-bezier(0.05, 0.7, 0.1, 1) in a Lua stepper (the game's AnimationGroups only ease
  IN / OUT / IN_OUT); the squeezes are the game's Scale animations (OUT), held by a long end delay.
- Game-checked 15 Dec: all three choices, the row press and let-go off the row, the right-click hold (held, Back
  pressed), a turn mid-Back, Esc mid-motion (ends at once; reopens on the page, still), /reload loads the new files.
- 15 Dec, the user: the row's squeeze "causes the text to look weird and it looks jittery ... make it 100 times smoother";
  on closing "the slide-in is very, very quick and doesn't really match the mock feel". Measured in game (110 fps, no
  stalls): the picked strong ease-out moved 45% in the first frame, and the incoming content slid while still clear
  (on Back about 4 of its 30 units were seen). Now: an ease-out cubic (0.33, 1, 0.68, 1), the incoming content slides
  only once it shows (all 30 units seen), a stalled frame slows it (steps of 50 ms at most), and the row's squeeze is
  its tint only (the text stays crisp, 1 unit in). The page's right-click squeeze still scales the page.
- 15 Dec, the user: an option to turn off the open and close sounds. The cog, Layout: "Sound on open and back"
  (`db.swapSound`, on by default, greyed with "At once", which is silent anyway).

## Quest focus from the list (15 Dec 2026)
Focus is the game's super-track. Playground "Quest focus from the list" (`CQL-session-prompts/35-quest-focus/`). The
user, word for word: "I kind of want to follow the Blizzard pattern here and be as native as possible", then "Build
Native". Built (`UI/List/RowFocus.lua`), as Blizzard's log row: the game's quest icon in the slot on every quest, the
same tracked or not, lit while focused (soft glow); its click is the game's (focus, tracking first; again stops;
shift-click untracks); the game's tick box ends the row (click tracks); the chain just before it; the row menu's
"Focus" / "Stop focusing" after Track, tracking nothing (as Blizzard's). No ctrl-click, F key or folded-zone mark.
My calls: the game's hover light on both buttons (Blizzard's have it); at the 25-quest limit the icon still focuses,
untracked, and also shows the game's red "too many" line (Blizzard's icon says nothing); the playground's focus icon
on the quest page is not built (Blizzard's page has none).
Then "Picking on a quest should also still track and untrack toggle, much like Blizzard's original" and, asked,
"Shift-click only toggles": a shift-click on a row tracks or untracks it and does nothing else (no select, no page),
as Forever's Blizzard log; it and the tick box play the game's checkbox sound.
Then (with a drawing): indent the quest rows so the icon's centre sits "exactly halfway between aligned where it is
right now and where it would be if it was to be aligned directly with the zone header": `L.quest.padL` 8 to 17.1 (the
centre from the fold button's 15.2 to 24.3, half way to a ring left-aligned with the zone's name; the title follows to
35.5). And "get rid of that divider completely ... have the number of quests ... just sit beside the zone name
comfortably on the right": the Z3 rule (line + diamond) is gone, the count 6 after the name.

## The settings window (15 Dec 2026)
Supersedes "No settings window in v1" (decisions 3 and the v1 limits above): the cog opens a settings window.
Mock: `CQL-session-prompts/37-settings-window/` (artifact "Clean Quest Log settings"). The user, on four takes A-D:
"No, that's not what I was wanting", asking for CQT's settings style with "a window section where it's got general,
animation, and Sounds" and parts "map, quest list, quest page, XP bar, and then maybe a separate section entirely
for the quest chain", toggles "as we do in the clean quest tracker one", the XP bar "turn offable. And then it
disappears, and the rest of the quest log fills the space", and quest spacing "within reason and it starts off at
the default". On the one mock in CQT's style: "Build it".
Built (`UI/Options/`, sizes `Core/Layout/Settings.lua`, colours `C.opt` / `C.optA`): docked 6 right of the log (left
when there is no room), as tall as it, made on first use; side nav WINDOW (General, Animation, Sounds) and PARTS (Map,
Quest list, Quest page, XP bar, Quest chain), section links under the open page ("Show sections"); every cog setting
carried over in plain words; pointing at a row lights the part of the log it changes, with its name. New settings,
each defaulting to today's behaviour (nothing moves until picked): Scale 80-120 % (`db.scale`), Glides smooth / quick / off
(`db.glide`), the log's open/close sounds and the focus clicks (`db.soundWindow`, `db.soundFocus`), Show the XP bar
(`db.xpShow`; off: the footer band goes and the window is 13.4 shorter, the panes unchanged), Quest spacing 0-6
units over the row's 18 (`db.listGap`). Reset to defaults asks once ("Click again to reset"). One Esc still shuts
the log and the settings together (`ns.Stack`). The old cog menu (`ns.OpenIdeaMenu`) stays in the code and its tests.
My calls: the window's opacity 0.98 as CQT's (the tracker shows faintly through); the Quest chain page's rows greyed
with a notice when Questie isn't loaded; With chain greyed in Rewards style without Questie.
Then, the same day (relayed): "can you just remove that? Can you remove that option in its entirety? The only
animation we want to have in there is opening and going back for the quest. So the selections are none, fade, and
slide." Glides (`db.glide`) is gone, dropped at load; every glide is today's smooth one. The Animation page holds only
Opening and going back: None / Fade / Slide.
- 15 Dec, the user: a quick right-click still read as a step. Now the wash fades in with the squeeze (90 ms, OUT), and
  Back takes the parchment's squeeze on from where it stands to half as deep again (97.75%) over its 160 ms
  (`ns.SwapSqueezeOn`), so press and exit are one movement. Measured in game frame by frame: an instant click and a
  release 60 ms in both go 1 -> 0.9775 with no pause at the hand-off.
