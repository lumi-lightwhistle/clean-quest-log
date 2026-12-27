# Clean Quest Log: agent rules

A quest log add-on for **WoW Forever** (Interface 16001, Lua 5.1, retail-style API): the game's world map docked
beside a quest list, a parchment page, an XP bar and the quest chain. Plain Lua, no build step, and no way to run
the game from here. Git: `main`, pushed to the public GitHub repo `lumi-lightwhistle/clean-quest-log`.

Read this whole file. Detail lives in `docs/`: open it when a task needs it.

## Workflow (every change, in order)
1. **Orient cheaply.** `docs/STATUS.md`, then `python tools/repomap.py AREA`: its card, its decisions, every section and
   function with its line (no name lists the areas; a file, a suite and a decisions file work too). Open only the slice you
   need. `python tools/where.py NAME` gives a name's definition, uses and suites. Search with the path set to this repo; a
   cheap subagent for wide searches.
2. **Patch or cause?** Before a fix, look for the shared cause and fix that (workflow.md, "Fix it at the source").
   **Keep the change small**, in the file's style (a header comment, `-----` banners: repomap reads them;
   sizes in `Core/Layout*`, colours in `ns.C`), and **remove what it replaces** (workflow.md, "Keeping it lean").
3. **Check.** `python tools/prereview.py` runs every offline check (Lua, `.toc`, textures, the tests and the mistakes they
   must notice, perf budget) and the lints, and prints only what fails; it writes nothing. A test for a new rule has its
   mistake under it (`T.catches`). Which change needs which test, and the lines no test would miss: `docs/testing.md`.
4. **Copy** only your changed files to the installed add-on (path in `CLAUDE.local.md`); `python tools/sync_game.py`
   lists what differs (other sessions' work too); `--apply PATH ...` copies only those. Tell the user to **`/reload`**: it loads changed Lua,
   new `.toc` files and new or changed pictures (one that still looks old: a full game restart).
5. **Check in game** (`docs/agents/workflow.md`) and say what was and wasn't checked there.
6. **Hand over** in `docs/STATUS.md` (3 KB at most). One milestone per session.

## Never
- Change behaviour or pixels unasked. Every `ns.*` name and `F.*` key (the tests use them), `CleanQuestLog.OpenQuest`
  / `.Toggle`, the saved-variable names and schema, `/cql`, named frames and the `.toc` tags keep their names.
- Undo a user decision or "fix" an open deviation (`docs/decisions.md`) unasked.
- Edit Kerzo, Questie, QuestieDB, Clean Quest Tracker (or its worktrees), saved-variable files or other add-ons: they
  are read-only references; ship none of Kerzo's art or code. At run time CQL changes Questie only twice (the user,
  17 Dec 2026): `MapDim.lua` fades its map icons, restored, fail-safe (`docs/decisions/map-dim.md`); the map-icons
  pick sets Questie's icon switch for every character (`docs/decisions/app.md`). Never its other settings, focus or
  data; in game, make no pick that changes the account's settings unasked.
- Commit, push or create a GitHub repo unless the user asks. Ask before deleting anything.
- Start WoW or call `open_application` on it: it is always open. The `wow-ingame-check` skill drives it.
- Hook or replace Blizzard frames' methods; in combat, change Blizzard's selected quest or make protected calls.
- Open fixtures, golden files, PNG, TGA or BLP files. Read `docs/history/` (only a section a comment cites) and the mock's
  `index.html` by line ranges only.

## Shape of the add-on
- The root is the add-on: `CleanQuestLog.toc` is the load order. Lua in `Core/`, `Settings/`, `Data/`, `UI/` (a
  folder per screen area, its pure rules in its `*Rules.lua`) and `App/`: each area's card in `docs/areas.md`;
  textures in `Media/`, made by `tools/make_art.py`, stored as `tools/pictures.py` says. `tests/`, `tools/` and `docs/` are not installed.
- Files share one table, `ns`: `ns.S` view state, `ns.F` frame registry, `ns.M` the model, `ns.db` / `ns.cdb` saved
  variables, `ns.Layout`, `ns.C` colours, `ns.Logic`. Cross-file calls go through `ns.X()` at call time. Tests and
  `/run` probes reach it as `CleanQuestLog._internal`.
- Clean Quest Tracker calls `CleanQuestLog.OpenQuest(questID)` via `pcall`; `true` only when the quest opened.
- The look: the newest decision (and its round's playground) wins. Where no round changed it: the mock
  (`..\Clean Quest Log - Mockup\index.html`, `data.js`, `assets\`, at `#heroic-gilded`; 9 Dec), then
  `docs/history/PLAN.md` ("PLAN.md 4.x" in comments), then the mock's `BUILD-SPEC.md`.

## Open when needed
- What the client does that you wouldn't guess, `docs/agents/quirks/`: `drawing.md` (levels, pictures, text, motion),
  `map.md` (the game's map, taint, fights), `quests.md` (the log, items, abandoning), `questie.md`, `gamepad.md`.
- `docs/areas.md` ("to change X, edit Y"); `docs/agents/workflow.md` (keeping it lean, the game, reviews);
  `docs/testing.md`; `docs/probes.md` (`/run` probes, the pixel check); `docs/decisions.md` (finding and writing one).
