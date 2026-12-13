# Clean Quest Log: cleanup plan (C1-C9)

For the Claudex loop: Claude writes, Codex reviews read-only (at most 5 rounds), and the build starts only after
"Verdict: Go" and the user's go-ahead. Each milestone runs in its own session (one milestone per session), reading this
file and `docs/STATUS.md` first. Written 13 Dec 2026 at commit `f50ca2b`. Nothing in the add-on has changed. The
evidence comes from an offline profile on the test stub (31 user actions: call counts, garbage, sampling), a static scan
of all 71 Lua files, four per-area code reads, and prototypes of the main fixes in scratch copies, each run against the
full test suite. Review history: §10.

## 1. Goal and hard rules
Make the add-on (a) cheap for an agent to read and change, (b) do near-zero work when nothing changed, and (c) carry
nothing it doesn't use. The user asked for three passes: structure, performance (target "100x"), deletion. This plan
runs them as delete → restructure → speed: nothing gets restructured or tuned that is about to be deleted, and the
speed work lands in small files with fast tests.
- **No pixel or behaviour change** unless a row of §6 says so and the user has said yes. The 10 frame goldens
  (`tests/golden/*.txt`) stay byte for byte, except three named, deliberate rebaselines: C3 removes never-seen
  objects (the hidden classic XP bar, `Y.ghostR`); C8 leaves out the list rows that can't show (B5 creates rows only
  when the window grows, so whole row subtrees leave the dump) and, with B4, adds the dash's animation objects. `GOLDEN.Dump` numbers objects in creation order, so a removal renumbers everything
  after it; C1 adds `tools/golden.py --remap`, which matches objects by parent chain and kind and reports only what
  really changed, and each rebaseline's remapped diff may hold nothing but its named objects. The dispatch trace
  (`tests/golden/dispatch.trace`) is rebaselined deliberately only in C7 and C8, where event routing and draw counts
  change on purpose. STATUS says why each time.
- Every `ns.*` name and `F.*` key keeps its name. A frozen name (`tools/names-frozen.txt`, never edited) goes only
  with the user's yes (§8), listed in `tools/names-removed.txt` with the date and the decision. New names go in
  `tools/names-added.txt`. Public API (`CleanQuestLog.OpenQuest` / `.Toggle`), saved-variable names and schema
  (stale keys stay in saved files and are ignored), `/cql`, named frames and `.toc` tags stay.
- User decisions in `docs/decisions.md` stay: the marching dashes, crest and 10 wedge marks, the Edit Mode blue
  borders, plain beads, the type scale "Six", the warm-up ("preload it"), smooth scrolling, and so on. Nothing here
  "fixes" an open deviation.
- Read-only: Kerzo, Questie, QuestieDB, Clean Quest Tracker, saved variables, other add-ons. No commit or push unless
  the user asks (§6 asks once whether each milestone may end in a local commit). Ask before deleting: §8.
- Game: never `open_application` on WoW. Grants in this order: "World of Warcraft", "wow.exe", "File Explorer".
  `/run` probes stay under 255 characters. AGENTS.md's rule decides between `/reload` (changed Lua; files deleted
  that nothing loads) and a full game restart (new or moved files, a `.toc` change, new or changed TGAs), which the
  user does.

## 2. Baseline (measured 13 Dec 2026)
- **Code**: 71 Lua files, 16,015 lines, 606 KB, 766 functions. Comments are 33.7% of non-blank characters (Core 55.6%,
  Settings 40.6%, Frame 33.3%, List 32.1%, Footer 31.2%, Header 30.9%, Data 30.2%, Drawer 30.2%, App 28.4%, Page
  25.7%, Popups 18.3%). Four files sit at the 400-line cap; `Core/Layout.lua` is 35.5 KB (72% comments, lines
  averaging 91 characters). 13 functions run over 80 lines (CheckLines 194, BuildXP 180, BuildPage 167, renderCard
  112, RenderXPClassic 110, BuildXPF 105, RenderPage 92, buildWell 90, ChainWalk 89, buildTop 88, RenderXPF 86,
  RenderMap 86, RenderTray 82).
- **Docs an agent reads to orient**: `docs/STATUS.md` 18.4 KB in 40 lines of up to 2,816 characters (stale: it calls
  committed work uncommitted), `docs/areas.md` 19.5 KB with hand-kept line numbers that have drifted (DrawRows "L123"
  is at 112, fillQuest "L206" at 266) and two traps (spacing "in Logic.Stack", which the runtime never calls;
  `K.StartDrag`, which doesn't exist), `docs/REPOMAP.md` 86.5 KB with lines of up to 2,900 characters. Also
  `decisions.md` 83.5 KB, `testing.md` 55.6 KB, `RESTRUCTURE-PLAN.md` 47 KB (done), `THEMES-PLAN.md` 24 KB (themes
  removed 13 Dec).
- **Files**: Media 98 files, 19.7 MB, of which 15.95 MB (81%) no code loads: 32 of the 47 TGAs in
  `Media/Themes/default` (15.9 MB; the XP bar loads 15) and about 10 root TGAs. The 8 TGAs of the hidden classic XP bar
  (220 KB) go with its code. `tools/art-src/themes/default` minus `xp/` (~27 MB) and the frame scripts in
  `tools/themes/` serve the removed painted frame. 405 tracked files, 58.7 MB. `.github/pkgmeta.yml` ships `THEMES-PLAN.md`
  and the unused TGAs in the release zip. `make_art.py:572-573` lists the two untracked TGAs (`CursorBlank`,
  `ResizeArrow`), so `make_art --check` fails on a clean clone. The installed folder holds unloaded
  `Core/ThemeGeom.lua` and `UI/Frame/ThemeArt.lua`.
- **Tests**: 312 tests in 28 suites, 46.9 s (prereview 45 s). `height` 19.8 s + `widths` 6.6 s = 56%. Causes: the
  stub's `runUpdates` scans every frame ever made on each 0.05 s step (49% of the run); `test_height`'s `named()`
  rebuilds its key map inside eagerly built assertion messages.
- **Speed** (offline stub, 37-quest log, chain quest 6184, drawer open; widget calls are the C-boundary crossings the
  add-on makes, the best offline proxy for frame time):

| action | widget calls | API calls | garbage KB |
|---|---|---|---|
| Login build / warm-up | 5,997 / 4,034 | 209 / 594 | 5,373 / 1,162 |
| Open (first) / reopen | 2,850 / 2,838 | 534 / 71 | 497 / 186 |
| Idle 1 s, window open | 455 | 181 | 86 |
| Select a quest | 2,980 | 117 | 292 |
| QUEST_LOG_UPDATE, open, nothing changed (+0.55 s) | 4,751 | 1,149 | 947 |
| PLAYER_XP_UPDATE / UNIT_QUEST_LOG_CHANGED, open | 2,266 / 2,267 | 498 / 500 | 445 / 445 |
| GET_ITEM_INFO_RECEIVED, window **closed** | 407 | 10 | 42 |
| Search, 3 keystrokes / clear | 6,347 / 2,219 | 127 / 28 | 309 / 73 |
| List wheel notch (+glide) / page wheel notch | 2,829 / 110 | 40 / 13 | 85 / 11 |
| One corner-drag step / 10 steps | 2,239 / 22,470 | 45 / 460 | 141 / 1,315 |
| OpenQuest from a hidden window (tracker click) | 8,496 | | |

  Hot spots: every rebuild redraws everything (`S.Rebuild` → `OnModel` → `RenderAll`), and the 0.5 s follow-up always
  rebuilds; every rebuild recomputes every visible row's chain (`Q.Reset` wipes the chain cache; `fillQuest` asks
  `Questie.Chain` per row: 27 chain walks); one `DrawRows` fills all 39 pool rows (1,165 calls; 28 show at the default
  height) and select, search and Reveal draw it twice; the 0.1 s ticker re-sets nine button atlases each tick; the XP
  dash march sets texcoords per piece every frame (9 calls a frame; 67 in the level-up state); hidden windows still
  redraw the tray on item events (`IsShown` stays true while the window is hidden). 1,317 objects at login (the 39 list
  rows are 624 of them; the hidden classic XP bar 40). One `RenderDrawer` costs 760 widget calls.

