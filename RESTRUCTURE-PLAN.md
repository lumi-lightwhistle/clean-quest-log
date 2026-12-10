# Clean Quest Log: restructure plan
Moved in R1 (D3): `PLAN.md`, `PLAN-REVIEW-LOG.md`, `BUILD-BRIEF.md`, `BUILD-NOTES.md` and `tools\m1-side-by-side.png` now live in `docs\history\`; BUILD-NOTES' live content is in `AGENTS.md`, `CLAUDE.local.md`, `docs\STATUS.md`, `docs\decisions.md`, `docs\testing.md`, `docs\areas.md`, `docs\agents\workflow.md` and `docs\agents\quirks.md`.

For the Claudex loop: Claude writes, Codex reviews read-only (at most 5 rounds), Phase 2 builds only after
"Verdict: Go" and the user's go-ahead (given 9 Dec 2026 after round 5; decisions in section 10). Review history with every finding and what was done about it: section 11.
Written 9 Dec 2026 from a read of `BUILD-NOTES.md`, `PLAN.md` §2, §4, §6, §10, the 14 Lua files, the tests and tools,
and Clean Quest Tracker's layout (read only). Nothing in the add-on has changed.

## 1. Goal and hard rules
Make Clean Quest Log cheap and safe to change: a change to one screen area touches one small, obvious set of files,
and an agent reads a few KB, not tens of KB, to make it. Then lay it out like Clean Quest Tracker (CQT) for GitHub.
- **No behaviour or pixel change** unless the user asks. Every step keeps green: `python tools\runtests.py` (18
  suites, 152 tests, lupa Lua 5.1 on `tests\wow.lua`), `python tools\check_lua.py`, `python tools\check_toc.py`,
  `python tools\make_art.py --check`, the layout suite against `tools\mock-boxes.json`, and
  `python tools\break_check.py` (every suite fails once with its rule broken).
- Every `ns.*` name and every `F.*` key keeps its name (tests use ~45 `F` keys and ~43 `ns` names; in-game probes use
  `CleanQuestLog._internal`). `CleanQuestLog.OpenQuest` / `.Toggle`, saved-variable names and schema, the slash
  command, named frames and the `.toc` tags stay as they are.
- User decisions stay (PLAN.md §2, BUILD-NOTES "After M5"): Show on map only opens the world map; the abandon popup
  is ours, at the top centre of the screen; the Questie bridge reads QuestieDB's public API first; cog = MenuUtil
  menu, no settings window. The "Open deviations" list (BUILD-NOTES §2) is carried verbatim into
  `docs\decisions.md`; none is "fixed" here.
- Read-only: Kerzo, Questie, QuestieDB, CleanQuestTracker, saved variables, other add-ons. No commits, pushes or
  GitHub repo unless asked; ask before deleting (section 10 asks for the deletes this plan needs).
- Game: never `open_application` on WoW; grants "World of Warcraft", "wow.exe", "File Explorer" in that order; on
  lost focus stop and ask; `/run` probes under 255 characters. Compare with `cmp` before copying to
  `D:\World of Warcraft\_forever_\Interface\AddOns\CleanQuestLog\`; say each time whether `/reload` is enough (changed
  Lua only) or a **full restart** is needed (any new file, `.toc` change, or new or changed TGA).

## 2. Findings (what makes changes expensive or risky today)
Measured 9 Dec 2026. Add-on: 14 Lua files, 6,539 lines, 213 KB (~53k tokens). Tests: 133 KB of suites + 42 KB stub.
1. **The read-first doc dominates agent cost.** `BUILD-NOTES.md` (38.7 KB, ~9.7k tokens) says "read this first" and
   mixes status history, method, game driving, quirks, mock facts and the code map. For five typical small changes
   it is 62-94 % of what an agent reads (section 2a). `PLAN.md` (80 KB) is cited from code comments ("PLAN.md 4.11").
2. **Large files, one giant function.** 8 of 14 files exceed 400 lines: `UI\Page.lua` 955 (`ns.RenderPage` alone is
   lines 546-946, ~400 lines with 7 inner functions, so any page change means reading all of it), `UI\Drawer.lua`
   831, `Core\Logic.lua` 699 (pure rules of five areas), `Core\Input.lua` 692 (render glue, idea switching,
   show/hide, ticker, OpenQuest, keys, login build and a 270-line `/cql check`), `UI\List.lua` 497,
   `Data\Snapshot.lua` 470, `UI\Frame.lua` 431, `UI\Buttons.lua` 409.
3. **Shared tables with many writers.** `ns.S` (view state) is created in `UI\Frame.lua` and written by List, Page,
   Drawer and Input. `ns.db` / `ns.cdb` (saved variables) are written by Frame, List, Drawer and Input, and `cdb.closed` is mutated inside
   Logic (ToggleZone / ToggleAll get the table). `ns.F` (frame
   registry) is filled by 7 files with no owner list. `ns.M` (model) has one owner (good).
4. **Hidden coupling.** An idea switch is spread over 4+ files (`ns.IDEAS` in Core.lua, `ns.IDEA_APPLY` in Input.lua,
   the cog menu in Toolbar.lua, the effect in the area). `ApplyFrameIdeas` (Frame) calls `ns.ApplyDrawerStone`
   (Drawer). `RenderAll` re-applies every idea on every model change. Handler order of events with several
   handlers (PLAYER_REGEN_ENABLED: Core, Snapshot, Buttons, Input; QUEST_REMOVED; QUEST_LOG_UPDATE) is set by `.toc`
   order, implicitly.
5. **Duplicated helpers.** `local function u(v)` at the top of 7 UI files (same as `ns.U`; Logic's nested `u` is another thing); the pixel scroll with slim thumb twice
   (`drawScroll` in Page and Drawer, near identical); parallel row handlers in List and Drawer.
6. **Tokens leak.** Layout and colours are mostly central (`Core\Layout.lua`, `ns.C` in `UI\Art.lua`), but ~29
   `u(<number>)` and ~15 literal colours sit in UI code (popup height 83.6, drawer height 315.11, gild alpha .42,
   search hint colour kept in Layout). Three files have no section banners (Layout, Questie, XPBar).
7. **Tests are tied to names, and the break check to paths.** Renaming any `F` key or `ns` name breaks tests (fine if
   names are kept, section 1). `tools\break_check.py` names a file and exact text per suite, so every move must edit
   it. `tools\check_toc.py` scans only `Core`, `Data`, `UI`. `runtests.py` prints 13.9 KB per full run unless `--quiet`.
8. **No safety net for moves.** The stub doesn't render, and no test pins the whole frame tree, so a move that changes
   creation order (draw order within a layer), a point, a colour or a handler order could pass all 152 tests.
9. **No history.** The repo has no commits: no diff per step, no rollback.
10. **Big files beside code.** Fixtures 220 KB, `tools\mock-boxes.json` 108 KB, `tools\m1-side-by-side.png` 2.6 MB.
    No README, CHANGELOG, CI, repo map or agent rules file.

What is already good and stays: one layout table checked against the mock's boxes; pure rules tested on the mock's
own data; the scope-aware globals check; the break check; a stub that errors on unknown methods; header comments in
every file; `/cql check`.

### 2a. Agent cost per change (bytes read; ~4 bytes per token)
| Change | Today | Target (estimate) |
|---|---|---|
| Rewards block on the page | 62.7 KB (~15.7k tok): BUILD-NOTES 38.7, RenderPage 12.2, pools 3.3, Layout 8.5 | ~13 KB (~3.3k): AGENTS 4.5, areas row 2, PageRewards 5.1, Layout §Page 1.6 |
| Drawer row hover colour | 42.9 KB (~10.7k) | ~10 KB (~2.5k) |
| Add an idea switch | 61.6 KB (~15.4k), incl. test_ideas 17.9 | ~13.5 KB (~3.4k): one Ideas file 4.9, one test as template |
| Esc / key change | 49.0 KB (~12.3k) | ~12.5 KB (~3.1k) |
| List right-column text | 41.3 KB (~10.3k) | ~9 KB (~2.3k) |
Plus per session: tests' output 13.9 KB per full run (0.6 KB with `--quiet`); a full screenshot ~1.6k tokens, a
scripted pixel diff ~50. Most of the saving comes from the docs (item 1), then from splitting RenderPage and Input.

## 3. Target structure
Areas are folders; a file stays under ~400 lines; `.toc` order = folder order below. Line counts are estimates from
the code that moves (no new behaviour). ~41 Lua files.
```
Core/      Core.lua      ~100 namespace, public API, event hub, combat flag, Print / After / Public, slash
           State.lua      ~50 creates ns.S (view state) and ns.F (frame registry); header lists each field's owner
           Layout.lua    ~180 every box, one banner section per area (Frame, Header, List, Page, Footer, Drawer, Popups)
           Colors.lua     ~80 ns.C and ns.Hex (from UI\Art.lua), same area sections; literal colours move here
           Widgets.lua   ~330 rest of Art.lua (Text, fonts, atlases, RedButton, SetActive, Tip, levels helpers),
                              TrimRings / InnerLine (from List), ReadyIcon, SlimScroll (the shared pixel scroll)
           Rules.lua      ~70 creates ns.Logic; Logic.lua 13-70 whole (Fmt, Pct, Band, GoalName, DifficultyRGB)
