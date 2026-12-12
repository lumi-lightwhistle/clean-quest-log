# Testing

Four layers: the offline suites (rules and frames on a stand-in API), the static checks, the break check (each suite
shown to fail with its rule broken), and the game. `python tools/prereview.py` runs the first three (`--full` for
the break check); the game is checked by hand.

## Which change needs which check
| Change | Offline | In game |
|---|---|---|
| A pure rule: `UI/List/ListRules.lua` (rows, search), `UI/Footer/XPRules.lua` (XP), `UI/Page/PageRules.lua` (stacking), `Data/ChainRules.lua` (chains) | that section's suite, with a new test that fails first | a look at the area |
| A box or size in `Core/Layout.lua` | layout, and the suite that measures that area against the mock (chainrows, pagefx, turnin, spoken) | a zoom of the area; `/cql check` |
| A colour, a texture or art | `make_art.py --check` for TGAs | a look; new or changed TGAs need a full restart |
| Events, live updates, details (`Data/Snapshot.lua`) | live, details, snapshot | an objective ticking up (checklist) |
| Keys, Esc, OpenQuest, show / hide (`App/Keys.lua`, `App/Lifecycle.lua`) | keys, select | L, Esc order, arrows |
| The abandon popup or the buttons (`UI/Popups/Abandon.lua`, `UI/Footer/Buttons.lua`) | abandon | open the popup, Cancel |
| An idea switch | ideas, plus the area's suite | the cog menu: that idea off and on |
| A new file or a `.toc` change | check_toc, check_lua, every suite | a full restart |
| The zone map or "Where to go" (`UI/Drawer/Map*.lua`, `Places.lua`, `PlaceRules.lua`, `Data/QuestiePlaces.lua`) | maprules (the rules), map (drawing on the stub's map APIs), golden | the pane on a quest with places, a dungeon quest, a quest with none |
| Tools or docs only | prereview | nothing |

Anything touching combat (bindings, protected calls, the selected quest) also goes on the user's checklist below:
there is no safe way to start combat from here.

## Offline suites (`tests/`)
`python tools/runtests.py [suite ...]` runs each test in a fresh Lua 5.1 state (lupa): `tests/wow.lua`, then
`tests/harness.lua`, the suite and the test. Quiet by default; `-v` lists every passing test. 25 suites, 233 tests.

Harness helpers (`tests/harness.lua`): `T.test(name, fn)`; `T.Load(opts)` loads the `.toc`'s files in order, then
fires ADDON_LOADED and PLAYER_LOGIN (`opts.noLogin`; `opts.db` / `opts.cdb` seed the saved variables);
`T.MockLog(filter)` gives the mock's quests (`tests/fixtures/mockdata.lua`); `T.FakeQuestie(opts)` a Questie over
`tests/fixtures/chains.lua` with both data paths (`opts.api` = "both" / "public" / "internal", `opts.contract` /
`opts.minContract`; `T.reads` counts reads per path; since build 3 `opts.zones` adds Questie's ZoneDB and `opts.items`
also answers `QueryItemSingle`); the stub's `WOW.mapArt`, `WOW.explored`, `WOW.playerMap` / `playerPos` / `facing`
stand for the map's art and the player's place; assertions `T.ok`, `T.eq`, `T.near`, `T.same`, `T.raises`,
`T.fail`. `opts.ns` hands `T.Load` the namespace table (the dispatch suite records `ns.On`'s registrations with it).

The stub (`tests/wow.lua`) is a stand-in, not an emulator. Frames keep what the tests read (levels, shown state,
mouse, anchors, sizes, parents, regions, scripts, text); regions keep their draw layer and sublevel and their masks,
animation groups their loop mode (`SetLooping`; `WOW.FinishAnimations` leaves a looping group playing); every other
method only remembers its last arguments (`f._calls`, which the golden dump prints). It models the clock, timers and
OnUpdate (`WOW.Advance`, `WOW.RunTimers`, `WOW.NextFrame`, `WOW.FinishAnimations`); bindings, combat and the secure
state driver (it errors on any binding call while locked down; `WOW.EnterCombat` / `LeaveCombat`, `WOW.PressKey`,
`WOW.PressEscape`); the quest log (`WOW.SetLog`, `WOW.Collapse`, `WOW.RemoveQuest`; `SetSelectedQuest` errors in
combat); item loads (`WOW.LoadItem`); the game's abandon popup (`WOW.ShowStockAbandon` / `HideStockAbandon`);
`DialogBorderDarkTemplate` using its parent's level; `SetFrameStrata` remembers the strata. It does not render: draw
order is a quirk (`docs/agents/quirks.md`). Text width is 0.5 em per character and `GetNumLines` is always 1.

Fixtures (`tests/fixtures/`, generated, don't open): `boxes.lua` (the mock's measured boxes, from
`tools/mock-boxes.json` by `tools/boxes_fixture.py`), `chains.lua` (the QuestieDB graph, by
`tools/make_chain_fixtures.py`), `mockdata.lua` (the mock's quests).

| Suite | Covers | Tests | Broken on purpose (`tools/break_check.py`) |
|---|---|---|---|
| golden | the frame tree of 12 states byte for byte (`tests/golden/*.txt`); the frozen names keep their R2 types; the in-game `/run` probes run | 15 | a colour token one step off; a chain row texture one sublevel down |
| dispatch | every event with more than one handler: the action calls in order, with combat, selection and popup at each (`tests/golden/dispatch.trace`) | 1 | QUEST_TURNED_IN's second handler runs first |
| abandon | the popup keeps its own quest, Accept rechecks, toast and move wait for the removal, item warnings, combat, one confirmation at a time with the game's popup, placement | 19 | Accept abandons whatever quest is staged |
| chain | the mock's chain rows for every chained quest in data.js, default step, total XP, factions, both Questie paths | 6 | a step on the current step counted as done |
| chainrows | the chain pane (build 2): its header, the sub-header's step, rows against mock P's chain (beads, titles, NPC · zone, XP), the threads, the pick and its reset (a new quest, a rebuilt chain), done rows folded, scroll | 11 | a thread runs into the next bead |
| check | `/cql check` and `/cql check <questID>` run offline and report in pixels; the theme line, the bar shown, the pane and tray boxes when the window is wide | 7 | p from the screen width |
| details | text and rewards cached only when confirmed and named; provisional reads fill in; combat | 21 | unconfirmed or unnamed reads cached as final |
| drawer | the wider window (1094, left edge kept, shut anchor back, no drift, a drag while wide kept), seams, want / sync, `ns.PaneCan` (Questie absent / loading / ready, no chain), draw order and input, ApplyLevels after a raise, Map and the page's chain link | 11 | the face below the drawer |
| ideas | the 16 switches, the cog menu (its Frame group: theme and detail radios, greying), live switching, every off state | 12 | switching the spark redraws the list, not the XP bar |
| keys | L key, bindings across combat, Esc order, arrow keys | 8 | Esc skips the popup |
| layout | `Core/Layout.lua` and the built window against the mock's boxes (the panes build's moved boxes against BUILD-BRIEF section 1: flush sections, one 3.4 seam, the strip, the 46-unit footer; build 1's pane headers and cog against header-ux round 2; build 2's pane and tray boxes); any k keeps 836 x 558 shut, 1094 x 558 open | 8 | the list pane one unit right |
| list | search, qShut, All, counts, empty and no-match rows, closed zones, the Ready filter | 7 | a search ignores zones shut for it |
| live | the 0.5 s follow-up, the 1 s watchdog (and its reused signature table after the log shrinks), a quest turning ready while its page is open | 5 | the follow-up rebuild 5 s late |
| map | the zone map (build 3): art tiles and explored overlays at the map's aspect, Questie's pins at each objective's biggest area, close pins under "+N", a pin or row picking the objective (the tray), the folded strip and a pin held on its edge, a dungeon's map, label and chips, "no places", the player's arrow, the page's turn-in icon and link, both data paths, Questie's objects-first order, a picked place never under a bead, a stale zone dropped, the art drawn once per zone and size | 14 | a picked pin drawn at its usual size |
| maprules | the map's pure rules: goals matched to objectives, each objective's zone (a dungeon "inside"), the zones and the zone shown, areas, the view, the edge, "+N" groups, the focus, "Where to go" rows, the strip's line | 10 | objectives never matched to goals by index |
| pagefx | ink rules and the drop cap against the mock | 7 | no room under the title for its ink rule |
| select | Up / Down, reveal, clicks, the wheel, OpenQuest true / false, a hiding search cleared, the All / Ready tabs, the list header's row and fold button | 13 | OpenQuest keeps a search that hides the quest |
| snapshot | grouping, ready, counts, ready XP, tags, goal text, the membership report | 8 | ready XP not summed |
| spoken | Read aloud: Spoken's Play button, binding, tooltip, toast, failures | 7 | the title runs under the Read aloud button |
| stack | CSS margin collapsing (`Logic.Stack`) in the four measured states | 5 | positive margins add instead of collapsing |
| theme | the painted themes: fallbacks, nothing built in Classic, Default's pieces / boxes / mirrors / levels cold and switched live, the knots, both bars' hit areas, the live level-up, the TGAs, the book's ring lifted over the list's header, the wider window's rails | 9 | the painted frame keeps its shut pieces in the wider window |
| tray | the rewards tray (build 2): chain rewards (XP, steps, reputation summed, items from the final step's details or the Questie item index, "Choose one" / "Item(s)"), a picked step (Done / In your log / Next / Later), ready to turn in, item icons, quality rims and tooltips, an item loading later | 9 | the index's items offered as a choice |
| turnin | the "Turn in" line from Questie, its gaps, Questie missing or not ready | 8 | the turn-in line loses its 4-unit bottom margin |
| xp | the bar's numbers against the mock, clamps, outline, labels, max level; the ready segment's tooltip and its hit frame (BUILD-BRIEF section 3) | 8 | no 5-unit clamp at the bar's ends |

Each suite's tests, with their lines, are listed in `docs/REPOMAP.md` under Tests.

**The golden files** (`RESTRUCTURE-PLAN.md` §5.1; generated at R2 from that day's code). `golden` builds 12 states
(the mock's four quests, 92069 with its rewards seeded, the abandon popup, every idea off, a search with no match, the
drawer closed; since T1, Default Full with the drawer open and Default Trimmed with it closed; since build 2, the
rewards tray on the chain (`tray-rewards`) and on a picked step (`tray-step`)) at a fixed clock (1000, then 2 s on, one-shot animations finished) and writes every object the stub
holds, one line each in creation order, numbers to 3 decimals. `dispatch` records every `ns.On` registration at load,
fires each event with more than one handler from a fixed state (QUEST_REMOVED twice: plain, and with an abandon
pending for that quest) and traces the frozen list of action functions (`ACTIONS` in `tests/test_dispatch.lua`) by
identity, so a call moving between a file-local and `ns` reads the same; a helper a refactor adds isn't traced.
`python tools/golden.py [name ...]` prints every difference; `--update` rewrites the files, only for a deliberate new
baseline (say so in `docs/STATUS.md`), never to make a step pass. The frozen names: `tools/names-frozen.txt` (never
edited: name, R2 type, when it holds it); a new `ns.*` / `Logic.*` name goes in `tools/names-added.txt` with its
milestone.

## Static checks
- `check_lua.py`: structure of every Lua file (the add-on's, found by discovery, and the tests'); the scope-aware
  globals check of the `.toc`'s files. `--self-test`: a stray global beside a same-named local, a malformed test file
  and a malformed file under a new folder are all caught.
- `check_toc.py`: the `.toc` against the files on disk. Discovery (R2): every `*.lua` outside `tools`, `tests`, `docs`
  and hidden folders, the root's own included. `--self-test`: a file under a new folder missing from the `.toc` fails.
- `locals.py FILE FIRST-LAST`: the file-locals those lines use from the rest of their file (run it before a move).
  Before R4, `Data/Snapshot.lua 254-425` (the details, now `Data/Details.lua`): `S`, `public`, `shown`; each
  section of the old `Core/Logic.lua`: `Logic` and the head's library aliases only. `--self-test`.
- `shotdiff.py --self-test`: the pixel check's rules on synthetic images (the check itself is in game, below).
- `make_art.py --check`: all 25 textures regenerate byte for byte.
- `repomap.py --check`: `docs/REPOMAP.md` is current (prereview rewrites it instead).
- prereview's lints: a header comment and section banners in every Lua file; files over 400 lines; shared fields written
  only by their owner (`RESTRUCTURE-PLAN.md` §3); each `F` key assigned in one file; each `ns.X` defined in one file; no
  frozen name lost and every new one in `tools/names-added.txt` (an error from R2); ListRules' ToggleZone / ToggleAll
  called only from the list; `*Kit` tables used only in their folder; no `u(<number>)` or literal colour outside Layout
  / Colors; every break text found exactly once; every `F` key and `ns` name the tests use still defined. Every lint is
  an error since R9 (`ERROR_FROM` in `tools/prereview.py`).

## Break check
`python tools/break_check.py [suite ...]` copies the add-on to a temporary folder, makes the suite's text change, runs
that suite there and expects it to fail on the assertion the break names; one line per suite goes to
`tests/break-log.txt` (rewritten every run; don't open it). A break's text is found by text across the add-on's Lua
(exactly once; no file named, so a move doesn't touch it; a step that rewrites the text updates it). A break counts
only when the broken add-on still loads and logs in on the stub and a failing test's error (or, for an assertion
without a message, its name) holds the break's `expect`. A new suite needs an entry in `BREAKS` (`old`, `new`,
`rule`, `expect`, or a list of them) and must be shown failing once; `--show` prints every failing test's error, to
name the assertion. Today 20/20 suites, 21 breaks (golden has two).

## In game
- `/cql check` prints the box checks (the window and its anchors in pixels) and ends with "check: all pass";
  `/cql check <questID>` prints the membership report. `/run print(CleanQuestLog._internal.lastError)` prints nil.
- After every code milestone (`RESTRUCTURE-PLAN.md` §6, step 5): `lastError` nil; `/cql check` all pass; shotdiff
  within the noise floor and the shimmer burst (the procedure: "In game: the pixel check" below); one look at a zoom of the window; smoke: L, select by click and
  Up / Down, a zone fold, the drawer, search, the cog menu, the abandon popup (Cancel), Esc order. Combat items stay
  on the user's checklist. During the restructure all of this waits for the one pass after R9.
- Already checked in game during the build (M1 to M5 and the popup's move): the window against the mock, the drawer
  and its chains, Show on map, the turn-in line, ink rules and drop cap, the cog menu and every idea off and on, the
  shimmer, the abandon popup and the game's own, Esc order out of combat, arrows, search, the closed
  drawer's gutters, taint after map, popups and arrows. Details: `docs/history/BUILD-NOTES.md` §2.

### The panes build, milestone 1 (11 Dec 2026; `..\CQL-session-prompts\17-build-handoff\BUILD-BRIEF.md` section 7)
1. A full restart (new file and textures), then `/cql check` all pass (it now checks the strip and the footer).
2. Zoom each seam join: C1 meets the footer seam; the footer seam runs from the list's left edge to the page's right
   edge; the strip's seam stops at the page's edges. Each seam shows its gold centre line (not a blurred brown).
3. The footer: the frame plate, darker at the foot; the bar centred in it; no "Level N" or ready text.
4. The page: its parchment meets the seam; the strip under it is dark with Abandon, Track and Share centred; no
   Close (the header's x closes). Scroll a long page: its last line stops above the strip's seam.
5. Hover the blue with 0, 1 and several ready quests; with the selected quest ready (the note, the quest left out);
   with ready XP reaching the level (the green line); hover elsewhere on the bar: the old XP tooltip. At level 60
   there's no blue and no tooltip.
Checked 11 Dec by Claude in game (Nim, 9 ready, 8,440 XP): items 1 to 3; item 4 but the long-page scroll;
item 5 with several ready, with the selected quest ready (Raven Hill, Business in Auberdine) and the green line,
and elsewhere on the bar. Fixed then: the level note no longer wraps (only the selected quest's note does).

### Themes T1: Default wired (11 Dec 2026; THEMES-PLAN.md 8.5)
1. A full restart (new files and TGAs), then `/cql check` all pass in Classic; it prints "theme classic".
2. Classic: the window as before, except the XP bar's dashed outline now sits inside the bar.
3. The cog: after "Turn all on", "Frame": Classic / Default, Full detail / Trimmed (greyed in Classic). Pick Default:
   the painted frame at once, no seam at any rail join (zoom each), the close box in the TR elbow's curve, the title,
   toolbar and toast over the art; the knots gone. Trimmed: slimmer; back to Full; back to Classic: today's frame.
4. Default, drawer closed: the tab peeks out past the painted right rail; open and close it: it slides as today.
5. Default's bar (FINAL): purple, blue, the selected quest's dashes; hover the blue (ready tooltip) and the rest of
   the bar; with ready XP reaching the level the crest lights with its halo, and clears after the hand-in.
6. `/reload` in Default: it comes back painted; `/cql check` in Default all pass ("xp rim", the tab's closed x).
Checked 11 Dec by Claude in game after the user's full restart (Nim, level 23, 9 ready, 8,280 XP): items 1 to 4 and 6
(`/cql check` all pass in both; `lastError` nil; every rail join zoomed in Full and Trimmed, no seam; tab 852.7 in
Full); item 5 but the crest lighting (the ready XP doesn't reach the level here). Left in Classic.

### Builds 1-3: the one in-game pass (12 Dec 2026; riskiest first; the full lists follow)
One full restart first (new files and TGAs in all three builds). Then:
1. `/run print(CleanQuestLog._internal.lastError)` prints nil; `/cql check` all pass with the pane shut and open.
2. The map's art (build 3, never seen in game): open Map on The Stockade Riots, then on Alther's Mill (Redridge).
   The map shows the right zone's own art across the pane, no gaps or seams between tiles, explored parts drawn
   over it in place, nothing spilling past the map onto the rows; Questie's pins on it (its own icons).
3. Combat: open and shut the pane, pick a row and a pin; no error, nothing in `taint.log`.
4. The wide window (build 2): open the pane with the window touching the screen's right edge, shut it (it goes back);
   zoom the top and bottom rails at the wider width in Classic, Default Full and Trimmed (no step, no gap).
5. Pins (build 3): hover one (tooltip), click it (the tray shows the objective: name, n/m, "Kill / Collect / Use ·
   zone"), click again (back). Close packs show one pin and a "+N" bead. The turn-in's pin: the tray says
   "Turn in · zone · x, y". Your own arrow on the map of the zone you stand in, turning as you turn.
6. A quest with objectives inside a dungeon (The Stockade Riots, if Questie puts them there): "… is inside", "The
   Stockade", "Dungeon · entrance in Stormwind City" at the map's foot; chips "Inside The Stockade" / "Turn in …";
   a chip shows its zone.
7. A quest with no chain (one whose Map was greyed before): Map opens the pane; the sub-header says "Where to go";
   its rows pick places. A quest Questie has no places for: the map dimmed, "Questie has no places for this quest".
8. The map's − folds it to a 44 strip (zone, "Objectives · …" / "Turn in · …"), + opens it; a far turn-in on the
   strip sits on its edge with a gold pointer.
9. The page's "Turn in" line: the small map icon after it (where there's room); click the line: the pane opens with
   the turn-in picked and its zone on the map.
10. Headers (build 1): the book's ring whole over the list header in Classic; Ready / All filter; the cog beside the
    x; Esc shuts the pane first, then the window.

### The test-and-fix pass (12 Dec 2026; findings in `..\CQL-session-prompts\18-test-and-polish\test-findings.md`)
Checked in game: everything below except where marked. Still to check: the list at the end.
1. Dungeon quest (BRS "Put Her Down", Dire Maul): the entrance zone's art, the door pin and its tooltip, "Inside X",
   the page header names the dungeon; World map opens the entrance zone.
2. Wheel in the list and page: the rows glide (catch it mid-way), stop on a whole row; the chain pane (not checked
   in game: no long chain on the test character).
3. Right-click a quest and a zone header: every item; Share greyed solo; Show on map greyed until Questie loads;
   shift-click tracks; Track at 25 watches shows the game's red line.
4. Page rewards: XP and money plates joined to their icons, the cells' height, text centred (Trimmed; Full not seen).
5. XP bar: sweep the ready box's ends a pixel at a time; one tooltip, no flicker (Trimmed and Classic).
6. Headers in Trimmed, Full, Classic: zoom the header band; every capital, icon and box within 1 px of the strip's
   centre; 12 px (6.67 units) from both ends.
Still to check: events live (accept, kills, complete, turn in, a real abandon), combat and `taint.log`, level 60,
40/40, sharing in a group, dragging the window, the game's own tracker, the chain glide, the plates in Full.

### Build 1: headers (11 Dec 2026; header-ux round 2 on the panes mock P, `17-build-handoff\mocks\P_shut_S1.png`)
Not checked in game yet: the user does one full restart after builds 1 to 3 (new TGAs `CapLine`, `RedSquare`,
`GlyphCog`, `GlyphMinus`, `GlyphPlus`).
1. `/cql check` all pass ("list header", "page header", "cog"); `lastError` nil.
2. No toolbar row and no "4" badge on the book. Both panes start under one dark header with a gold foot line, about
   35 units higher than before; the seams and the footer as before.
3. Classic: zoom the book's ring and the list's left edge down to about v 72. The ring and the book are whole over the
   list's header; nothing of the portrait corner covers the list's first rows (the risk of lifting the corner). A
   thin gold line runs above both headers (Classic only).
4. Default Full and Trimmed: the painted ring over the header, the book cut to its hole, no Classic gold line (the
   painted frame has its own); no seam where the headers meet the painted rails.
5. List header: "All 14/40" chosen (gold, lit, underline), a rule, "Ready N". Click Ready: only ready quests, their
   zones only; a quest that wasn't ready gives way to the first ready one. With none ready: "Nothing is ready to turn
   in". Click All: everything back. Tooltips on both.
6. Search: between Ready and the fold button; typing filters (with Ready too); the cog's "Search box" off hides it.
7. The red − button folds every zone and turns to +; + opens them. Tooltip "Collapse all" / "Expand all".
8. Page header: the zone and "Level N" at the left; "Map" at the right end (Questie's map scroll icon). On a chained
   quest Map opens the drawer (Map turns gold) and closes it; on a quest with no chain, or without Questie, it's
   greyed with a tooltip saying why. The drawer's old tab is gone, so the wax seal isn't seen until build 3.
9. The cog beside the x in the title bar: red square, gold cog, tooltip "Options"; its menu now has 17 switches
   ("Frame and headers": no Tidy toolbar, no Ready badge). Esc: the drawer first, then the window.

### Build 2: chain and tray (12 Dec 2026; mock P open, `17-build-handoff\mocks\P_open_S1.png`)
Not checked in game yet: one full restart after build 3 (new files `Data\QuestieRewards.lua`,
`UI\Drawer\DrawerRules.lua`, `UI\Drawer\Tray.lua`; new TGAs `Bead*`, `Media\Themes\default\rail_*_wide_*`).
1. `/cql check` all pass, `lastError` nil; with the pane open it also lists "chain pane" and "tray" boxes and the
   window as 1094 wide; shut, "chain pane shut (open it with Map for its boxes)".
2. A chained quest: Map (or the page's red "Quest chain · step N of M" line) opens the pane. The window widens at
   once to the right, its left edge where it was; the list, page and XP bar don't move. Map again shuts it and the
   window is back where it was. Esc shuts the pane first, then the window.
3. Near the right screen edge: move the window so its right side touches the edge, open the pane (the screen clamps
   the wide window left), shut it: the window goes back to the spot it had. Open, drag the wide window, shut: it
   stays where you dragged it. `/reload` with the pane open: it comes back open at the saved spot.
4. Without Questie (or while it loads): Map greyed, its tooltip says why; the pane opens by itself once Questie is
   ready if it was open before. (Since build 3 a quest with no chain opens the pane too: map and "Where to go".)
5. Seams: one gold seam between the page and the pane down to the footer's seam; the footer's seam runs under the
   pane and the tray. Classic, Default Full and Trimmed: zoom the top and bottom rails where the frame got wider
   (no step, no gap, the crest/plaque centred on the wider window), and the right edge. Classic: the stone's edge
   shading is one stretched texture; check it doesn't look smeared in the wider window.
6. The pane: header "zone" at the left, "World map" at the right (gold on hover, opens the world map on the quest);
   "Quest chain" with "Step N of M" under it; one row per step: bead (done green, current gold, next, later), "[lvl]
   Title", "+XP" (not on done steps), "NPC · Zone"; threads between beads, solid green after done steps, dotted
   ahead; more than 3 done steps folds the done ones. A long chain scrolls with the wheel (The Stockade Riots).
7. Tray, nothing picked: "Chain rewards · N steps", "+X XP" right, reputation under it, then the final step's item
   icons with "Choose one" / "Item" / "Items". Hover an icon: the item's tooltip. Quality rims match the items.
8. Click a row: gold edge and band on it, the tray shows that step (title, "+XP", "NPC · Zone", Done / In your log /
   Next / Later). Click it again: back to chain rewards. Select another quest: the pick and the scroll reset. (The
   tray's turn-in state, "Turn in · zone · x, y" and "Ready", came with build 3.)
9. In combat: open, shut, pick a row; no errors (`taint.log`), nothing protected blocked.

### Build 3: map (12 Dec 2026; mock P open, `17-build-handoff\mocks\P_open_S1.png`, and BUILD-BRIEF section 4)
Not checked in game yet: the one full restart after build 3 (new files `Data\QuestiePlaces.lua`,
`UI\Drawer\MapRules.lua`, `PlaceRules.lua`, `MapView.lua`, `MapArt.lua`, `MapDraw.lua`, `Places.lua`; new TGAs
`MapArea`, `MapPointer`). Questie must be loaded: the pins are its own icons, read from its folder.
1. `/cql check` all pass with the pane open; `lastError` nil after every step below.
2. The map at the top of the pane, open by default: the quest's zone in the game's own map art (the art layer's
   tiles, `C_Map.GetMapArtLayerTextures`), 254.6 x 169.8, a gold rule under it; the explored overlays in place
   (compare with the world map at the same zone); no tile gaps; a zone with no art keeps the dark fill.
3. Pins: available (a picked step), complete (the turn-in, grey until ready), slay, loot, object, interact; a lit red
   area under each objective's pack; a picked objective's pin a quarter bigger and its area brighter. Hover: the
   name, "Slay / Loot from / Use · n/m". Close pins: one pin and "+N" (hover lists the others).
4. Picking: a pin or a "Where to go" row picks the place; the tray shows "an objective picked on the map" (name, n/m
   right, "Kill / Collect / Use / Destroy · zone", or "inside zone", or "Questie knows no places") or the turn-in
   ("Turn in · zone · x, y", "Ready"); click again: back to the chain rewards (or the turn-in on a no-chain quest).
   A chain row's pick replaces the place's. Another quest: the pick, the zone and the scroll reset. A kill credit
   (the log updating) keeps a picked step and place; a picked place is never hidden under a "+N" bead.
5. Zones: a quest touching two zones (or one on another continent) shows chips along the top ("Objectives",
   "Inside", "Turn in", "step N"), the shown zone's name in gold; a chip or a "Where to go" zone line shows that
   zone. A picked step in another zone shows that zone with the step's pin.
6. Dungeons: the dungeon's own map at zoom 1 (Stockade, Deadmines, Gnomeregan); the label at the foot; the turn-in's
   chip takes you to the city.
7. "No places known for X" (a goal Questie doesn't know, picked): a small note near the map's foot. A quest with no
   places at all: the map dimmed, "Questie has no places for this quest", "The map shows its zone, X".
8. The fold button (red − top right): the 44 strip zoomed on where to go, the zone and its line on the left; pins
   outside it held on the edge with a gold pointer (the step and the turn-in); + opens it. It stays folded across
   quests until opened (not saved over `/reload`).
9. "Where to go": after the chain (a bar with a fine top line) or, with no chain, under the sub-header that now
   reads "Where to go"; zone lines when the rows span zones; done rows dim, "no places" rows dim, the turn-in grey
   until ready. The wheel scrolls rows and places together.
10. The page's turn-in line: a 10-unit map icon 4 after the value when it fits on the line (else, and on a wrapped
    line, no icon, the line unchanged); hover: the value turns lighter, tooltip "Show on the map"; click: the pane opens with the turn-in
    picked. Without Questie ready: a toast "The map needs Questie".
11. Your arrow: on the map of the zone you stand in, at your place, turning with you; gone on another zone's map.
12. Performance: with the pane open, no stutter while running (the arrow redraws 5 times a second; the art only when
    the zone or the fold changes).

### The user's checklist (BUILD-NOTES, "After M5: the user's checklist": what couldn't be done from here)
1. Combat: Esc with the popup and the drawer open; Abandon and Accept greyed; Down over the list, then pull a mob
   with the cursor still over the list and move with Up / Down; switch a few ideas from the cog; open a quest never
   opened before (text and rewards appear when combat ends). Then `/console scriptErrors 1` and `taintLog 1`
   clean (Logs\taint.log has no CleanQuestLog line).
2. An objective ticking up and a quest turning ready while its page is open (Underbelly Scales is at 4/6).
3. A fresh login (not `/reload`): a quest's rewards appear on its open page.
4. A real abandon: while a search filters the list; a quest that can't be abandoned. And a look at the popup in its
   new place (top centre of the screen, where the game's own dialogs appear).
5. A long title ellipsises (none in this log is long enough).
6. With a restart each: Kerzo also loaded (one chat notice, L follows the last override); Questie disabled (no
   turn-in line, no chain, tab off); a quest Spoken can read (Read aloud beside the title rule).
7. Optional: the empty log and the level-up label (both tested offline only).

### The build plan's in-game check (PLAN.md 6.6)
6. In game (the user): `/cql check` all pass; the side-by-side screenshot (A1, procedure in 4.2); the checklist of
   spec §4 behaviours and A4 edge cases, including: the collapsed-header report (M1) and the row, counts and
   `OpenQuest` with that header collapsed (M2); an objective ticking up and a quest turning ready while its page is
   open; Esc with the popup and the drawer open, in and out of combat; Down over the list (selection moves, the
   character doesn't), then W at once (the character moves), then pulling a mob with the cursor still over the list
   and moving with Up and Down; abandoning while filtered, abandoning a quest that can't be abandoned, Abandon greyed
   in combat, the game's own abandon confirmation open for quest A while ours stays greyed for every quest (then
   Cancel there; nothing is abandoned in this test); if the user has one, abandoning a quest that carries a quest item
   (our warning vs the stock dialog's); a quest's rewards appearing on its open page after a fresh login; a quest
   never opened before, opened in combat: text and rewards appear when combat ends; with the drawer closed, clicks in
   the gutter between the panes and in the strip right of the page do nothing and no drawer art shows there, and the
   tab outside the right edge opens it; the absolute-size check (4.2) from the original screenshot; `scriptErrors 1`
   and `taintLog 1` clean after opening the map, combat and abandoning.

## In game: the pixel check (`tools/shotdiff.py`; R2's procedure, first run in the pass after R9)
`RESTRUCTURE-PLAN.md` §5.4 and §6. The probes, the noise floor and the "before" shots run on the installed (old)
build; then the copy, one full restart by the user, the "after" shots and the rest of step 5. The game is always open:
never start it. Grants, in this order: "World of Warcraft", "wow.exe", "File Explorer" (`docs/agents/workflow.md`).
Shots are the game's own (`/run Screenshot()` inside P10 below), read from the game's `_forever_\Screenshots` folder
(read only; the install path: `CLAUDE.local.md`, BUILD-NOTES §4); note each new file's name as it lands. Don't move the
window or change the UI scale during a pass: the rects are measured once per pass.

**The probes.** One line each, typed into chat as written. `tests/test_golden.lua` runs every line below that starts
with `/run`, in this order, on the stub: each must stay under 255 characters (WoW drops a longer line silently) and
run without error, so a renamed name fails offline first.

P1, the converter: an object's edges in screen pixels from the top-left, converted as `/cql check` converts the
window's; prints `name true|hidden left top right bottom`.
```
/run CQLR=function(n,o)local U,h=UIParent,select(2,GetPhysicalScreenSize())local s,l,b,w,t=o:GetEffectiveScale()*h/U:GetHeight()/U:GetEffectiveScale(),o:GetRect()print(n,o:IsVisible()or"hidden",(" %.1f"):rep(4):format(l*s,h-(b+t)*s,(l+w)*s,h-b*s))end
```
P2, measure the window, the chain pane, its rewards tray and the XP bar (P1 first; the drop shadow it once
measured was removed on 10 Dec 2026, the drawer's tab and seal with build 2 on 12 Dec 2026):
```
/run local N=CleanQuestLog._internal local F=N.F CQLR("window",N.frame)CQLR("pane",F.drawer)CQLR("tray",F.tray)CQLR("xp",F.xp.bar)
```
P3, the state: the drawer open, the saved drawer wish, the selected quest.
```
/run local N=CleanQuestLog._internal print("drawer open:",N.DrawerIsOpen(),"want:",N.cdb.drawerWant,"quest:",N.S.sel)
```
P4 and P5 close and open the drawer. They write the saved drawer wish: at the end, put back what P3 printed.
```
/run CleanQuestLog._internal.SetDrawer(false)
/run CleanQuestLog._internal.SetDrawer(true)
```
P6 opens our abandon popup for the selected quest and measures it (never press Accept); P7 closes it, as Cancel does.
```
/run local N=CleanQuestLog._internal N.Abandon.Open(N.S.sel)CQLR("popup",N.F.popup)
/run CleanQuestLog._internal.Abandon.Close()
```
P8 puts a still grey screen behind all UI (BACKGROUND strata, mid grey), so the world can't move behind the window's
edges and the popup; P9 hides it (so does `/reload`). Not in the plan: an R2 addition.
Take every shot of a pass the same way (all with it), since shots with and without it don't compare.
```
/run CQLB=CQLB or CreateFrame("Frame",nil,UIParent)CQLB:SetAllPoints()CQLB:SetFrameStrata("BACKGROUND")local t=CQLB.t or CQLB:CreateTexture()CQLB.t=t t:SetAllPoints()t:SetColorTexture(.5,.5,.5)CQLB:Show()
/run CQLB:Hide()
```
P10 pauses the shimmer and takes the shot in the same frame (no saved variable changes; any XP render restarts the
shimmer, so pause it in the same line as the shot); P11 restarts it.
```
/run CleanQuestLog._internal.F.xp.anim:Stop()Screenshot()
/run CleanQuestLog._internal.RenderXP()
```
P12 prints the last error caught by `WithSelected`: nil.
```
/run print(CleanQuestLog._internal.lastError)
```

**Steps.** Old build first, before anything is copied.
1. The same starting state on both builds: select a quest with a chain, clear any search, then `/reload` (it clears
   the search, the list's scroll and the chain's expanded step, as the restart in step 4 will; the selection and the
   drawer wish are saved). Then the log open (L; the drawer shows), the cursor off the window. P3: note the quest and
   `want`. For step 6 the log needs a ready quest with XP (the bar's blue part) and the shimmer idea on: the
   shimmer only runs then.
2. Measure. P1, then P2 with the drawer open; zoom the chat and record the lines:
   `python tools/shotdiff.py rects open "window true 120.2 55.6 ..." "drawer true ..." ...` (every printed line, as
   printed, except an edge off the screen, clipped to it, or shotdiff refuses the shots; hidden objects are kept apart and left out of the region). P4, wait 2 s, P2, `rects closed ...`. P6,
   `rects popup "popup true ..."`, P7. `python tools/shotdiff.py show` prints what is on file.
3. Noise floor and "before" shots. P8. For each region (open: P5; closed: P4; popup: P6), wait 2 s, P10: shot A.
   Close and reopen the log (L, L; P4 or P6 again for those states), wait 2 s, P10: shot B.
   `python tools/shotdiff.py noise <region> A B --save` records that region's floor. A is its "before" shot. Then P7,
   the drawer wish back (P4 or P5), P9. Still on the old build: the burst of step 6 (it must say "the streak
   moves" here too, or the after-burst proves nothing) and `/cql check`'s last line, noted.
4. The copy (`docs/agents/workflow.md`: `cmp`, new and changed files, the list of old files the new `.toc` no longer
   names). The user restarts the game: a full restart.
5. After: the same quest (it is saved), no search (the restart cleared it), L, the cursor off the window; P1 again (the
   restart cleared `CQLR`), P8; for each region as in 3, wait 2 s, P10: shot C; `python tools/shotdiff.py diff <region>
   A C` must say "within the noise floor". P7, the drawer wish back, P9.
6. The shimmer burst, with it running (P11, or reopen the log): 16 zooms of the XP strip in one batch, over its 5.4 s
   cycle, as in M5 (they are saved as JPGs under the session's tool-results folder);
   `python tools/shotdiff.py burst --whole <the 16 files>` must say "the streak moves".
7. P12 prints nil; `/cql check` ends "check: all pass" (compare with the old build's line from step 3); one look at a
   zoom of the window (scale 0.5), and another wherever shotdiff reports a change; the smoke list above. Combat items
   stay on the user's checklist.

shotdiff (`python tools/shotdiff.py -h`): regions, rects, floors and thresholds live in `tools/shotdiff.json`. A
region is the union of its rects, compared whole: changed pixels (a channel off by more than `threshold`) are
counted inside and in the outer `ring` px band apart (where JPEG blocks mix in the world behind), with the largest
changed boxes in screen pixels. "Within the noise floor": inside changes at most `factor` times the pair's, plus
`slack`. A shot that isn't the full screen in `screen` is a crop: give `--at X,Y` (its top-left); shotdiff refuses a
crop that doesn't contain the region's rects, and two shots of different sizes. `burst` takes the median of the
frames as the bar without the streak and finds the streak in each frame; it moves when two frames show it at
different places. `--self-test` checks all of it on synthetic images (prereview runs it).