## 3. Findings (by area; the evidence and file:line refs are in the milestone that acts on them)
- **Data / App** (C7): rebuilds aren't gated (A1); chains recomputed per rebuild (A2); XP gains rebuild the whole log
  (A3); two log walks per rebuild and a watchdog that allocates a table per quest per second (A5); OpenQuest draws the
  list three times (A6); ApplyIdeas on every render (A7); item events re-read the page for any item (A8); button
  handlers run while hidden (A9). Dead: the `xpBySelect` path (~20 lines); the `triggerEnd` branch never runs
  (`QuestiePlaces.lua:307` reads a field `Questie.lua:19-21` never loads: a latent bug, §6).
- **List / Page / Header** (C6, C8): double draws (B2); no row diff (B1); a wheel step refills all rows (B4); 11 rows
  never seen are built and drawn (B5); the header relays out on every render (B7). Page spacing has two unlinked
  sources of truth (runtime literals vs `Logic.Stack`, which only the test calls). Builders and placers sit in
  different files (`BuildPage` 167 lines). Dead: `Logic.DropCapSplit`, `ns.ScrollList`, `ns.Paragraphs`, theme
  leftovers (`ns.HeadMid`, `ns.PlaceRing`, `F.headTopLine:Show()`).
- **Footer / Frame / Popups** (C3, C8): the classic XP bar (~560 lines) is built at login and never shown; the cog's
  "End caps" and "Shimmer" change nothing since F6 (`decisions.md:385-392`); theme leftovers in the live bar (`dir`
  threading, `Y.ghostR`, `L.xpf.round`, `C.xpfPost*`, `C.xpLabel`); `SetGradientAlpha` fallbacks in 9 copies of a
  gradient helper; always-true guards; Resize and Corner duplicate ~150 lines of drag code. Speed: dash march (D-P1),
  motion re-hides hidden parts every frame (P3), relayout redraws unchanged parts per drag step (P4), `RenderXPF`
  re-places constant parts (P5), `XPMotion` makes tables every frame (P6).
- **Drawer** (C3, C5, C6, C8): one `RenderDrawer` costs 760 widget calls. An overflowing chain is laid out twice
  (C-P1); the panel's glide re-places every seam each frame (P2: 336 of a pick's 434 calls); item events redraw a
  hidden panel, since its gate `DrawerIsOpen` stays true after the window hides (P3); the card is hidden on every chain
  render (P6); static lookups repeat per render (P7). Files were split by overflow, not by job (`TrayItems`, `TabKit`,
  `GainRules`): one panel change reads six files (~1,590 lines), and `ns.DrawerKit` holds ~68 entries across 11
  files. Dead: `ns.Ease`, `ns.SetMapSlot`, the chain-state card model, `Logic.PlaceZones`, five one-liners. The map's
  OnUpdate is already cheap (5 calls a second, only while the map shows).
- **Cross-cutting** (C4, C6): comments carry history (dates, rounds, "the user", mock line numbers, CSS classes):
  about a quarter to a third of all comment text, and file headers are copied into REPOMAP, so agents pay twice.
  Duplicated helpers: gradient ×9, text width ×5, "the selected quest" ×4, pin-top-left ×5, Questie readers
  (`module` ×2, `get` ×3, NPC read twice into two caches), six identical settings getter/setter pairs, the list thumb
  re-implements `ns.SlimScroll`. Literal sizes in UI code despite the "sizes live in Layout" rule.

## 4. Milestones
Order: C1 makes every later check fast and measurable; C2-C3 delete; C4-C6 restructure; C7-C8 speed; C9 closes. Each
milestone ends with the checks in §5 and a STATUS hand-over. Sizes: S < 1 h, M 1-3 h, L 3-5 h of agent time.

### C1. Tooling and baseline (M; no add-on change, except B5's timer if the client needs it)
1. Fast tests: in `tests/wow.lua`, keep an index of frames with an OnUpdate (filled by `SetScript`/`HookScript`, run
   in creation order, so call order is unchanged); in `tests/test_height.lua`, memoise `named()` per namespace and
   build assertion messages only on failure; `tools/runtests.py -j N` runs suites in worker processes (default
   min(8, CPUs)). Prototyped: 46.9 s → 8.9 s wall, 312/312, goldens and trace unchanged. CI uses `-j`.
2. `tools/profile.py` + `tests/profile.lua`: the 34-action session from the research, reporting four measures
   apart (widget calls and quest/game API calls made by add-on code, garbage with the collector stopped, elapsed time
   on the stub) in three modes (`time` without wrappers; `count`; `sample` for per-function self/inclusive time and
   allocation). `--check` compares widget and API calls per action with `tests/perf-budget.json` and fails when an
   action costs more than its budget (+5%); prereview runs it (~3 s). The budget starts at today's numbers and is
   lowered by the milestones that earn it.
