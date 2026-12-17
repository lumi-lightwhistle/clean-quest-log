# Clean Quest Log: agent rules

A quest log add-on for **WoW Forever** (Interface 16001, Lua 5.1, retail-style API): the game's world map docked
beside a quest list, a parchment page, an XP bar and the quest chain. Plain Lua, no build step, and no way to run
the game from here. Git: `main`, pushed to the private GitHub repo `lumi-lightwhistle/clean-quest-log`.

Read this whole file. Detail lives in `docs/`: open it when a task needs it.

## Workflow (every change, in order)
1. **Orient cheaply.** `docs/STATUS.md`, then your area's map in `docs/map/` (index `docs/REPOMAP.md`): its card,
   then every section and function with its line. Open only the slice you need. `python tools/where.py
   NAME` gives a name's definition, uses and suites. Search with the path set to this repo; a cheap subagent for
   wide searches.
2. **Keep the change small**, in the file's style (a header comment, `-----` banners: the map is built from them;
   sizes in `Core/Layout*`, colours in `ns.C`), and **remove what it replaces** (workflow.md, "Keeping it lean").
3. **Check.** `python tools/prereview.py` runs every offline check (Lua, `.toc`, textures, tests, perf budget, repo
   map) and the lints, failures only; `--full` adds the break check. A new test suite needs a break entry in
   `tools/break_check.py` and must be shown failing once. Which change needs which kind of test: `docs/testing.md`.
4. **Copy** only your changed files to the installed add-on (path in `CLAUDE.local.md`); `python tools/sync_game.py`
   lists what differs (other sessions' work too). Tell the user: **`/reload`** loads changed Lua and new `.toc` files;
   new or changed TGAs need **a full game restart** until a check shows `/reload` loads them.
5. **Check in game** (`docs/agents/workflow.md`) and say what was and wasn't checked there.
6. **Hand over** in `docs/STATUS.md` (3 KB at most). One milestone per session.

## Never
- Change behaviour or pixels unasked. Every `ns.*` name and `F.*` key (the tests use them), `CleanQuestLog.OpenQuest`
  / `.Toggle`, the saved-variable names and schema, `/cql`, named frames and the `.toc` tags keep their names.
- Undo a user decision or "fix" an open deviation (`docs/decisions.md`) unasked.
- Touch Kerzo, Questie, QuestieDB, Clean Quest Tracker (or its worktrees), saved variables or other add-ons: they are
  read-only references. Except (17 Dec 2026, `docs/decisions/map-dim.md`): `MapDim.lua` may set only the alpha of
  Questie's own map icon frames, restored on close or off, fail-safe; never its settings, focus or data. Ship none
  of Kerzo's art or code.
- Commit, push or create a GitHub repo unless the user asks. Ask before deleting anything.
- Start WoW or call `open_application` on it: it is always open. Drive it as the `wow-ingame-check` skill says
  (grants in order; a refused key; focus lost: stop and ask); `/run` probes stay under 255 characters.
- Hook or replace Blizzard frames' methods; in combat, change Blizzard's selected quest or make protected calls.
- Hand-edit `docs/REPOMAP.md` or `docs/map/` (generated). Open fixtures, PNG or TGA files or
  `tests/break-log.txt`. Read `docs/history/` (only a section a comment cites) and the mock's `index.html` by line
  ranges only.

## Shape of the add-on
- The root is the add-on: `CleanQuestLog.toc` is the load order. Lua in `Core/` (namespace, events, public API,
  `State`, `Layout`, `Colors`, `Widgets`, shared `Rules`), `Settings/` (saved variables, setters, ideas),
  `Data/` (`Snapshot` model, details cache, Questie bridge, chain rules, Spoken), `UI/` (a folder per screen
  area, its pure rules in its `*Rules.lua`) and `App/` (lifecycle, ticker, keys, boot, `/cql check`);
  textures in `Media/`, made by `tools/make_art.py`. `tests/`, `tools/` and `docs/` are not installed.
- Files share one table, `ns`: `ns.S` view state, `ns.F` frame registry, `ns.M` the model, `ns.db` / `ns.cdb` saved
  variables, `ns.Layout`, `ns.C` colours, `ns.Logic`. Cross-file calls go through `ns.X()` at call time. Tests and
  `/run` probes reach it as `CleanQuestLog._internal`.
- Clean Quest Tracker calls `CleanQuestLog.OpenQuest(questID)` via `pcall`; `true` only when the quest opened.
- The look: the newest decision (and its round's playground) wins. Where no round changed it: the mock
  (`..\Clean Quest Log - Mockup\index.html`, `data.js`, `assets\`, at `#heroic-gilded`; 9 Dec), then
  `docs/history/PLAN.md` ("PLAN.md 4.x" in comments), then the mock's `BUILD-SPEC.md`.

## Open when needed
- `docs/areas.md`: area cards (edit there) and "to change X, edit Y".
- `docs/agents/workflow.md`: tools, keeping it lean, driving the game, the Claudex loop, token habits.
- `docs/agents/quirks.md`: what this client and the test stub do unexpectedly.
- `docs/testing.md`: offline suites, static and break checks, perf budget, `/cql check`.
- `docs/probes.md`: in-game `/run` probes, the pixel check.
- `docs/decisions.md`: index of the user's decisions and open deviations (by area, word for word).
