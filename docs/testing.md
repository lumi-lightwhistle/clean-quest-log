# Testing

Four layers: the offline suites (on a stand-in API), the static checks, the break check, the game. `python tools/prereview.py` runs the first two; `--full` adds the third.

## Which change needs which check
| Change | Offline | In game |
|---|---|---|
| A pure rule (an area's `*Rules.lua`) | its suite (list, xp, chainpanel, maprules, chain), a test that fails first | a look |
| `PageGoals`, `PageSlots`, `PageRewards*` | questpage, looks | goals; a choice |
| Page stacking (`ns.RenderPage`'s loop, the `K.Add` margins) | pagefx, turnin, golden (stack covers only `Logic.Stack`) | a page with goals and rewards |
| A box or size (`Core/Layout.lua`, `Layout/`, `Widths.lua`, `Type.lua`) | layout, mapmode, the area's suite | a zoom; `/cql check` |
| A colour, a texture or art | `make_art.py --check`; `media_usage.py` | a look; new TGAs: `AGENTS.md` step 4 |
| Events, live updates, details (`Data/Snapshot*.lua`, `Details.lua`) | live, details, snapshot, dispatch | an objective ticking up |
| Keys, Esc, OpenQuest, show / hide, login (`App/Keys.lua`, `Lifecycle.lua`, `Boot.lua`) | keys, select, window, boot, errors | L, Esc order, arrows |
| The game's log redirected (`App/Redirect.lua`) | redirect | a tracker click, "!", M |
| Abandon, Track, Share (`Popups/Abandon.lua`, `Footer/Buttons.lua`, `Data/QuestActions.lua`) | abandon | popup, Cancel |
| Map mode: dock, lock, chain, marks, light, Swap (`UI/Frame/Map*.lua`, `Mode.lua`, `Lock.lua`, `Swap*.lua`) | mapmode, path, mapchain, marks, light, rings, swap*, listhide | the docked map, Back's bar |
| The chain's header, panel, a step (`UI/Drawer/`, `PageChain`, `PageStep`) | chain*, mapchain | a chain: a step, Rewards |
| The quest's places (`UI/Drawer/Map/`, `MapPlace.lua`, `Data/QuestiePlaces.lua`) | maprules, places | places, a dungeon, none |
| A setting or an idea | options, ideas, cover (a new one: `tools/make_cover.py`), the area's suite | the settings window: that switch off and on |
| More work per frame or per event | `profile.py --check` | no stutter with the window open |
| A new file or a `.toc` change | check_toc, check_lua, every suite | `AGENTS.md` step 4 |
| Tools or docs only | prereview | nothing |

Combat (bindings, protected calls, the selected quest) is the user's to check: it can't be started here.

## Offline suites (`tests/`)
`python tools/runtests.py [suite ...]` runs each test in a fresh Lua 5.1 state (lupa): `tests/wow.lua`,
`tests/harness.lua`, the suite, the test. `-v` lists the passes.

Harness (`tests/harness.lua`): `T.test(name, fn)`; `T.Load(opts)` loads the `.toc`'s files (at the mock's sizes),
then fires ADDON_LOADED and PLAYER_LOGIN (`opts.noLogin`, `opts.db` / `opts.cdb`, `opts.ns`); the fakes (`T.MockLog`,
`T.FakeQuestie`, `T.FakeMap`, ...) and asserts: its block in the tests map. A kept error fails a test (unless `T.ExpectErrors()`).

The stub (`tests/wow.lua`): frames keep what the tests read; other methods remember
their last arguments (`f._calls`). It models the clock and timers (`WOW.Advance`, `RunTimers`, `NextFrame`,
`FinishAnimations`), combat and bindings (`WOW.EnterCombat` / `LeaveCombat`, `PressKey`, `PressEscape`), the quest
log (`WOW.SetLog`, `Collapse`, `RemoveQuest`), item loads (`WOW.LoadItem`), the game's abandon popup and the map
(`WOW.mapArt`, `playerMap`). It doesn't render (`docs/agents/quirks.md`).

Fixtures (`tests/fixtures/`, generated, don't open): `boxes.lua`, `chains.lua`
(`tools/make_chain_fixtures.py`), `mockdata.lua`.

| Suite | Covers |
|---|---|
| golden | 10 states' frame trees byte for byte; names keep types; `docs/probes.md`'s probes run |
| dispatch | each event with several handlers: its action calls in order (`tests/golden/dispatch.trace`) |
| abandon | the popup: its own quest, Accept rechecks, toast, items, combat, the game's popup |
| chain | the mock's chain rows, default step, total XP, factions, both Questie paths |
| chainrows | the chain's places, rows, line, pick, scroll |
| chainfold | its finished steps folded |
| chainpanel | the chain's Rewards view and foot, their rules |
| chainpage | the page's chain header, a chain step on the page |
| check | `/cql check` and `/cql check <questID>` offline, in pixels |
| questpage | level line, goals, a turn-in's note, slots |
| details | text and rewards cached only when confirmed and named; combat |
| ideas | each idea's switch, live switching, every off state |
| focus | quest icon, tick box: clicks, watch limit (else 25), a held watch, menu |
| gate | the model rebuilt only on a change; XP alone moves the bar; no item redraws while hidden |
| lean | a show's skips (model, XP bar, chain rows), each against a full draw |
| keys | the L key, bindings across combat, Esc order, arrows |
| layout | `Core/Layout.lua`'s boxes after login against the mock's (Map mode's moves: mapmode) |
| list, sort, here, heremap | search, All, counts, empty, no-match, closed zones, Ready; sort; zone first |
| colours, textures, headplace | looks, textures; dungeon headings |
| looks | old saves; rewards pinned or not |
| live | the 0.5 s follow-up, the 5 s watchdog, a quest turning ready on its page |
| mapmode, combatclose | boxes, window, note, side, max, saved, dock, combat, lock |
| path | the path over the map |
| marks | the docked map: whose marks, no doubling, zone; a map click opens its quest |
| light, rings | the map highlight |
| mapchain | Map mode's chain: drawers, button, tabs, the gate |
| mapchoice | the map-icons question: who is asked, a pick's three writes, other characters, Choose again |
| places | the quest's place: Questie's paths and order, dropped picks, the turn-in line |
| maprules | the quest's places, pure: goals to objectives, zones; which quest a map click opens |
| options | the settings window: pages, rows save and redraw, greyed rows, Reset, Esc, the light |
| pagefx | ink rules, drop cap |
| redirect | each way into the game's log opens this window, map docked, panel parked |
| select | Up / Down, reveal, clicks, the wheel, OpenQuest, the tabs, the fold button |
| snapshot | grouping, ready, counts, ready XP, tags, goals, the membership report |
| spoken | Read aloud: the button, binding, tooltip, toast, failures |
| stack | `Logic.Stack` (margin collapsing) in the four measured states |
| swap, swapmotion | Swap: setting, views, Back, Esc, right-click + hint, picks, chain; motion, press |
| listhide | the list hidden: arrow, width, kept, a quest's return |
| theme | the frame, the XP bar (parts, hit areas, level-up, tooltip), the ring, the headers |
| turnin | the "Turn in" line from Questie, its gaps, Questie missing |
| xp | `Logic.XPBar`, `XPJoin`, `XPTip5`, its text |
| window | the title's X, the lock, a drag and its saved place, the toast, the warm-up |
| boot, errors | login with odd saves (position, held map CVars, dead keys), a failing build; errors contained |
| cover | every pair of settings' values in a few sessions (`tools/make_cover.py`), `/cql check` in each |
| random | 5 seeded runs of 60 steps: the shown quest logged, the map docked only then |

**The golden files.** `golden` builds 10 states (`tests/test_golden.lua`) at a fixed clock and writes every object
the stub holds, one line each (`tests/golden/*.txt`). `python tools/golden.py [name ...]` prints every difference;
`--remap` by object, read before `--update` (only a deliberate new baseline, said in `docs/STATUS.md`; never to make
a step pass); `--stored [REV]`: the stored files, by object.
Names: `tools/names-frozen.txt` (never edited); a frozen name removed with its feature, with the user's yes, goes in
`tools/names-removed.txt`.

## Static checks
- `check_lua.py`, `check_toc.py`, `make_art.py --check`, `make_cover.py --check`, `repomap.py --check` (prereview
  rewrites a stale map and checks it again), each tool's `--self-test` (`docs/agents/workflow.md`).
- prereview's lints (all errors; `tools/prereview.py`): headers and banners; 400 lines a file; shared fields written
  by their owner (`Core/State.lua`); one definition per `F` key and `ns.X`; frozen names; kits in their folder; sizes
  and colours only in Layout / Colors; break texts found once; test names defined; doc sizes and line lengths; a row per suite;
  no unused art, saved keys or `ns` functions (reasoned allowlists).

## Perf budget
`python tools/profile.py` replays 43 stub actions, then 9 with the map docked (`tests/profile.lua`), and counts
widget calls, API calls, garbage and time. `--check` fails when an action's widget or API calls pass
`tests/perf-budget.json` by more than 5 % (and 2 calls); prereview and CI run it. `--write-budget` only lowers
it; a rise takes `--raise "ACTION" --reason "TEXT"` (and a STATUS line). `--mode sample` shows where time goes;
`--sites TEXT` who makes an action's calls. The stub isn't the game: compare runs. `ns.Place`, `ns.Anchor`,
`K.PlaceText` skip repeats; in tests `ns.Checks` errors on a stale skip.

## Break check
`python tools/break_check.py [suite ...]` makes each suite's text change (`BREAKS`) in memory, runs the
suites in parallel, expecting a failure on the named assertion; one line per suite goes to
`tests/break-log.txt` (don't open it). A break's text occurs once in the add-on's Lua; the broken add-on must
still load. A new suite needs an entry (`old`, `new`, `rule`, `expect`, or a list of them) and must be
shown failing once; `--show` prints each failing test's error.

## In game
- `/cql check` prints the box checks (the window and its anchors in pixels) and ends "check: all pass";
  `/cql check <questID>` prints the membership report.
- A smoke pass (after `python tools/sync_game.py --verify`): `/cql check` all pass, "errors: none"; a zoom of the
  window; L, select by click and Up / Down, a zone fold, the chain, a step, search, the settings window, the
  abandon popup (Cancel), Esc.
- The `/run` probes and the pixel check: `docs/probes.md`. Each area's check: `docs/areas.md`. Past
  checklists: `docs/history/ingame-checklists.md`.