3. `tools/golden.py --remap`: compares a golden with the current dump after matching objects by parent chain, kind
   and properties instead of creation index, and lists only objects added, removed or changed (§1's rebaselines).
4. `tools/media_usage.py`: runs every suite with `SetTexture`/`SetAtlas`/`SetMask` path logging and lists Media files
   that no code path loaded, plus a grep for each stem (texture names are built from Layout tables, e.g.
   `ns.MEDIA .. name`). Input for C2.
5. `tools/sync_game.py`: the shipped set is built from the working tree, not from git (milestones may stay
   uncommitted): the `.toc`, every file it lists, and `Media/`, minus `.github/pkgmeta.yml`'s ignores (so
   `CLAUDE.local.md` and other local files never reach the game). It compares that set with the installed folder
   (changed, missing, extra); `--apply` copies changed and missing files; `--verify` then checks that every file the
   installed `.toc` lists and every texture path `media_usage` saw loaded exists there byte for byte, before the user
   is asked to `/reload` or restart. Extras are only listed (deleting there needs §8). Replaces the hand `cmp` loop in
   AGENTS.md.
6. `docs/STATUS.md` rewritten short (≤ 3 KB, lines ≤ 160 characters), stale lines fixed.
7. In-game probes, read-only, one `/run` each: does `C_AddOnProfiler` exist (real per-add-on CPU numbers for C9);
   does a texture still have `SetGradientAlpha` (C3); does `CreateAnimation("TextureCoordTranslation")` work and does
   it shift 8-value texcoords (C8); do `C_QuestLog.GetQuestIDForLogIndex`, `GetNumQuestObjectives` and
   `GetQuestObjectiveInfo` answer (C7); does UPDATE_FACTION fire on a standing change (B1's reputation
   trigger). Results go in `docs/agents/quirks.md`.
