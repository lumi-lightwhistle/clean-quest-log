# Testing

Four layers: the offline suites (rules and frames on a stand-in API), the static checks, the break check (each suite
shown to fail with its rule broken), and the game. `python tools/prereview.py` runs the first three (`--full` adds
the break check).

## Which change needs which check
| Change | Offline | In game |
|---|---|---|
| A pure rule (`ListRules`; `XPRules`: `Logic.XPBar`, `XPTip5`; `UI/Drawer/*Rules`; `Data/ChainRules`) | its suite (list, xp, tray, overview, maprules, chain), a test that fails first | a look |
| Page stacking (`ns.RenderPage`'s loop, the `K.Add` margins) | pagefx, turnin, golden (stack covers only `Logic.Stack`) | a page with goals and rewards |
| A box or size (`Core/Layout.lua`, `Layout/`, `Widths.lua`, `Type.lua`) | layout, widths, height, the area's suite | a zoom; `/cql check` |
| A colour, a texture or art | `make_art.py --check`; `media_usage.py` | a look; new TGAs: `AGENTS.md` step 4 |
| Events, live updates, details (`Data/Snapshot.lua`, `Details.lua`) | live, details, snapshot, dispatch | an objective ticking up |
| Keys, Esc, OpenQuest, show / hide (`App/Keys.lua`, `Lifecycle.lua`) | keys, select | L, Esc order, arrows |
| Tracker clicks (`App/Redirect.lua`) | redirect | a tracker click opens this window |
| The abandon popup, the buttons (`UI/Popups/Abandon.lua`, `UI/Footer/Buttons.lua`) | abandon | open the popup, Cancel |
| Widths, height, lock, corner (`UI/Frame/Resize.lua`, `Corner.lua`) | widths, height | unlock, drag a seam and the corner |
| The chain pane, the selection panel, its tabs (`UI/Drawer/`) | chainrows, tray, overview, drawer | a chain: rows, a pick, the tabs |
| The zone map (`UI/Drawer/Map/`, `Panel/Places.lua`, `Data/QuestiePlaces.lua`) | maprules, map, golden | places, a dungeon, none |
| An idea switch | ideas, plus the area's suite | the cog menu: that idea off and on |
| More work per frame or per event | `profile.py --check` | no stutter with the window open |
| A new file or a `.toc` change | check_toc, check_lua, every suite | `AGENTS.md` step 4 |
| Tools or docs only | prereview | nothing |

Anything touching combat (bindings, protected calls, the selected quest) goes on the user's list: there is no safe
way to start combat from here.

## Offline suites (`tests/`)
`python tools/runtests.py [suite ...]` runs each test in a fresh Lua 5.1 state (lupa): `tests/wow.lua`, then
`tests/harness.lua`, the suite and the test. Quiet by default; `-v` lists every passing test; `-j N` runs N suites at
once (default up to 8). Today 29 suites, 318 tests. Each suite's tests: `docs/map/tests-*.md`.

Harness (`tests/harness.lua`): `T.test(name, fn)`; `T.Load(opts)` loads the `.toc`'s files, then fires ADDON_LOADED
and PLAYER_LOGIN (`opts.noLogin`, `opts.db` / `opts.cdb`, `opts.ns`); `T.MockLog(filter)` the mock's quests;
`T.FakeQuestie(opts)` a Questie over the chain fixture (`opts.api` = "both" / "public" / "internal",
`opts.contract`, `opts.minContract`, `opts.zones`, `opts.items`; `T.reads` counts reads per path); `T.ok`, `T.eq`,
`T.near`, `T.same`, `T.raises`, `T.fail`.

The stub (`tests/wow.lua`) is a stand-in, not an emulator. Frames keep what the tests read; other methods remember
their last arguments (`f._calls`). It models the clock and timers (`WOW.Advance`, `RunTimers`, `NextFrame`,
`FinishAnimations`), combat and bindings (`WOW.EnterCombat` / `LeaveCombat`, `PressKey`, `PressEscape`), the quest
log (`WOW.SetLog`, `Collapse`, `RemoveQuest`), item loads (`WOW.LoadItem`), the game's abandon popup and the map
(`WOW.mapArt`, `explored`, `playerMap`). It doesn't render (`docs/agents/quirks.md`).

Fixtures (`tests/fixtures/`, generated, don't open): `boxes.lua` (`tools/boxes_fixture.py`), `chains.lua`
(`tools/make_chain_fixtures.py`), `mockdata.lua` (the mock's quests).

| Suite | Covers |
|---|---|
| golden | 10 states' frame trees byte for byte; names keep types; `docs/probes.md`'s probes run |
| dispatch | each event with several handlers: its action calls in order (`tests/golden/dispatch.trace`) |
| abandon | the popup: its own quest, Accept rechecks, toast, items, combat, the game's popup |
| chain | the mock's chain rows, default step, total XP, factions, both Questie paths |
| chainrows | the chain pane's rows, beads and rail, the pick and its reset, scroll |
| check | `/cql check` and `/cql check <questID>` offline, in pixels |
| details | text and rewards cached only when confirmed and named; combat |
| drawer | the wider window, seams, want / sync, `ns.PaneCan`, levels and input, the Map tab |
| height | the window's height, the row pool, the corner grip |
| ideas | the 14 switches, the cog menu, live switching, every off state |
| keys | the L key, bindings across combat, Esc order, arrows |
| layout | `Core/Layout.lua` and the built window against the mock's boxes |
| list | search, All, counts, empty and no-match rows, closed zones, Ready |
| live | the 0.5 s follow-up, 1 s watchdog, a quest turning ready on its page |
| map | the zone map: art, pins, "+N", picks, the strip, dungeons, the arrow, the page's turn-in link |
| mapmode | Map mode: switch, map, grip, cog, max, dock |
| mapchain | Map mode's chain: drawers, button, tabs |
| maprules | the map's pure rules: goals to objectives, zones, areas, view, edge, groups |
| overview | the chain panel's tabs (Overview, Route, Rewards, XP & rep), their rules |
| pagefx | ink rules and the drop cap against the mock |
| redirect | tracker requests open this window, shut the game's; combat, gamepad, map |
| select | Up / Down, reveal, clicks, the wheel, OpenQuest, the tabs, the fold button |
| snapshot | grouping, ready, counts, ready XP, tags, goals, the membership report |
| spoken | Read aloud: the button, binding, tooltip, toast, failures |
| stack | `Logic.Stack` (margin collapsing) in the four measured states |
| theme | the frame and the XP bar: its section, crest, marks, hit areas, level-up; the ring, the headers |
| tray | the selection panel: states, rewards, items, "or", growth, no chain |
| turnin | the "Turn in" line from Questie, its gaps, Questie missing |
| widths | the pane widths, the lock, the drags, snaps and limits |
| xp | `Logic.XPBar`, `XPTip5`, centre text, motion, `RoundPath`, `Stripe` |

**The golden files.** `golden` builds 10 states (the mock's quests, the abandon popup, every idea off, a search with
no match, the pane shut, the panel on a chain and on a picked step) at a fixed clock and writes every object the stub
holds, one line each (`tests/golden/*.txt`). `python tools/golden.py [name ...]` prints every difference; `--update`
rewrites the files, only for a deliberate new baseline (say so in `docs/STATUS.md`), never to make a step pass.
Names: `tools/names-frozen.txt` (never edited); new `ns.*` / `Logic.*` names go in `tools/names-added.txt`, names
removed with their feature in `tools/names-removed.txt`.

## Static checks
- `check_lua.py` (structure and a scope-aware globals check), `check_toc.py` (the `.toc` against the Lua files on
  disk); both have `--self-test`.
- `make_art.py --check`: every texture regenerates byte for byte. `media_usage.py`: textures no code loads.
- `repomap.py --check`: `docs/REPOMAP.md` and `docs/map/*.md` are current (prereview rewrites them).
- `locals.py FILE FIRST-LAST`: the file-locals those lines use from the rest of their file (before a move).
- `shotdiff.py --self-test`: the pixel check's rules on synthetic images.
- prereview's lints (all errors): header comments and section banners; files over 400 lines; shared fields written
  only by their owner (`Core/State.lua`'s header); each `F` key and `ns.X` defined in one file; frozen names kept;
  ToggleZone / ToggleAll only from the list; kits only in their folder; no `u(<number>)` or literal colour outside
  Layout / Colors; every break text found once; every name the tests use defined; doc sizes (`areas.md` 8 KB, this
  file 10 KB) and 200-character lines.

## Perf budget
`python tools/profile.py` replays a 34-action session on the stub (`tests/profile.lua`) and counts each action's
widget calls, API calls, garbage and time. `--check` fails when an action's widget or API calls pass
`tests/perf-budget.json` by more than 5 % (and 2 calls); prereview and CI run it. `--write-budget` rewrites the
budget, only when a change earns it (say so in `docs/STATUS.md`). `--mode sample` shows where time goes;
`--sites TEXT` who makes an action's calls. The stub isn't the game: compare runs. `ns.Place`, `ns.Anchor`,
`K.PlaceText` skip repeats; in tests `ns.Checks` errors on a stale skip.

## Break check
`python tools/break_check.py [suite ...]` copies the add-on to a temporary folder, makes each suite's text change
(`BREAKS`), runs the suite there and expects it to fail on the named assertion; one line per suite goes to
`tests/break-log.txt` (don't open it). A break's text must occur exactly once in the add-on's Lua (no file named, so
a move doesn't touch it), and the broken add-on must still load. A new suite needs an entry (`old`, `new`, `rule`,
`expect`, or a list of them) and must be shown failing once; `--show` prints each failing test's error. Today 29
suites, 30 breaks (golden has two).

## In game
- `/cql check` prints the box checks (the window and its anchors in pixels) and ends "check: all pass";
  `/cql check <questID>` prints the membership report. `/run print(CleanQuestLog._internal.lastError)` prints nil.
- A smoke pass (after `python tools/sync_game.py --verify`): `lastError` nil; `/cql check` all pass; a zoom of the
  window; L, select by click and Up / Down, a zone fold, the chain pane and its tabs, search, the cog menu, the
  abandon popup (Cancel), Esc order. Combat stays on the user's list.
- The `/run` probes and the pixel check: `docs/probes.md`. Each area's check: `docs/areas.md`. Past
  builds' checklists: `docs/history/ingame-checklists.md`.
