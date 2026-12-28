# Testing

Three layers: the offline suites (a stand-in API) with the mistakes they must notice, static checks, the game.
`python tools/prereview.py` runs the first two.

## Which change needs which
| Change | Offline | In game |
|---|---|---|
| A pure rule (an area's `*Rules.lua`) | its suite (list, xp, chainpanel, maprules, chain), a test that fails first | a look |
| `PageGoals`, `PageSlots`, `PageRewards*` | questpage, looks | goals; a choice |
| Page stacking (`ns.RenderPage`'s loop, the `K.Add` margins) | pagefx, turnin, golden (stack covers only `Logic.Stack`) | a page with goals and rewards |
| A box or size (`Core/Layout.lua`, `Layout/`, `Type.lua`) | layout, mapmode, the area's suite | a zoom; `/cql check` |
| A colour, a texture or art | `make_art.py --check`; `media_usage.py` | a look; new pictures: `AGENTS.md` step 4 |
| Events, live updates, details (`Data/Snapshot*.lua`, `Details.lua`) | live, details, snapshot, dispatch | an objective ticking up |
| What a quest gives (`Data/QuestGives.lua`, its list, `QuestData.lua`) | gives, chainpanel, details | `/cql check <id>` of one on disk |
| Keys, Esc, OpenQuest, show / hide, login (`App/Keys.lua`, `Lifecycle.lua`, `Boot.lua`) | keys, select, window, boot, errors | L, Esc order, arrows |
| The game's log redirected (`App/Redirect.lua`) | redirect | a tracker click, "!", M |
| Abandon, Track, Share (`Popups/Abandon.lua`, `Footer/Buttons.lua`, `Data/QuestActions.lua`) | abandon | popup, Cancel; abandon one: chat |
| Map mode: dock, lock, chain, marks, light, Swap (`UI/Map/Map*.lua`, `Mode.lua`, `Lock.lua`, `Swap*.lua`) | mapmode, path, mapchain, marks, light, rings, swap*, listhide | the docked map, Back's bar |
| The chain's header, panel, a step (`UI/Drawer/`, `PageChain`, `PageStep`) | chain*, mapchain | a step, Rewards |
| A place that names a quest | chatlink | shift-click it, chat open and shut |
| The quest's places (`UI/Map/`, `MapPlace.lua`, `Data/QuestiePlaces.lua`) | maprules, places | places, a dungeon, none |
| A button, a menu line, what a controller's key does (`UI/Pad/`) | pad | with a controller: come to it, press it |
| A setting | rows, options*, page*, cover, the area's suite | point at it, pick it, on the log |
| More work per frame or event | `profile.py --check` | no stutter |
| A new file, a `.toc` change | check_toc, check_lua, every suite | `AGENTS.md` step 4 |
| Tools or docs only | prereview | nothing |

Combat (bindings, protected calls, the selected quest) is the user's to check.

## Offline suites (`tests/`)
`python tools/runtests.py [suite ...]` runs each test in a fresh Lua 5.1 state (lupa): `tests/wow.lua`,
`tests/harness.lua`, the suite, the test; then each mistake (below). `python tools/repomap.py` lists the suites, and with a
suite's name what it covers and its tests with their lines.

Harness (`tests/harness.lua`): `T.test(name, fn)`; `T.Load(opts)` loads the `.toc`'s files (at the mock's sizes),
then fires ADDON_LOADED and PLAYER_LOGIN (`opts.noLogin`, `opts.db` / `opts.cdb`, `opts.ns`); the fakes (`T.MockLog`,
`T.FakeQuestie`, `T.FakeMap`, ...) and asserts: `python tools/repomap.py harness`. A kept error fails a test (unless `T.ExpectErrors()`).

The stub (`tests/wow.lua`): it opens its map as the game does, tells a frame's coming and going late when another's set it off
(`docs/agents/quirks/drawing.md`), and says no to art and names the game hasn't got; frames keep what the tests read; other methods remember
their last arguments (`f._calls`). It models the clock and timers (`WOW.Advance`, `RunTimers`, `NextFrame`,
`FinishAnimations`), combat and bindings (`WOW.EnterCombat` / `LeaveCombat`, `PressKey`, `PressEscape`), the quest
log (`WOW.SetLog`, `Collapse`, `RemoveQuest`), item loads (`WOW.LoadItem`), the game's abandon popup and the map
(`WOW.mapArt`, `playerMap`). It doesn't render (`docs/agents/quirks/drawing.md`).

Fixtures (`tests/fixtures/`, generated, don't open): `boxes.lua`, `chains.lua`
(`tools/make_chain_fixtures.py`), `mockdata.lua`.

### A test
- It is for a rule that could break: what a user would see or lose, a decision in `docs/decisions/`, a bug that was real.
  Not for how the code is made, and not for a claim another test already checks: add a line to that one.
- Many cases of one rule are one test with a table, not one test each.
- **Its mistake.** Under the test, name the rule and break it: a line `T.catches("text of the add-on", "the same, wrong")`.
  Every run makes that change in memory and runs that one test again: it must fail, on a check of its own (not a
  `fixture:` one), and the add-on must still load. The text is found exactly once in the add-on's Lua: take the few
  characters the rule rests on, so that a change nearby doesn't touch it. When a change of yours moves the text, the run
  says so and shows the nearest line. A new suite needs at least one; a new test for a rule gets its own.
- `-v` lists the passes and what each mistake tripped.

**Lines no test would miss.** `python tools/unmissed.py`, once a change has its tests, takes out each line it touched in turn (or
`FILE:FIRST-LAST`), makes each condition always true and always false, and runs the tests that run it: what none notices is listed.
Each is a question: a rule without its test (write it), code nothing needs (out with it), or a guard, or something only the eye would
miss (leave it). It fails nothing, and no test is written only to quieten it. Seconds for a small change, minutes for a file.

**The random walks.** `random` takes some hundred of a user's steps, `dockwalk` some thousand round the docked map, in fights and out
of them; after each step the rules in its header must hold. The suites take a few walks each. After a change of the docked map take
many more: `python tools/walks.py dockwalk 300` (seven seconds). One gone wrong names its seed and its last steps; the fix goes where the
cause is, and what it broke gets its own test. `--plant "OLD" "NEW"` finds the walk that notices a new mistake.

**The golden files.** `golden` builds 9 states (`tests/test_golden.lua`) at a fixed clock and writes every object the stub
holds, one line each (`tests/golden/*.txt`): the first state whole, each other as what differs from it. A part goes by its
key in `ns.F` or by its parent's name, its kind and its place there (`F.cog/Texture2`), so a new part is one new line.
`python tools/golden.py [name ...]` prints every difference; `--update` writes a deliberate new baseline (said in
`docs/STATUS.md`; never to make a step pass), and `git diff tests/golden` then shows what the change did.
Names: `tools/names-frozen.txt` (never edited); one removed with the user's yes goes in
`tools/names-removed.txt`.

## Static checks
- `check_lua.py`, `check_toc.py`, `make_art.py --check`, each tool's `--self-test` (`docs/agents/workflow.md`).
- prereview's lints (all errors; `tools/prereview.py`): headers and banners; 400 lines a file; shared fields written
  by their owner (`Core/State.lua`); one definition per `F` key and `ns.X`; frozen names; kits and `F` parts in their folder; sizes
  and colours only in Layout / Colors; test names defined; doc sizes and line lengths, every decisions file on a card;
  no unused art, saved keys or `ns` functions (reasoned allowlists).

## Perf budget
`python tools/profile.py` replays what a player does (`tests/profile.lua`), then some of it with the map docked, and counts for each
action the widget calls, those of them **nobody can see** ("unseen": they change a part that is hidden then and in the next frame), the
calls into the game, garbage and time. `--check` fails when one of the three counts passes `tests/perf-budget.json` by more than 5 %
(and 2 calls); prereview and CI run it. `--write-budget` only lowers them; a rise takes `--write-budget --raise "ACTION" --reason
"TEXT"`, and the reason stays in the file. `--sites TEXT` says who makes an action's calls, and who draws what nobody sees: draw that
when it shows. `--mode sample` shows where time goes. The stub isn't the game: compare runs, and claim no speed by it. `ns.Place`,
`ns.Anchor`, `K.PlaceText` skip repeats; in tests `ns.Checks` errors on a stale skip.

## In game
- `/cql check` prints the box checks (the window and its anchors in pixels) and ends "check: all pass";
  `/cql check <questID>` prints the membership report.
- A smoke pass (after `python tools/sync_game.py --verify`): `/cql check` all pass, "errors: none"; a zoom of the
  window; L, select by click and Up / Down, a zone fold, the chain, a step, search, the settings window, the
  abandon popup (Cancel), Esc.
- `/run` probes, the pixel check: `docs/probes.md`; each area's check: `docs/areas.md`; past
  ones: `docs/history/ingame-checklists.md`.