Settings/  Settings.lua  ~110 saved variables + schema; the only writer of ns.db / ns.cdb (small Save* setters)
           Ideas.lua     ~170 ns.IDEAS + ns.IDEA_APPLY side by side, Idea / SetIdea / SetAllIdeas, the cog's menu
Data/      Snapshot.lua  ~300 model ns.M: build, signature, rebuild / request / watchdog, Report
           Details.lua   ~175 the selected quest's details cache (Snapshot.Details)
           Questie.lua   ~340 Questie bridge (unchanged, banners added)
           ChainRules.lua ~280 Logic.lua 365-642 whole: FirstPlace, ChainWalk, FactionOK, Chain, DefaultStep, ChainXP,
                              DrawerOpen (pure)
           Spoken.lua     ~35 SpokenShows and the Spoken lookups (from Page)
UI/Frame/  Window.lua    ~220 window, face, ApplyLevels / LevelNew, drag and saved position
           FrameArt.lua  ~170 shadow, warm / shade / edges, gild, knots, ApplyFrameIdeas
UI/Header/ TitleBar.lua  ~120 title, book, close box, ready badge (BuildBadge / RenderBadge)
           Toolbar.lua   ~230 All tab, count pill, search box, cog button, RenderToolbar
UI/List/   ListRules.lua ~215 Logic.lua 71-283 whole: Rows, ToggleAll / Zone, RightText, RowIcons, Order, Move,
                              MaxOffset, Reveal, AfterAbandon (pure)
           ListPane.lua  ~140 pane art, BuildList, DrawRows, RenderList, ScrollList, ApplyListIdeas
           ListRows.lua  ~190 row pool: make, fill quest / zone, hover, click, QuestRGB
           Selection.lua ~130 SelectQuest, MoveSelection, SetSearch, ClearSearch, ToggleAll, AfterAbandon,
                              EnsureSelection and RestoreSelection (from Input)
UI/Page/   PageRules.lua  ~60 Logic.lua 643-699 whole: Stack (and its local collapse), DropCapSplit (pure)
           PagePane.lua  ~270 BuildPage, pools, scrolling, ApplyPageIdeas
           PageRender.lua ~110 RenderPage: a context, the blocks in order, stacking, fade
           PageBlocks.lua ~300 title, chips, objective and goals, turn-in, chain link, headings, description
           PageRewards.lua ~140 choices grid, reward plates, MoneyText
           PageInk.lua   ~170 ink rules and the drop cap (SplitFirstLetter, measure, fill, place)
           ReadAloud.lua  ~70 Spoken's Play button beside the title
UI/Footer/ XPRules.lua    ~80 Logic.lua 284-364 whole: XP, MidX, XPTip (pure)
           XPBar.lua     ~340 fills, ticks, labels, spark, caps, shimmer, tooltip
           Buttons.lua   ~130 Abandon / Track / Share / Close, RenderButtons