8. The two untracked TGAs: commit or delete with their `make_art` entries (§8 D1), so CI passes on a clean clone.
9. The in-game baseline, before anything changes: with `C_AddOnProfiler` (or B5's `/cql perf`), CQL's CPU over a fixed
   routine (open, five selects, a search, three wheel notches per pane, a corner drag, 30 s idle open, 30 s of questing
   events, close), written to STATUS; and `tools/shotdiff.py` baseline shots with noise floors for its three regions
   (open, closed, popup), reused after C3, C5 and C8 to show the pixels didn't move.

### C2. Delete unused files (S-M; after the §8 yes)
1. `Media/Themes/default`: the 31 TGAs no code loads and no test checks (15.9 MB). The 15 the XP bar loads stay where
   they are: the frame goldens record full texture paths and `test_theme.lua:113-122` checks that folder, so a move
   would break both with no gain. The XP art tool makes 19 of the folder's files; three of the deleted ones
   (`xp_rim`, `xp_rim60`, `xp_div`) leave its table too (`tools/themes/xp_final.py:26-27, 34`, and what only they
   use), else `--check` fails and a regeneration brings them back. The 16th file `test_theme` checks, `xp_ghost_cap`
   (never loaded: `Y.ghostR` never gets a texture), goes in C3 with `Y.ghostR` and its line in that test.
2. Root Media files that `media_usage` and the stem grep both call unused: `Cog`, and, only with §8 D2b (the user
   kept them on purpose: `decisions.md:168-169, 527-528, 612-613`), `BeadCurrent`, `BeadDone`, `BeadNext`, `PathDot`,
   `PathRing`, `Seal`, `Chevron`, `DungeonIcon` (35 KB, no runtime cost), with their `make_art.py:539-555` entries.
3. `tools/themes/`: `xp_final.py` (the live bar's art, with `--check`) and `common.py` (which it imports) stay; the
   frame scripts, `base.png`, `gen.sh` and the gitignored `work/` scratch (34 MB) go, and `README.md` shrinks to the
   XP tool. `tools/art-src/themes/default/xp/` stays (the tool's masters); the rest of `tools/art-src/themes/` goes
   (~27 MB).
4. `RESTRUCTURE-PLAN.md` and `THEMES-PLAN.md` move to `docs/history/` (references in `tools/prereview.py` and docs
   updated). `.github/pkgmeta.yml` then ships nothing unused.
5. The installed folder: after the repo deletes, `sync_game.py`'s dry run lists the extras, and the deletion list is
   that list cut to what the user approved (D4 for `Core/ThemeGeom.lua` and `UI/Frame/ThemeArt.lua`, D2 for theme
   TGAs, D1 for the two TGAs), so anything the user kept stays installed.
Check: `make_art --check`, `xp_final.py --check`, `media_usage` (every remaining file loaded, or listed as loaded by a
built name); goldens unchanged; in game (`/reload`: only unloaded files went): XP bar, beads, map, chain pane look the
same.

### C3. Delete dead code (M; after the §8 yes)
1. The classic XP bar: `ns.BuildXP`'s body (`XPBar.lua:25-204`, 40 hidden objects at login), `ns.RenderXPClassic`,
   `ns.XPTooltip` / `ns.ReadyTooltip` (`XPTips.lua:19-93`), `Logic.BAR_W`/`XP`/`MidX`/`XPTip`/`ReadyTip`
   (`XPRules.lua:13-152`; `byXP` stays), Layout keys `xpl`/`xpb`/`spark`/`cap`/`outline`/`streak`/`readyTip`, their
   width deltas (`Widths.lua:83, 135`), colours (`Colors.lua:83-88`), `Relayout.lua:95-98`, and its 8 TGAs with their
   `make_art` entries. Tests: the 7 classic tests in `test_xp`, `test_ideas` 266-303, `test_layout` keys,
   `test_theme.lua:269`, `test_dispatch.lua:22`; the "xp" break in `break_check.py:101` moves to `XPRules.lua`.
   The probe at `docs/testing.md:518` becomes `/run Screenshot()` (it stops the old bar's shimmer first; `test_golden`'s
   probe test needs exactly one screenshot and at least 10 probes), and `test_golden.lua:359`'s shimmer assertion on
   `F.xp.anim` goes with the golden builder's `shimmer` return. Its live callers change with it: `App/Boot.lua:21` (`ns.BuildXP()`) and the hide and
   stop of the old bar's parts in `ns.RenderXP` (`XPBar.lua:218-228`); the `F.xp` key leaves (§8 D5). Goldens
   rebaselined: the diff may only remove the hidden bar's objects.
2. If the user says yes (§6 B2): the "End caps" and "Shimmer" idea switches (`Ideas.lua:13-14`; out of the cog menu
   since 13 Dec, still set by `ns.SetIdea`) and what only they read. Saved files keep the stale keys (ignored). If no,
   both stay as switches that do nothing.
3. Theme leftovers: `dir` threading (`XPFinal.lua:301`, `XPDash.lua:41, 53`), `Y.ghostR` (`XPFinal.lua:99, 311`)
   with `xp_ghost_cap.tga`, its entry in `test_theme.lua:113`, the asserts that read it (`test_theme.lua:215, 265`)
   and its line in `tools/themes/xp_final.py:200` (else
   `--check` fails and a regeneration brings it back),
   `L.xpf.round`, `C.xpfPost`/`L`/`R`, `C.xpLabel`, `well.pad` (test only), `ns.HeadMid` (one caller; the constant
   inline), `ns.PlaceRing`'s no-op `Show`, `F.headTopLine:Show()` per render.
4. Unused names and keys, each re-grepped in add-on, tests and docs probes first. Not frozen: `I.Box`, `I.RightHalf`,
   `I.Tick`, `S.Player`, `S.ReadXP`, `L.MOCK_WIN`, `L.row.shadow`, `L.quest.ready.h`, `C.paneNote`, `C.placeDim`,
   `C.code.tabCount`. Frozen (§8 D6): `ns.ADDON`, `ns.hub`, `ns.After`, `ns.Hex`, `ns.RedCap`, `ns.Descendants`,
   `ns.ScrollList`, `ns.Paragraphs`, `Logic.DropCapSplit`, `ns.API` (an unread alias of the public table; the
   global `CleanQuestLog` stays).
   Test hooks stay and get a "test hook" comment: `ns.ScrollPage`, `ns.PageChips`, `ns.SplitFirstLetter`,
   `ns.lastToast`, `ns.lastError`, `Logic.DefaultStep`, `Q.ItemsState`, `Q.accessor`, `ns.SetIdea`, `ns.SetAllIdeas`.
5. The `xpBySelect` path (`Snapshot.lua:9-11, 40-48`, `Details.lua:136, 172`, `Check.lua:272`; `quirks.md:23`
   settled it); `/cql check`'s line for the removed `ns.rotation` (`Check.lua:150-153`); dead parameters (ChainWalk's
   `limit`, OnModel's `old`); always-true guards (`Resize.lua:126, 250, 287, 337`, `Corner.lua:102`,
   `Window.lua:248, 255`); `SetGradientAlpha` fallbacks if the C1 probe says the client lacks it; redundant calls
   (`ListRows.lua:186, 214`).
6. Drawer: `ns.Ease` (frozen, §8 D6), `ns.SetMapSlot` (`DrawerFrame.lua:338-342`, and `areas.md:19`), `K.SetTabOff`,
   `K.REP_ICON`, `F.chainThreads`, `F.drawerShade`, `F.trayShade` (keys nothing reads; §8 D8), `MapView.lua:22`'s
   unused locals, the orphan comment `MapDraw.lua:195`, `Layout.lua:233-234`. With §8 D8: the chain-state card model's
   unused fields (`DrawerRules.lua:235-244`, and ChainRewards' `items`/`choose`/`lastId`, one extra `Q.PanelItems` per
   chain render; `test_tray.lua:95-120, 143-144` follow), keeping a bare `{ state = "chain" }`, which `Tray.lua:192,
   204` read to pick the tab panel and its height (the test that picks a step, shuts its card and returns to the tabs
   stays) and `Logic.PlaceZones` (`PlaceRules.lua:74-84`; `PlaceRows` keeps only `.z`;
   `test_maprules.lua:177-203` follows). Kept as test API: `ns.HasChain`, `ns.ScrollDrawer`.
Check: the static scan again (no new unreferenced names), the remapped golden diff holds only the classic bar's objects
and `Y.ghostR`, `make_art --check` and
`xp_final.py --check`, shotdiff on the three regions.

### C4. Docs and comments diet (M)
1. Comments keep the contract and the why (WoW quirks, user decisions as a one-line pointer to `decisions.md`);
   history goes (dates, round names, "the user, 12 Dec", "was 6.67 before", mock line numbers, CSS class provenance,
   former file names): git and `decisions.md` hold it. Target: no history left and comments ≤ 25% of the add-on
   (33.7%; the area reads count ~50 KB of history); stale text fixed (`areas.md:18`, `XPRules.lua:163`, `XPTips.lua:1-4, 226`, `Window.lua:3, 228`,
   `Abandon.lua:289`, `Core.lua:87, 103`, `Widths.lua:17`, `State.lua:8`, `Colors.lua:94`, `Snapshot.lua:302`, the
   painted-frame comments in `TitleBar.lua:60-63`, `Toolbar.lua:262-263`, `Layout.lua:47`).
2. `docs/areas.md` ≤ 8 KB, no line numbers (the map has them): per area its job, files, entry points, owners and "to
   change X, edit Y" (the `Logic.Stack` and `K.StartDrag` traps fixed).
3. `docs/REPOMAP.md` becomes a short index plus one generated map per area (`docs/map/<area>.md`, ≤ 12 KB each,
   lines ≤ 200 characters); `repomap.py --check` covers them all; CI unchanged in shape.
4. `docs/testing.md` splits into how to run (≤ 10 KB) and `docs/probes.md` (the `/run` probes; `test_golden` reads the
   new path). `docs/decisions.md` gets an index by area at the top (the text stays).
5. AGENTS.md: the orientation path becomes STATUS → areas → that area's map → the files; ≤ 5 KB (it loads every
   session). prereview gains a docs lint: STATUS ≤ 3 KB, areas ≤ 8 KB, map files ≤ 12 KB, lines ≤ 200 characters.
Check: all suites, `repomap --check`, docs lint; no Lua line except comments changes (a diff check that strips
comments shows nothing).

### C5. Restructure I: files and folders (M-L; mechanical, goldens and trace byte for byte)
1. `Core/Layout.lua` splits: `Core/Layout.lua` (scale helpers and shared keys) plus one file per area
   (`Core/Layout/Frame.lua`, `Header`, `List`, `Page`, `Footer`, `Drawer`), keys unchanged; the `tokens` lint
   allowlist covers `Core/Layout/`. `Core/Colors.lua` the same if it is still over 8 KB after C4.
2. `Core/Widgets.lua` (at the cap) splits into widgets and `Core/Scroll.lua` (`ns.SlimScroll`, plus `ns.Glide`,
   `ns.ThumbDrag` and the grip from `App/Lifecycle.lua:145-264`), so Lifecycle keeps show/hide, ticker, warm-up,
   OpenQuest.
3. `UI/List`: the row menu and chat link (`Selection.lua:164-296`) → `RowMenu.lua`; the quest colour rules
   (`ListRows.lua:20-53`, also used by `ChainRows.lua:151`) → `Core/QuestColors.lua`. `UI/Header`: the header component
   the Drawer reuses (`DrawerFrame.lua:206`, `ChainRender.lua:119`) leaves `Toolbar.lua` for its own file.
4. `UI/Footer`: after C3, `XPBar.lua` holds only the live `ns.RenderXP` wrapper (and the selected-quest lookup C6
   shares out); it moves into `XPFinal.lua`, the emptied `XPBar.lua` goes, and then `XPFinal.lua` is renamed `XPBar.lua`
   (the live bar), listed once in the `.toc`; names unchanged.
5. `UI/Drawer` regroups by job into `Pane/` (DrawerFrame, DrawerSlide, Kit), `Chain/` (ChainRows, ChainRender,
   ChainBeads), `Map/` (MapView, MapDraw, MapArt, MapRules, PlaceRules) and `Panel/` (Tray, TrayMotion, Places,
   TrayTabs, TrayLists, OverviewRules, with the overflow files `TrayItems`, `TabKit`, `GainRules` folded back by job);
   `DrawerRules.lua` splits by the code that uses it. One `Kit.lua` holds what several files share; a kit entry used by
   one file becomes a local unless a test reads it.
6. The `size` lint also caps bytes (≤ 16 KB per file), so no file is a 35 KB read again; `owners`/`kits` lint
   prefixes follow the moves; `.toc` order keeps every file after what it uses (`check_toc`).
Check: goldens and trace byte for byte; a full game restart (moved files change the `.toc`; AGENTS.md), which the
user does, then `/cql check` and a look at every pane.

### C6. Restructure II: long functions, duplicates, one source of truth (L; goldens and trace byte for byte)
1. Each function over 80 lines becomes named steps of ≤ 40 lines: CheckLines (one "missing" loop instead of three),
   BuildPage (each block's builder moves beside its placer in `PageBlocks.lua`/`PageInk.lua`), renderCard, BuildXPF,
   RenderPage, buildWell, ChainWalk, buildTop, RenderXPF, RenderMap, RenderTray.
2. One helper each, in Core: gradient (9 copies), text width (5), the selected quest (4), pin top-left (5), a drag
   helper shared by `Resize.lua` and `Corner.lua` (~150 lines), one Questie reader (module, field, entity, zone name)
   shared by `Questie.lua`, `QuestieRewards.lua`, `QuestiePlaces.lua` (~50 lines), a spec table for the six settings
   getter/setter pairs that defines the same `ns` names (~65 lines), one base+delta loop in `Widths.lua`, the list
   thumb on `ns.SlimScroll`, one `XP_ICON`, one Questie map-icon fallback, `ns.IsOpen()` for the 15
   `ns.frame and ns.frame:IsShown()` checks.
3. Page spacing: one Layout margins table read by the runtime stacker and by `test_stack`; the runtime uses
   `Logic.Stack` (so the test guards what runs) or, if that can't stay byte for byte, `Logic.Stack` goes (§8 D7).
   Literal sizes in UI code move to Layout (`PageBlocks.lua:45-53, 169-171, 280`, `PagePane.lua:19-20`, the wheel
   constants, `SEL_BAND`).
4. Event routing becomes an explicit table in `Data/Snapshot.lua` (event → effect: rebuild, rebuild + follow-up, XP
   only, drop, details), replacing the `LIVE` booleans; locals named `Snap` for `ns.Snapshot` everywhere.
5. Drawer duplicates into the kit: text placers (×3: `Tray.lua:102`, `TabKit.lua:105`, `Places.lua:79`), pool idioms
   (×3), item fills (×2), colour codes (`K.Code` vs inline), the constants `WHITE` ×4, `XP_ICON` ×3, `QUESTION` ×2,
   `PARTY_ICON` ×2 (~60-80 lines); each call site's output compared before and after.
Check: goldens and trace byte for byte; break_check on every touched suite.

### C7. Speed I: events and the model (M-L; frame goldens byte for byte; dispatch trace rebaselined)
1. Gate rebuilds by a model diff (A1): the Request timers (next frame and the 0.5 s follow-up) build the new model and
   compare it with the old one, quest by quest in order, every field the model holds (a generic compare of the quest
   records, so a field added later is covered) plus counts and player. Equal → keep `ns.M`, skip `Questie.Reset` and
   `OnModel`. Show, OpenQuest and the warm-up stay ungated. The refreshes that ride along on every rebuild today get
   their own triggers or the user's OK (§6 B1).
2. `Q.HasChain(id)`: walk + faction filter + own-step check, cached until `Q.Reset(true)` (Questie ready), never filled
   before Questie is ready; the list (`ListRows.lua:269`) and `Selection.lua:247` use it, so only the selected quest's
   full chain is rebuilt. New name in `names-added.txt` (`ns.HasChain` is a different, frozen name).
3. PLAYER_XP_UPDATE: unless a full rebuild is queued, next frame update `M.player.xp` and `.max` only, `RenderXP`,
   `RenderTray` when the drawer shows (it reads UnitXP live), and the watchdog's stored player part. If the level
   differs from `M.player.level`, it takes the full path instead: a level change recolours the list (quest difficulty)
   and must never be absorbed by the XP-only path, or the later comparison would find nothing changed. (The research
   prototype had exactly this hole.)
4. One log walk per rebuild (Build fills the compare array); the 1 s watchdog compares quest ids and objective counts
   through `GetQuestIDForLogIndex` / `GetNumQuestObjectives` / `GetQuestObjectiveInfo` into a reused array (Clean Quest
   Tracker's `TrackerWatch` way) if the C1 probe passes, else today's walk with a reused parts table. Either way the
   array keeps each quest's readiness, as today's signature does, and one helper decides which log entries count, for
   the build and the watchdog alike (today `S.Build` skips hidden quests, tasks, bounties and repeated ids while
   `S.Signature` doesn't): if the two disagreed, an unchanged log would rebuild every second.
   `test_live.lua:149-176` follows.
5. OpenQuest's extra `ns.RenderList()` (`Lifecycle.lua:338`) goes; ApplyIdeas runs on show, warm-up and idea toggles
   only; `ns.SetActive`/`ns.SetLabel` return early when unchanged (the 0.1 s poll stays: the stock abandon popup has no
   event and AGENTS.md bars hooking it); `Buttons.lua:122-127` returns while hidden; the item callbacks that call `ns.RenderTray`
   (`TrayTabs.lua:367`, `QuestieRewards.lua:195-196`, and the reward index's end-of-build call at
   `QuestieRewards.lua:141`) return while the window is hidden (show redraws anyway).
   `ns.RenderTray` itself stays ungated, because the warm-up (`ns.Prewarm`, `Lifecycle.lua:276-285`) draws it while
   hidden on purpose;
   `Details.lua:147-151` re-reads only for item ids the entry waits for, and still on any item event while an entry
   item has neither an id nor a link (a provisional reward).
6. Small: `GetNumQuestLogEntries` once per walk; `RegisterUnitEvent("player")` for UNIT_QUEST_LOG_CHANGED; cache
   non-nil zone names and tag info per quest; `CheckChainParty` redraws once when the group turns solo (today a changed
   signature clears stale counts) and then skips its per-row work while solo; the title colour cached
   per model build (B6).
7. Tests first, failing before the change where they can: per gated event a no-change case (no `Rebuild` in the
   trace) and a change case for a title, the tracked flag and goal text (the list redraws); Questie becoming ready while
   the window is open (chain marks appear); switching quests with the drawer unchanged (the page head follows); an item
   event for a provisional reward with no id or link (the page re-reads); the warm-up fills the tray before the first
   open, and a later item event while hidden redraws nothing; an XP gain with the drawer open (the tray's
   XP follows); a quest turning ready with no event and no objective-count change (the watchdog catches it); and
   PLAYER_XP_UPDATE crossing a level followed by PLAYER_LEVEL_UP (the list's level colours update); a log holding a
   hidden quest, a task, a bounty and a repeated id stays still over two idle watchdog ticks (no rebuild); and a party
   turning solo clears the chain rows' party counts once, after which solo polls skip their work; a standing change
   with the quest log unchanged updates the Overview and Gains tabs (B1); the reward index finishing while the window
   is hidden (closed mid-build) redraws nothing, and the next show draws its rewards.
Prototyped in a scratch copy (item 1 as written, item 3, the setters and the tray gate of item 5): a QUEST_LOG_UPDATE
that changes nothing went from 4,751 widget calls to 114 (111 of them the idle ticks inside the measured 0.55 s), 1,149
API calls to 621, 947 KB of garbage to 237, 6.5 ms on the stub to 1.2; UNIT_QUEST_LOG_CHANGED 2,267 → 11, QUEST_WATCH_
LIST_CHANGED 2,304 → 17, PLAYER_XP_UPDATE 2,266 → 245, item event with the window closed 407 → 2, idle 455 → 205 a
second. 311 of 312 tests pass; the 312th is the dispatch trace, which differs where intended (`Build` before a skipped
`Rebuild`).

### C8. Speed II: drawing (L; frame goldens byte for byte except the named rebaseline; trace rebaselined)
1. List: one `RenderList(reveal)` per action (B2: Selection, SetSearch, ToggleAll, SetFilter, setAll); a row redraws
   only when its kind or drawn inputs change (B1, cleared on OnEnter so hover behaves as today); the wheel recycles
   rows by data index (B4; `test_select.lua:102-106` follows); rows are created and drawn only up to the visible height
   + 1, the pool growing when the window does (B5; goldens rebaselined: the remapped diff may only drop the subtrees of
   rows that can't show; tests grow, shrink and scroll the window, then click the last visible row, which must open
   the quest it shows); the
   header relays out only when counts, flags or the list head's width change (B7: `RenderToolbar` places the fold button
   and tabs from `L.listHead.w`; a test resizes the window with counts and flags unchanged and checks both move); search keeps a lower-cased title/zone index per model
   build; no new tables per row per draw (B10).
2. XP bar: the dash march as a `TextureCoordTranslation` AnimationGroup per parent, `Play` with the phase from
   `GetTime() % 2.3`, if the C1 probe passed and the user said yes to B4 (else unchanged; the remapped golden diff
   may then add only the animation objects). The dash tests read Lua `SetTexCoord` calls today; they are rewritten to
   check the animation's quarter-period offsets and the crest's sync, and both get an in-game look; motion keeps shown flags instead of re-hiding hidden
   parts every frame; `XPMotion` reuses its tables; `RenderXPF` returns early when its inputs match; the hover reuses
   its tables.
3. Relayout per drag step redraws only parts whose size changed (a right-edge drag that keeps the list's width and
   height doesn't redraw it); the classic bar's re-placing is already gone (C3).
4. Drawer: the chain is laid out once (row height doesn't depend on width: total from the heights, then the width;
   saves ~50 calls a row when the chain overflows); the glide moves only what moves (a tick placer for the tray box,
   part 5 of the seams and the card size; the card anchored once per run; `F.trayBox` reused: ~250 calls a pick);
   the card hides only on the switch from card to tabs; static lookups memoised per id (`K.Continent`,
   `K.RealFaction`, faction names, item info; nil never cached); `RenderDrawer` skips `RenderPageHead` only when the
   same action already ran it through `RenderList` and the drawer's open state hasn't changed since (it reads the
   selected quest's zone and level, the width and Questie's state, and the Map button shows the pane's state, which
   `ns.SlideDrawer` can change after `RenderList`: `DrawerSlide.lua:42-47`); a test turns Questie ready with the drawer
   preference on and checks the Map button shows the opened pane.
5. Last and optional: a page memo (B8, ~8%), font objects instead of per-string `SetFont` (B9, pixel risk: only with a
   golden and in-game match).
Measured on top of the C7 prototype (item 1's first four parts and `Q.HasChain`): select 2,980 → 1,248, search 3 keys
6,347 → 1,864, clear 2,219 → 553, wheel notch 2,829 → 403, open 2,850 → 1,696, reopen 2,838 → 1,684, drag step 2,239 →
1,366. Failing as intended: the trace, `test_select`'s slot contract, and the 10 frame goldens, whose diff only hides the
rows below the list's foot (drawn but clipped before).

### C9. Final sweep, Codex inspection, in-game pass (M)
1. Static scan and `media_usage` again; `profile.py` against the C1 baseline; the perf budget lowered to the new numbers.
2. Codex inspects the whole diff since `f50ca2b` read-only; findings fixed or recorded.
3. One in-game pass (skill `wow-ingame-check`): `/reload`, `/cql check`, open, select, search, scroll all three panes,
   drag a corner and an edge, the chain pane and map, tray tabs, XP hover, the level-up state if reachable, abandon with
   the stock popup, combat lockout, tracker click (OpenQuest). `C_AddOnProfiler` numbers if C1 found it.
4. The report page is refreshed with the after numbers; STATUS, AGENTS.md and memory updated.

## 5. Checks for every milestone
- `python tools/prereview.py` OK (from C1 it includes the perf budget and runs in about 10 s).
- Frame goldens byte for byte unless the milestone names a rebaseline; then STATUS lists what left the tree and why.
  The dispatch trace changes only in C7 and C8, and STATUS summarises the diff.
- The perf budget: no action costs more than its budget; the milestone's own targets are met and the budget lowered.
- `tools/break_check.py` for every suite the milestone touched.
- Name lists: removals in `names-removed.txt` (date, the user's decision), additions in `names-added.txt`.
- `tools/sync_game.py` (dry run, then `--apply`), `/reload` or restart as stated, `/cql check`, and a look at what the
  milestone touched.
- STATUS ≤ 3 KB with what's next; a `decisions.md` entry for each behaviour change the user approved.

## 6. Behaviour changes that need a yes
- **B1 (C7) Rebuild only on change.** Pixels driven by the model stay identical. Four things refresh today only as a
  side effect of every rebuild and would then wait for the next real change unless given a trigger: chain-step XP when
  Questie's buff or combat multiplier changes (proposed: on selection and on real changes only), Spoken's read-aloud
  button (proposed: checked on show), the XP posts' pixel snap after a UI-scale change (proposed: UI_SCALE_CHANGED and
  DISPLAY_SIZE_CHANGED), and faction standing in the drawer's Overview and Gains tabs (`TrayLists.lua:226` reads it
  live; proposed: UPDATE_FACTION redraws the tray while the drawer shows).
- **B2 (C3) The "End caps" and "Shimmer" switches**: out of the cog menu since 13 Dec (the user's word) but still set by
  `/run` (`ns.SetIdea`); only the hidden classic bar reads them (`XPBar.lua:243-244, 336`), so after C3 they do
  nothing. Yes: remove them (saved values ignored). No: keep them as switches that do nothing (Codex's pick: simplest).
- **B3 (C3) The `triggerEnd` latent bug**: either fix it (area quests' Route/Overview place moves to the trigger's
  end) or delete the dead branch. Recommended: delete now, fix later as its own round if wanted.
- **B4 (C8) The dash march as an AnimationGroup**: meant to be pixel-identical; it needs one in-game look, and it is
  reverted if any piece moves differently.
- **B7 (C8, optional) Map art keyed by the explored overlays, not the selected quest** (`MapDraw.lua:306`): no
  redraw of every tile when you pick another quest in the same zone, but newly explored overlays would then appear
  without a quest change. Recommended: yes.
- **B5 (C1) A `/cql perf` timer** only if the client has no `C_AddOnProfiler`: it is needed for the in-game baseline
  (C1.9) and the after numbers (C9).
- **B6 (process) A local commit at the end of each milestone** (no push), so nine sessions of work never sit
  uncommitted at once. Otherwise each milestone copies the changed files to `..\CQL-snapshots\C<n>-before\` first.
- Not proposed: D-P7 (dash arc 0.2 → 0.4, halves the pieces but changes pixels); lazy building at login (the user
  asked for the warm-up); a slower watchdog.

## 7. Risks
- **A field the model diff misses leaves the list stale.** The compare walks every field of every quest record
  generically, the watchdog stays as a backstop, and `test_live` gains a no-change case per gated event.
- **A golden rebaseline hides a regression.** Only C3 and C8 rebaseline, and each diff may only remove objects that
  were hidden or below the window's foot; the reviewer reads the diff, not just the pass.
- **The stub isn't the game.** Call counts and garbage are proxies; the probes, `C_AddOnProfiler` (or `/cql perf`)
  and the in-game passes measure the real thing. AnimationGroups, `SetGradientAlpha` and the TrackerWatch APIs are
  probed in game before any code depends on them.
- **Art deleted that a built name loads.** `media_usage` runs every suite and logs every texture path; the stem grep
  and an in-game look back it up.
- **Moves break load order.** `check_toc`, the tests (which load in `.toc` order) and `/reload`.
- **The milestones rewrite the same files.** One milestone per session, in order; C7 and C8 re-apply the prototypes
  on the restructured files rather than porting patches.
- **A milestone overflows a session.** C6 and C8 split in two (list vs the rest) if their first half fills the session.

## 8. Deletes that need a yes (one yes or no each)
- **D1** The two untracked TGAs (`CursorBlank`, `ResizeArrow`; `decisions.md:811` says `ResizeArrow` "stays in
  Media, unused") and their `make_art` entries; or commit both. Either way CI passes on a clean clone again.
- **D2** 32 unused TGAs in `Media/Themes/default` (15.9 MB) and `Cog.tga` if `media_usage` confirms it.
- **D2b** The 8 old textures `decisions.md` keeps "until the user says" (`Seal`, `Chevron`, `PathRing`,
  `DungeonIcon`, `BeadDone`, `BeadCurrent`, `BeadNext`, `PathDot`): 35 KB and 8 `make_art` entries; low value.
- **D3** `tools/themes/` except the XP art tool, and `tools/art-src/themes/` except `xp/` (~27 MB tracked, plus 34 MB
  of gitignored scratch). The 13 Dec themes removal kept them "until the user agrees".
- **D4** The installed folder's leftovers `Core/ThemeGeom.lua` and `UI/Frame/ThemeArt.lua` (unloaded); installed
  textures follow D1 and D2, and the deletion list comes from the final dry run (C2.5).
- **D5** The classic XP bar: code (~560 lines), its 8 TGAs, its tests, the frozen names `ns.BuildXP`, `ns.XPTooltip`,
  `Logic.BAR_W`, `Logic.XP`, `Logic.MidX`, `Logic.XPTip`, the later names `ns.RenderXPClassic`, `ns.ReadyTooltip`,
  `Logic.ReadyTip` (`names-added.txt`), and the `F.xp` key.
- **D6** Frozen names nothing uses: `ns.ADDON`, `ns.hub`, `ns.After`, `ns.Hex`, `ns.RedCap`, `ns.Descendants`,
  `ns.ScrollList`, `ns.Paragraphs`, `Logic.DropCapSplit`, `ns.Ease`, `ns.API` (an unread alias; the global
  `CleanQuestLog` table stays).
- **D7** `Logic.Stack`, only if C6 can't make the runtime use it.
- **D9** Other names and keys C3 removes, which AGENTS.md protects like every `ns.*` name: `ns.HeadMid` and
  `ns.SetMapSlot` (`names-added.txt`), `I.Box`, `I.RightHalf`, `I.Tick`, `S.Player`, `S.ReadXP`, and the unused
  Layout and colour keys listed in C3.3-C3.4. Each is re-grepped in add-on, tests and docs probes first.
- **D8** The chain-state card model's unused fields (a bare `{ state = "chain" }` stays) and ChainRewards' unused fields, `Logic.PlaceZones`, and the drawer keys nothing
  reads (`F.chainThreads`, `F.drawerShade`, `F.trayShade`, `K.SetTabOff`, `K.REP_ICON`); tests follow (C3.6).
- Moves, not deletes: `RESTRUCTURE-PLAN.md`, `THEMES-PLAN.md` → `docs/history/`.
- Outside the repo, not part of this plan: `..\CQL-snapshots` (65 MB; git holds every snapshotted state) and
  `..\CQL-session-prompts` (3.7 GB, 3.4 GB of it images; `decisions.md` cites its BUILD-PLAN files, so those stay).

## 9. Expected result
Widget calls per action (the C-boundary crossings that cost frame time), today → measured prototype (C7 + the list part
of C8 in a scratch copy) → target after C9:

| action | today | prototype | target |
|---|---|---|---|
| QUEST_LOG_UPDATE that changes nothing, beyond the idle ticks | 4,515 | 3 | ≤ 10 |
| UNIT_QUEST_LOG_CHANGED / QUEST_WATCH_LIST_CHANGED, no change | 2,267 / 2,304 | 11 / 17 | ≤ 20 |
| PLAYER_XP_UPDATE, window open | 2,266 | 245 | ≤ 150 |
| Item event, window closed / open and unrelated | 407 / 1,013 | 2 / 1,013 | ≤ 2 / ≤ 20 |
| Idle, window open, per second | 455 | 205 | ≤ 40 |
| Select a quest | 2,980 | 1,248 | ≤ 800 |
| Search, 3 keystrokes | 6,347 | 1,864 | ≤ 1,200 |
| List wheel notch | 2,829 | 403 | ≤ 450 |
| One corner-drag step | 2,239 | 1,366 | ≤ 400 |
| Open / reopen | 2,850 / 2,838 | 1,696 / 1,684 | ≤ 1,000 |
| Pick a chain step | 1,183 | 933 | ≤ 650 |
| OpenQuest from a hidden window | 8,496 | | ≤ 3,000 |

The four measures apart, for the no-change QUEST_LOG_UPDATE (+0.55 s) and for the whole 34-action session:

| | widget calls | API calls | garbage | stub time |
|---|---|---|---|---|
| No-change QUEST_LOG_UPDATE | 4,751 → 114 | 1,149 → 621 | 947 → 237 KB | 6.5 → 1.2 ms |
| Whole session | 80,404 → 37,926 | 7,019 → 4,785 | 13.7 → 10.3 MB | 99 → 69 ms |

Code and docs, today → target: tests 46.9 s → ≤ 10 s wall (prototyped 8.9 s); comments 33.7% → ≤ 25% and no history;
largest file 35.5 KB → ≤ 16 KB; orientation docs (STATUS + areas + map) 124 KB → ≤ 25 KB; Media 19.7 MB → ~3.5 MB;
tracked repo 58.7 MB → ~13 MB; objects at login 1,317 → ≤ 1,110.

"100x" holds for widget calls where the add-on works most while you play: an event that changes nothing drops from
~4,500 calls to a handful, a hidden window's item event 200x. API calls fall only about 2x there and garbage about 4x,
because the model is still built to be compared; stub time about 5x. Clicks get 2-7x cheaper (they already finish in
a few milliseconds), idle work about 10x. The stub's numbers are proxies; C9 measures in game.

## 10. Review history
- **Round 1** (Codex: Go with changes), all five points taken: (1) moving the XP textures would break the goldens'
  recorded paths and `test_theme`'s folder check, so they stay put and `xp_ghost_cap` goes with `Y.ghostR` (C2.1,
  C3.3); (2) restarts follow AGENTS.md (C5 needs one, done by the user) and the sync tool reads `.github/pkgmeta.yml`
  over tracked files only (C1.5); (3) D5 now lists `Logic.BAR_W`, `Logic.XP`, `Logic.MidX`, `Logic.XPTip` and C6 points
  at D7; (4) C7.7 adds the tests (no-change and change per event, Questie ready while open, quests switched with the
  drawer unchanged, a provisional reward with no id or link), Details keeps a retry for such rewards, and
  `RenderPageHead` is skipped only on the redundant drawer call; (5) §9 gives widget calls, API calls, garbage and
  stub time apart, from a new prototype of the model diff as written (it costs more API calls and garbage than the
  first prototype's signature gate: the price of not missing a field).
- **Round 2** (Codex: Go with changes), all five taken: (1) the sync tool builds the shipped set from the working tree's
  `.toc` and `Media/` (new files may be uncommitted) and verifies the installed copy before any restart (C1.5); (2) C3
  updates the classic bar's live callers (`Boot.lua:21`, `ns.RenderXP`'s hide of `F.xp`) and drops `xp_ghost_cap` from
  `xp_final.py:200`, with both art checks in C3; (3) §8 D9 lists `ns.HeadMid`, `ns.SetMapSlot` and the other names and
  keys C3 removes; (4) the XP-only path never absorbs a level change, and C7.7 adds the ready-without-event and
  XP-then-level-up tests; (5) C1.9 takes the in-game baseline (CPU over a fixed routine, shotdiff shots) before
  anything changes.
- **Round 3** (Codex: Go with changes), all five taken: (1) the item callbacks return while hidden instead of gating
  `ns.RenderTray`, which the warm-up draws hidden on purpose, with a warm-up test (C7.5, C7.7); (2) one helper decides
  which log entries count for the build and the watchdog, tested over two idle ticks (C7.4); (3) the golden rule names
  every expected difference (C3: the classic bar and `Y.ghostR`; C8: hidden rows, and the dash animation with B4) and
  C1.3 adds a remapped diff, since `GOLDEN.Dump` numbers objects by creation; (4) party-to-solo redraws once (C7.6,
  C7.7); (5) installed deletions come from the final dry run cut to the approved items (C2.5, D4).
- **Round 4** (Codex: Go with changes), all five taken and checked in the code: (1) C2.1 drops `xp_rim`, `xp_rim60`,
  `xp_div` from the XP art tool too (it makes 19 files, these three unused); (2) D8 keeps a bare `{ state = "chain" }`
  for `Tray.lua:192, 204`; (3) C3 also fixes `test_theme.lua:215, 265`, turns the `testing.md:518` probe into
  `/run Screenshot()` and drops `test_golden.lua:359`'s shimmer assertion; (4) C5 moves `ns.RenderXP` into
  `XPFinal.lua` before the rename; (5) C8 adds a resize test for the header skip and rewrites the dash tests for B4.
- **Round 5** (Codex: Go with changes), all five taken and checked in the code: (1) B1 adds faction standing in the
  Overview and Gains tabs (UPDATE_FACTION trigger, C1 probe, C7.7 test); (2) `RenderDrawer` skips `RenderPageHead` only
  if the drawer's open state also stayed the same, with a Questie-ready test (C8.3); (3) the C8 golden rule allows
  exactly the missing offscreen row subtrees, with grow, shrink, scroll and last-row-click tests; (4) the reward
  index's end-of-build redraw is gated too, with a close-mid-build test (C7.5, C7.7); (5) B2 is reworded: the
  switches already left the cog, so the choice is removing two switches that do nothing after C3, or keeping them.
- **Close**: five rounds was the agreed cap. Every round answered "Go with changes", none raised a blocker, and all 25
  points were checked against the code and taken; round 5's changes were not re-reviewed. Codex inspects the finished
  code in C9.