UI/Drawer/ DrawerFrame.lua ~320 box, stone, tab, seal, rotated text, ApplyDrawerStone
           DrawerSlide.lua ~100 open / close (SetDrawer / SyncDrawer / SlideDrawer), Show on map
           ChainRows.lua ~220 rows, details, path pieces
           ChainRender.lua ~150 chain layout, ScrollDrawer, RenderDrawer
UI/Popups/ Abandon.lua   ~290 the abandon popup (ns.Abandon), stock-popup detection
           Toast.lua      ~45 the toast
App/       Lifecycle.lua ~180 ApplyIdeas, RenderAll, OnModel, Show / Hide / Toggle, ticker, OpenQuest
           Keys.lua      ~125 L key, Esc catcher, arrow keys (with their frames)
           Boot.lua       ~90 build at PLAYER_LOGIN in today's order, combat handlers, Kerzo notice
           Check.lua     ~275 /cql check and /cql check <questID>
```
Rules that come with it:
- Logic.lua moves by whole sections (the line ranges above), so every function has a destination (MaxOffset and
  FirstPlace included); prereview checks that every `ns.*` and `Logic.*` name in the frozen R2 list is still defined (none lost or renamed) and that each new name is one the plan adds, listed with its milestone in `tools\names-added.txt` (the setters, `RevealZone`, `ResetStep`, `RestoreSelection`, `RestoreDrawerWant`, the `*Kit` tables; `ns.U` already exists in Layout.lua and is in the baseline); a harness test also checks at load time that every frozen name still holds a value of the Lua type it had at R2 (most are functions; `Logic.BAR_W` and `Logic.CHAIN_LIMIT` are numbers, `Logic.TYPE_ICON` and `Logic.FACTION_MASK` tables). Fields filled later are checked when they are: `ns.M` is a table holding the mock's quests once the window is shown, and `ns.lastError` holds the error after a forced `WithSelected` callback failure.
- **One owner per shared field.** `Core\State.lua` creates `ns.S` and `ns.F` and its header lists each field's owner
  (an area folder). Today's other writers are routed to the owner first, with the same effect at the same moment:

  | Field | Owner | Writes routed to it |
  |---|---|---|
  | `S.sel` | UI\List (Selection) | Input's EnsureSelection moves to Selection; Boot's `S.sel = cdb.selected` becomes `ns.RestoreSelection()`, called at the same point |
  | `S.step` | UI\Drawer | SelectQuest's `S.step = nil` becomes `ns.ResetStep()` (Drawer), called at the same place |
  | `S.want` | UI\Drawer | Boot's `S.want = cdb.drawerWant` becomes `ns.RestoreDrawerWant()`, same point |
  | `S.q`, `qRaw`, `qShut`, `offset` | UI\List | OpenQuest's zone reveal (`S.qShut[zone] = nil` while a search is on, else `cdb.closed[zone] = nil`) becomes `ns.RevealZone(zone)` (Selection), called at the same place; ListRules mutate `qShut` on the table Selection passes, as today |
  | `cdb.closed` (saved) | UI\List | Settings creates it at load; after that only UI\List writes it: `ns.RevealZone`, and ListRules' ToggleZone / ToggleAll, which mutate the table Selection passes (their only caller), as today |
  | `S.pageOff` / `S.drawerOff` | UI\Page / UI\Drawer | none |
  | `ns.db`, `ns.cdb`, every other field | Settings\ | `ns.SavePoint` (Frame), `ns.SaveSelected` (Selection), `ns.SaveDrawerWant` (Drawer), `ns.SaveChecks` (Check); Ideas.lua writes `db.ideas` |
  | `ns.M` | Data\Snapshot | none |
  | each `F` key | the file that builds it | none |

  Each routing lands in the milestone that moves its writer (Settings ones in R3); the lint warns until then and is
  an error from R9.
- **Area-internal helpers** that several files of one area share go on one area table (`ns.PageKit`, `ns.DrawerKit`,
  `ns.ListKit`), used only inside that folder (checked). Everything public keeps its `ns.*` name.
- **Late binding stays.** Cross-file calls go through `ns.X()` at call time, never a load-time local copy, so tests
  that wrap `ns.RenderXP` etc. still see the calls, and load order only matters for the tables (`ns.F`, `ns.C`,
  `ns.Layout`, `ns.Logic`, `ns.Snapshot`), which are created before anything that captures them.
- **Order is kept.** Build order (BuildFrame, Toolbar, List, Page, XP, Buttons, Drawer) and every Build function's
  creation sequence stay as today: a split builder is called from the same place, in the same sequence, so regions
  are created in the same order. Per event, the handlers stay in today's order.
- **Tokens:** no `u(<number>)` or literal colour in UI code except 0, 1 and documented alphas; each moves to its
  area's section in `Core\Layout.lua` / `Core\Colors.lua` (same value, so the golden test stays identical).

### 3a. Each area: files, tokens, tests, in-game check, recipes
| Area | Files | Tokens | Tests | In game |
|---|---|---|---|---|
| Header | UI/Header/*, cog menu in Settings/Ideas | Layout §Header (book, title, close, badge, all, pill, pillOld, search, cog); Colors §Header | layout, list (search, All), ideas (tidy, search, badge), select, golden | `/cql check` toolbar lines; shot diff of the title and toolbar band |
| Left pane | UI/List/* | Layout §List (list, ls, row, thumb, zone, quest); Colors §List | list, select, layout, ideas (light, icons), golden | shot diff; Up / Down over the list; fold a zone |
| Right pane | UI/Page/*, Data/Spoken | Layout §Page (page, ps, corner, play, meta, rules, dropcap); Colors §Page | pagefx, stack, turnin, spoken, details, layout, golden | shot diff of a quest with goals and rewards |
| Footer | UI/Footer/* | Layout §Footer (xpl, xpb, spark, cap, outline, streak, buttons, redCap); Colors §Footer | xp, abandon (greying), ideas (spark, caps, shimmer), golden | shot diff (XP strip masked: shimmer); hover the bar |
| Chain drawer | UI/Drawer/*, Data/ChainRules | Layout §Drawer (drawer, tab, chainRow, chain); Colors §Drawer | chain, chainrows, drawer, golden | open / close; shot diff with it open and closed |
| Popups, toasts | UI/Popups/* | Layout §Popups (pop, toast) | abandon, golden (popup state) | open the abandon popup, Cancel; Esc order |
| Frame art | UI/Frame/* | Layout §Frame (k, topDrop, win, fbg, edges, top, bot, knots, shadow); Colors §Frame | drawer (levels, face), ideas (frame six), layout, golden | shot diff whole window |
| Data | Data/* | none | snapshot, live, details, chain, check, spoken | `/cql check <questID>`; `lastError` probe |
| Input, keys | App/Keys, App/Lifecycle (OpenQuest) | none | keys, select | L, Esc order, arrows (combat items stay on the user's checklist) |
| Settings, ideas | Settings/* | none | ideas, list (closed zones), select (saved quest), drawer (want) | cog menu: switch one idea off and on |
Recipes ("to change X, edit Y", the full list goes in `docs\areas.md`): pill place = Layout `pill` (+ layout test);
row height = Layout `row.h`; right-column text = `ListRules` `RightText` + test_list; rewards = `PageRewards`; block
spacing = the margins in `PageBlocks` + `PageRules.Stack`; drop cap = `PageInk` + Layout `dropcap`; XP labels =
`XPRules` + test_xp; button greying = `Buttons.RenderButtons` + test_abandon; chain rules = `ChainRules` + test_chain
(fixtures); drawer rows = `ChainRows` + Layout `chainRow`; popup place = Layout `pop.top`; popup rules = `Abandon`
`A.Accept` + test_abandon; frame levels = `Window.ApplyLevels` (quirk: sibling frames tie); new quest field =
`Snapshot` `S.Build` + test_snapshot; Esc order = `Keys` + test_keys; new idea = `Ideas` (registry row + its apply
list) + the area's render + test_ideas.

## 4. Conventions (matching CQT where it fits)
- `AGENTS.md` (~4.5 KB, short rules; CQT's shape): what the add-on is, the workflow (orient with the repo map, read
  slices, small change, `python tools\prereview.py`, copy, then `/reload` for changed Lua or a full restart for new files, `.toc` changes and new or changed TGAs, word for word from BUILD-NOTES §3), the Never list (section 1),
  the shape of the add-on, "open when needed" links. `CLAUDE.md` = `@AGENTS.md` + pointer to `CLAUDE.local.md` (not
  in git: the D:\ paths, screen size, grant order, click coordinates from BUILD-NOTES §4).
- `docs\REPOMAP.md` generated by `tools\repomap.py` (CQT's, adapted: our `.toc`, our prefix, every file's header,
  sections and functions with lines; plus a tests section: each suite's header line and test names; plus the owner
  of each `F` key). `--check` mode for CI.
- `docs\areas.md`: section 3a in full, updated per milestone (the "start here" for a change).
- `docs\agents\quirks.md` (BUILD-NOTES §5 and "The stub can't see draw order"), `docs\agents\workflow.md` (§3, §4
  without machine numbers, §6, token habits, the Claudex loop), `docs\testing.md` (offline suites and what each
  covers, break check, golden, `/cql check`, the in-game checklist from BUILD-NOTES and PLAN 6.6, which change needs
  which layer), `docs\decisions.md` (PLAN §2, later user decisions, Open deviations verbatim), `docs\STATUS.md` (the
  short handoff that replaces BUILD-NOTES §2: milestone table, next step, what was checked in game).
- `README.md` (players), `CHANGELOG.md` (0.1.0; release-please owns it once on GitHub).
- `.github\`: `ci.yml` (both jobs `pip install lupa numpy pillow`; lua-syntax: `check_lua.py`, `check_toc.py`,
  `make_art.py --check`; lua-tests: `runtests.py --quiet`, `repomap.py --check`; conventional-title), verified from
  an isolated copy of the files git would track (`git ls-files -co --exclude-standard`, filtered to files that exist, since a moved file's old staged path stays listed until the move is staged; copied to a temp folder
  with no sibling projects), which works with either rollback choice (D1) since the repo has no commits; R1 checks that the copy holds the archived `docs\history\` files and both inputs in `tools\art-src\`, `pull_request_template.md`,
  `release-please-config.json` + manifest (0.1.0, `extra-files: CleanQuestLog.toc`), `release.yml`, `package.yml`
  (upload steps off until a CurseForge project exists), `pkgmeta.yml` (ignore tools, tests, docs, .github, AGENTS.md,
  CLAUDE.md), `dependabot.yml`; `.gitignore` (CLAUDE.local.md), `.gitattributes`. CODEOWNERS when the repo exists.
- `tools\prereview.py`, one command, prints failures and one summary line only: check_lua, check_toc, make_art
  --check, runtests --quiet, repomap (rewrite), and lints: header comment and banners in every Lua file, files over
  400 lines (warning), each `ns.S` field, `ns.db` / `ns.cdb` and `ns.M` written only in its owner folder (section 3
  table), each `F` key assigned in one file,
  each `ns.X` defined in one file, no `ns.*` / `Logic.*` name of the frozen R2 list lost and no new one outside `tools\names-added.txt`, ListRules' ToggleZone / ToggleAll called only from UI\List (they write `cdb.closed` and `S.qShut` through their arguments, which a text lint can't see), `*Kit` tables
  used only in their folder, no `u(<number>)` or literal colour outside
  Layout / Colors (allowlist), every break text found exactly once, every `F` key and `ns` name the tests use still
  defined. `--full` adds `break_check.py`.
- Section banners and a header comment in every Lua file; small files; one owner per shared table; tokens in one
  place per area (section 3).

## 5. Safety net (built before any code moves)
1. **Golden frame tree** (`tests\test_golden.lua`, `tools\golden.py --update`, `tests\golden\*.txt`). The stub keeps
   every frame and region in creation order (`WOW.frames`). For 8 states (the mock's four: 6184 default with the
   drawer open, 92069 (seeded with the choices, fixed reward, money and item data test_details.lua uses, since `T.MockLog()` leaves them empty, so the rewards grid is in the tree), 2741, 3509; the abandon popup open; every idea off; a search with no match; the drawer
   closed), after a fixed clock and `WOW.FinishAnimations()` (below), it writes one line per object: kind, name,
   parent, shown, alpha, scale, level, strata, draw layer and sublevel (the stub will keep the sublevel
   `CreateTexture` gets, which it drops today, and `SetDrawLayer`'s; the drawer orders overlapping textures by
   sublevel), points (relative object by index), size, text, font, colours, texture / atlas, and
   the visual calls the stub now ignores (it will record SetTexCoord, SetDrawLayer, SetBlendMode, SetGradient,
   SetRotation, SetJustifyH/V, SetWordWrap, SetSpacing without changing behaviour), plus each frame's script names.
   Each state is dumped at a fixed clock (the stub's clock set to one start value, then advanced a fixed 2 s), so
   timers and OnUpdate fades land at the same point every run. The stub's clock does not move animation groups, so
   `WOW.FinishAnimations()` finishes one-shot animations before the dump; a looping group (the 5.4 s shimmer) is
   recorded by its settings and playing flag, and checked running in game (4). The stub ignores `SetLooping` today, so `FinishAnimations()` would stop the shimmer too: R2 makes it record the loop mode, and the golden test asserts the shimmer still plays after the one-shots finish; the 152 tests must stay green with that change. Numbers at 3 decimals.
   **Dispatch order** is tested by what happens, not by source text: the test wraps a frozen list of today's action
   functions (Render*, Apply*, Build*, Select*, Set*, Sync*, Show / Hide / Toggle / OpenQuest, the Snapshot and
   Details entry points, `Abandon.*`, `Input.*`) with recorders, fires each event that has more than one handler today, in one file or several (a split can put two of one
   file's handlers in two files; the test records every `ns.On` registration at load, the loops in Snapshot and Buttons included, so the list follows the code. Today: PLAYER_REGEN_DISABLED and _ENABLED, QUEST_REMOVED, QUEST_LOG_UPDATE, QUEST_WATCH_LIST_CHANGED,
   QUEST_TURNED_IN and PLAYER_LEVEL_UP, the last two with both handlers in Snapshot.lua until R4 moves the details code; UPDATE_BINDINGS has one handler and keeps its test_keys checks) from a fixed state (QUEST_REMOVED twice: once plain, once with an abandon pending for that quest, so the order of the Snapshot and Buttons handlers shows), and records the calls in order with
   `ns.combat`, `S.sel` and the popup's quest at each. A helper a refactor adds isn't in the frozen list, so it
   doesn't change the trace; a reordered handler does. Generated once from today's code; every later step must match
   both byte for byte. Its break entries: one colour token changed and one drawer texture sublevel changed (golden; break_check takes a list per suite); `ns.On` putting QUEST_TURNED_IN's second handler first, which swaps just that event's two handlers, the pair R4's split separates (dispatch; reversing every list could trip an unrelated combat assertion instead). Each break names the assertion it must trip: break_check counts it only when the add-on still loads and logs in and the failure is that assertion, so a load error can't pass for a caught break.
2. **Break check by text, not path.** `break_check.py` finds each break's text across the add-on's Lua files (must
   occur exactly once) instead of a named file, so moves don't touch it; text that a refactor rewrites (the turn-in
   `add(0, 4, ...` in RenderPage) is updated in that step.
3. **TOC and structure checks** find files by discovery, not fixed folders: today check_toc.py scans Core, Data, UI and check_lua.py's structure pass Core, Data, UI, tests, so files in App\ and Settings\ would be missed. From R2, check_toc covers every add-on Lua file (all `*.lua` outside `tools`, `tests`, `docs`), and check_lua's structure pass covers those plus `tests`, as today; its globals pass keeps reading the `.toc`'s list. check_lua's `--self-test` gains a malformed test file and check_toc's an add-on file under a new folder that the `.toc` doesn't list; both must fail.
4. **In-game pixel check and a look** (`tools\shotdiff.py`). The game's own screenshot (screenshot key or
   `/run Screenshot()`), read from `_forever_\Screenshots` (read only). Regions: `/cql check` prints the window's pixel bounds and the drawer tab's x, not the full extent of the art, so R2 measures it once with `/run` probes (each object's edges times its effective scale, on `CleanQuestLog._internal.F`, each probe under 255 characters): `F.shadow`, which reaches past the window; `F.drawer` (262 units wide) with `F.tab` and its seal `F.tab.seal` (the tab ends at 286), in both drawer states; and `F.popup`, shown. They are converted as `/cql check` converts the window's bounds; each region is the union of its rects, stored in `tools\shotdiff.json`, and shotdiff refuses a crop that doesn't contain them. The regions are
   the window joined with the open drawer (no inset; the outer 8 px ring, where JPEG blocks mix in the world
   behind, is reported apart), the window with the drawer closed, and the abandon popup at the top centre in a shot
   of its own. The shimmer is paused for every comparison shot with a `/run` probe (`CleanQuestLog._internal.F.xp.anim:Stop()`;
   no saved variable changes; it restarts on the next XP render), so the XP bar is compared whole. Noise floor from
   two shots of the old build; then the new build in the same state (log opened fresh after the reload or restart,
   same quest, cursor off the window, 2 s for animations). It prints changed-pixel counts and boxes. Then, as
   BUILD-NOTES §3 asks, one look at a zoom of the window after every code milestone, even when the diff passes; the shimmer's in-game check
   is a short screenshot burst with it running, as BUILD-NOTES records it (16 frames over its 5.4 s cycle), since one image shows one
   position: shotdiff checks the streak moves between frames.
5. **Rollback.** A snapshot before R1 and before each milestone after it (D1).

## 6. Migration milestones (one per session; the add-on works after each)
Each code milestone moves whole functions or blocks; inside a function only mechanical edits (`u(` to `U(`, local
names, `*Kit.` access, a token name for a literal of the same value). Before each move, `tools\locals.py` (R2) lists the file-locals the moved lines use from the rest of their file (Snapshot's details use `S`, `public` and `shown`; Logic's sections share only the head's library aliases and the `Logic` table); each becomes a copied library alias, a call through its owner on `ns`, or an area-kit entry, and check_lua's globals pass fails on any that is missed.
- **R1 Docs and light tools** (no add-on Lua change, nothing copied). AGENTS.md, CLAUDE.md, CLAUDE.local.md,
  docs\ (REPOMAP, areas for today's files, quirks, workflow, testing, decisions, STATUS), README, CHANGELOG,
  `.github\`, `.gitignore`, `.gitattributes`; tools\repomap.py; tools\prereview.py (lints that today's code fails
  run as warnings until their milestone); runtests quiet by default (`-v` for names). Move PLAN.md,
  PLAN-REVIEW-LOG.md, BUILD-BRIEF.md, BUILD-NOTES.md and tools\m1-side-by-side.png to `docs\history\` (D3).
  Vendor make_art's two outside inputs into `tools\art-src\` (the mock's `ico_elite.png`, the game's group icon,
  and CQT's `Media\Settings.tga`, the user's own; both already ship as TGAs in `Media\`) so `--check` works from that
  isolated copy; output stays byte-identical.
- **R2 Safety net** (no add-on Lua change). Stub recording (sublevels, the ignored visual calls); golden test and its 8 files; break_check by text (+ the
  golden breaks; 20/20); the frozen name list and `tools\names-added.txt`; `tools\locals.py`; check_toc and check_lua scans over every folder; shotdiff.py with its noise floor measured in game on
  the current build. In game: `/run Screenshot()` (or the key) and the shimmer probe tried once, the shadow, drawer, tab, seal and popup bounds measured in both drawer states, the baseline shots,
  `/cql check` (all moved to the in-game pass after R9: see "Unattended run" below).
- **R3 Foundations.** Core\State.lua, Settings\Settings.lua (+ setters, replacing the 4 files' writes), Core\Colors.lua,
  Core\Widgets.lua, Core\Rules.lua, Settings\Ideas.lua (IDEAS + IDEA_APPLY + switching + menu); the 7 `u()` copies
  become `local U = ns.U`; the token sweep. Core\Rules.lua (earlier in the `.toc`) creates `ns.Logic`, and in the same step Core\Logic.lua's first lines change from `local Logic = {}` / `ns.Logic = Logic` to `local Logic = ns.Logic`, so the helpers Rules.lua takes stay on the one table; every later file that takes a Logic section starts the same way, and the load-time name test proves none is lost. Removes UI\Art.lua; trims Core.lua, Toolbar.lua, Input.lua; Core.lua's ADDON_LOADED handler then calls `ns.LoadSettings()` (already exported) where it called the file-local, at the same point. Restart.
- **R4 Data and App.** Data\Details.lua, Data\ChainRules.lua, Data\Spoken.lua; App\Lifecycle, Keys, Boot, Check. Details.lua opens with `local S = ns.Snapshot` (Snapshot.lua loads first) and replaces the two file-locals its code used: `public`, which only forwards, by `ns.Public`, and `shown()` by `ns.Snapshot.Shown`, which Snapshot exports from its one definition (in names-added); the existing test_details case for data arriving with the window shut (test_details.lua:270: no SetSelectedQuest, the next opening reads) covers it, with a reward-read counter added if it lacks one.
  EnsureSelection and the selection restore go into UI\List.lua, the step reset and the drawer-want restore into
  UI\Drawer.lua (they move on with those files). Removes Core\Input.lua. Core\Logic.lua shrinks as each milestone moves its section out (on the shared table since R3). Restart.
- **R5 Frame, header, footer, popups, list.** UI\Frame\*, UI\Header\*, UI\Footer\* (+ XPRules), UI\Popups\*,
  UI\List\* (+ ListRules). Removes UI\Frame.lua, Toolbar.lua, XPBar.lua, Buttons.lua, List.lua. Restart.
- **R6 Page** (the one real refactor). RenderPage's inner functions become block functions over an explicit context,
  called in today's order; PageRules from Logic (the last of it); ReadAloud. Removes UI\Page.lua and Core\Logic.lua.
  Restart.
- **R7 Drawer.** UI\Drawer\*, SlimScroll shared with the page. Removes UI\Drawer.lua. Restart.
- **R8 Runtime items** (optional, D5): section 8's items 3 and 5 (D5; item 4 skipped), one item per step, each with its own full check run, golden diff
  and snapshot, so a regression points at one change. `/reload`.
- **R9 Finish.** Lints become errors; docs\areas.md final; Codex code inspection of the whole result (at most 2
  rounds). Then the one in-game pass (below), which needs a full restart: the game folder gets every new file and the
  new `.toc` at once.

**Unattended run** (the user's instruction, 9 Dec 2026: run R1 to R9 back to back with no questions). One session per
milestone, each started by the session that wrote this plan once the previous one's result checks out. Nothing is
copied to the game folder before the in-game pass, so the installed build stays today's code (compared file by file
with the repo before R1: identical). Each milestone proves itself offline (step 3), skips the in-game parts of steps
1, 4 and 5, and records in STATUS.md that its in-game check waits for the pass. The in-game pass after R9, run once
with the user present: the grants; R2's probes, noise floor, shimmer probe and "before" shots on the installed (old)
build; the copy (step 4, with the list of old files the new `.toc` no longer names); one full restart by the user;
then step 5 once for the whole result. A failure there is traced with the snapshots (`..\CQL-snapshots\before-RN\`).
A session that meets something only the user can decide stops and reports it rather than asking.

### Every code milestone, in order
1. `python tools\prereview.py --full` green; snapshot (D1); in game, shotdiff "before" of the installed build in the
   standard state (and drawer closed) plus `/cql check`.
2. Move; update the `.toc`; remove each retired file in the same change as its `.toc` entry (approved up front,
   D2: check_toc fails while it stays on disk); refresh REPOMAP and `docs\areas.md` rows for the moved area.
3. Offline: prereview `--full` (all 152 + golden frame tree and dispatch trace byte-identical, check_lua,
   check_toc, make_art, break 20/20).
4. Copy: `cmp` every file; copy new and changed; list old files the `.toc` no longer names (not loaded; deleted from
   the game folder only with the user's OK). Say: full restart (new files, a `.toc` change, new or changed TGAs) or `/reload` (changed Lua only).
5. In game, after the user restarts (I never start WoW): `lastError` nil; `/cql check` all pass; shotdiff within the
   noise floor for each region; the shimmer burst; one look at a zoom of the window; smoke: L, select by click and Up / Down, a zone fold, the drawer, search, the cog menu, the abandon
   popup (Cancel), Esc order. Combat items stay on the user's checklist.
6. `docs\STATUS.md`: what moved, checks run, what was and wasn't checked in game, the next milestone.

## 7. Agent-cost habits (go in docs\agents\workflow.md)
Read AGENTS.md (auto-loaded), then the area's row in `docs\areas.md`, then REPOMAP lines, then a slice. Never open
fixtures, `mock-boxes.json`, PNG/TGA, `docs\history\`, `break-log.txt`; the mock's index.html only by line ranges.
Tests `--quiet`; prereview prints failures only. Pixel checks by shotdiff numbers; one look at a zoom (scale 0.5) after
every code milestone, as BUILD-NOTES §3 asks, and another whenever shotdiff reports a change. A cheaper subagent for wide searches. One milestone per session, fresh context, the
handoff in STATUS.md (40 lines max). Keep AGENTS.md stable (prompt cache). Batch independent calls. Optional (D4):
deny reads of the big fixtures in `.claude\settings.json`.

## 8. Runtime efficiency (R8, optional; cheap and safe; one item per step, each proven by the golden test and the suites)
1. `RenderAll` calls `ApplyIdeas` (all three appliers, ~40 SetShown, gradients) on every model change; ideas change
   only through SetIdea / SetAllIdeas, which re-apply. Apply once at build and on show. **Not in R8:** it removes a
   call the R2 dispatch trace freezes, so it needs a new baseline; it is offered only after R9, as its own change
   with its own baseline, if you want it.
2. RenderPage builds 7 inner functions and block tables per render; R6's block functions drop the closures (done in R6; no R8 step).
3. `ApplyFrameIdeas` allocates two colour tables per call: constants.
4. The 0.1 s ticker calls `RenderButtons` 10 times a second: `SetActive` / `SetLabel` skip a widget whose state is
   unchanged.
5. The 1 s watchdog builds a signature string over every quest: reuse one parts table.

## 9. Risks
- A moved function meets a same-named local with another meaning in its new file (`D` is the details cache in Page,
  a layout table in Drawer): keep each file's aliases as today, grep the destination's locals before a move;
  check_lua catches a missing local, the golden and suites a wrong one.
- Creation order or dispatch order changes: the golden frame tree and the dispatch trace pin them; split builders
  keep their sequence.
- Load order: a file capturing `ns.X` before it exists errors at load; the offline harness loads the `.toc` the same
  way, so it fails first.
- RenderPage refactor (R6) can change layout subtly: it is the only non-move; golden plus pagefx, stack, turnin,
  spoken, details.
- Old files left in the game folder are not loaded; listed for the user each time.
- Test coupling: kept names; prereview fails if a name the tests use disappears.
- Taint: nothing secure changes place or timing (the arrow owner and bindings are built in today's order in Boot).

## 10. Decisions for the user
Taken 9 Dec 2026. The user asked for R1 to R9 to run without questions, so the safe option was chosen for each.
- D1 Rollback: (b), without the `git add` baseline: no git command writes, and there are still no commits. Before R1
  and before each later milestone the whole add-on folder is copied to `..\CQL-snapshots\before-RN\` (outside
  AddOns and outside the repo); diff and restore against that copy. `before-R1` was taken 9 Dec 2026 and matched the
  folder exactly.
- D2 Deletes: approved. Each retired repo file is removed in the same change as its `.toc` entry (listed in each
  report; the snapshot keeps a copy). Stale copies in the game folder are removed only when the user says.
- D3 Archive: yes. PLAN.md, PLAN-REVIEW-LOG.md, BUILD-BRIEF.md, BUILD-NOTES.md and the M1 side-by-side PNG move (not
  deleted) into `docs\history\` in R1.
- D4 Token guard: no. No read-deny rules are added.
- D5 Runtime: items 3 and 5 only, the two with no visible effect. Item 4 is skipped (a skipped widget update could
  leave a stale label or state on screen). Item 1 stays a separate question after R9.

## 11. Review history
### Round 1 (9 Dec 2026): "Verdict: Go with changes"
1. Handler fingerprints change when a callback delegates to a moved helper; test observable dispatch order; dump at a
   fixed clock (5.4 s shimmer). **Accepted** (5.1): a dispatch trace over a frozen list of action functions replaces
   the fingerprints; states dumped at a fixed clock.
2. Restore the look after every code milestone; the inset drops the frame edges, the crop misses the drawer and the
   popup, the XP mask hides labels and fills. **Accepted** (5.4, step 5): no inset (edge ring reported apart),
   window joined with the drawer, drawer closed, the popup's own shot; shimmer paused by a `/run` probe instead of a
   mask; one look per code milestone.
3. Name owners and route writes before the lint (`S.sel` by Input and List, `S.step` by List and Drawer);
   `Logic.MaxOffset` and `Logic.FirstPlace` had no destination. **Accepted** (3): an owner table with each routing;
   Logic moves by whole sections (line ranges), and a frozen name list checks nothing is lost.
4. check_toc fails while retired files stay on disk; snapshot before R1; deletion approved first. **Accepted** (D1,
   D2, step 2): snapshot before R1; deletes approved up front and done with the `.toc` edit.
5. CI needs lupa in the syntax job; the art check reads sibling projects; keep the runtime items apart.
   **Accepted** (4, R1, R8): both jobs install lupa, numpy, Pillow; the two outside art inputs vendored; CI checked
   from a clean clone; runtime items are their own milestone, one item per step, before the final Codex inspection.

### Round 2, first attempt (9 Dec 2026): no verdict
Codex stopped at its usage limit before it gave a verdict (the limit was then reset). While waiting, every `ns.S`
writer was checked against the owner table, and one was missing: OpenQuest's `S.qShut[q.zone] = nil`
(Input.lua:245). **Fixed** (3, owner table): routed through `ns.RevealZone` in Selection, which also holds the
saved-zone branch.

### Round 2 (9 Dec 2026): "Verdict: Go with changes"
1. R3 moves Logic's helpers into Rules.lua, but the surviving Logic.lua creates a fresh `ns.Logic`; the plan changed
   that initializer only in R4. **Accepted** (R3): Logic.lua switches to `local Logic = ns.Logic` in R3, in the same
   step as Rules.lua; a load-time test checks every frozen `Logic.*` name.
2. Exact equality with the frozen name set rejects planned additions; who writes `cdb.closed` when ListRules gets it
   by reference; check_lua's structure scan misses App and Settings. **Accepted** (3, 4, 5.3): no frozen name may be
   lost and new names come from `tools\names-added.txt`; `cdb.closed` is owned by UI\List (Settings only creates
   it), ListRules' mutators may be called only from UI\List, and `ns.OpenZoneForGood` is dropped; check_lua and
   check_toc scan every folder, with a self-test file under a new folder.
3. The stub drops `CreateTexture`'s sublevel (the drawer orders textures by it); `WOW.Advance` doesn't move
   animation groups; section 7 said to look only when the diff reports a change. **Accepted** (5.1, 5.4, 7):
   sublevels and `SetDrawLayer` recorded, with a sublevel break; `WOW.FinishAnimations()` before each dump, looping
   groups recorded by their settings, and the shimmer checked running in the look; section 7 now says one look per
   code milestone.
4. `/cql check` gives the window's bounds and the drawer tab's x, not the popup's or the open drawer's.
   **Accepted** (5.4, R2): a `/run` probe measures both in R2; the rects live in `tools\shotdiff.json`, and shotdiff
   refuses a crop that misses them.
5. Taking `ApplyIdeas` out of `RenderAll` changes the call sequence R2 freezes. **Accepted** (8, R8, D5): moved out
   of R8; offered only after R9, as its own change with its own baseline.

### Round 3 (9 Dec 2026): "Verdict: Go with changes"
1. The load-time name test would fail on today's code: `Logic.BAR_W` and `Logic.CHAIN_LIMIT` are numbers,
   `Logic.TYPE_ICON` and `Logic.FACTION_MASK` tables; `ns.U` already exists. **Accepted** (3): each frozen name must
   keep its R2 Lua type; `ns.U` is in the baseline, not in names-added.
2. Swapping `.toc` entries can break loading, and break_check takes any failure. **Accepted** (5.1): the dispatch
   break reverses `ns.On`'s order instead; each break names the assertion it must trip, and the add-on must still
   load and log in; QUEST_REMOVED also fires with an abandon pending.
3. The crops miss the tab (it ends at 286, the drawer at 262), its seal and the window shadow; one image can't show
   the shimmer moving. **Accepted** (5.4, R2, step 5): those objects measured in both drawer states; the shimmer's
   check is the 16-frame burst, read by shotdiff.
4. With no commits, `git add -A` can't give a clone for the clean-checkout check. **Accepted** (4, R1): the check
   runs on an isolated copy of the files git would track, for either D1 choice.
5. Keep `tests` in check_lua's structure scan. **Accepted** (5.3): discovery keeps `tests`; the self-tests use a
   malformed test file and an unlisted add-on file in a new folder.

### Round 4 (9 Dec 2026): "Verdict: Go with changes"
1. After R1's moves, `git ls-files -co` still lists the old staged paths, so the isolated copy would fail.
   **Accepted** (4, R1): the list is filtered to files that exist, and R1 checks the copy holds the archived files
   and both art inputs.
2. `D.Reread` calls Snapshot's file-local `shown()` and the reward reader its `public()`; a wholesale move loses
   both. **Accepted** (R4, 6): Details uses `ns.Public` and `ns.Snapshot.Shown` (one definition), with a test that
   data arriving after the window closes changes no selection; before every move `tools\locals.py` lists the
   file-locals the moved lines use (Logic's sections share only library aliases).
3. The stub ignores `SetLooping`, so `FinishAnimations()` would stop the shimmer; 92069 has no rewards under
   `T.MockLog()`. **Accepted** (5.1): the loop mode is recorded and the shimmer asserted still playing; 92069 is
   seeded as test_details.lua seeds it.
4. The successor docs must keep the restart rule for changed TGAs. **Accepted** (1, 4, step 4): the rule is quoted
   from BUILD-NOTES §3 everywhere: `/reload` for changed Lua; a full restart for new files, `.toc` changes and new or
   changed TGAs.

Between rounds 4 and 5: a map of every `ns.On` registration, the loop ones included, showed QUEST_TURNED_IN and
PLAYER_LEVEL_UP have both handlers in Snapshot.lua (one moves to Details.lua in R4). The dispatch test now covers
every event with more than one handler, in one file or several, from the registrations it records at load (5.1).

### Round 5 (9 Dec 2026): "Verdict: Go with changes" (round limit reached)
1. Core.lua's ADDON_LOADED handler calls the file-local `LoadSettings()`, which R3 moves. **Accepted** (R3): it
   calls `ns.LoadSettings()` at the same point.
2. A load-time type check passes for `ns.M` and `ns.lastError` even if the code filling them goes. **Accepted** (3):
   `ns.M` checked after the window is shown, `ns.lastError` after a forced `WithSelected` failure.
3. UPDATE_BINDINGS has one handler; reversing every list can trip an unrelated combat assertion. **Accepted** (5.1):
   UPDATE_BINDINGS keeps its test_keys checks; the dispatch break swaps just QUEST_TURNED_IN's two handlers.
4. test_details.lua:270 already covers data arriving with the window shut. **Accepted** (R4): reused, with a
   reward-read counter if needed.

Five rounds, each "Go with changes", every finding accepted; the findings narrowed each round, from the safety net's
design to single test cases. Codex never gave a plain "Go", so whether to start R1 is the user's decision.

The user gave the go-ahead on 9 Dec 2026 and asked for R1 to R9 to run unattended (section 6, "Unattended run";
decisions in section 10).
