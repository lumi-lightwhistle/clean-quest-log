# Clean Quest Log: agent rules

A quest log add-on for **WoW Forever** (Interface 16001, Lua 5.1, retail-style API): a quest list, a parchment
page, an XP bar and a quest-chain drawer, built 1:1 from an approved mock-up. Plain Lua, no build step, and no way
to run the game from here. Git: `main`, pushed to the private GitHub repo `lumi-lightwhistle/clean-quest-log`;
commit or push only when the user asks.

Read this whole file. Detail lives in `docs/`; open it when the task needs it.

## Workflow (every change, in order)
1. **Orient cheaply.** `docs/STATUS.md`, the area in `docs/areas.md`, that area's map in `docs/map/` (every
   section and function with its line; index `docs/REPOMAP.md`), then only the slice you need. Never read a whole
   file to change ten lines. Use a cheaper subagent for wide searches.
2. **Keep the change small.** No behaviour or pixel change unless the user asks. Match the file's style: a header
   comment and `-----` section banners (the map is built from them); sizes live in `Core/Layout.lua`, colours in
   `ns.C`.
3. **Check.** `python tools/prereview.py` runs every offline check (Lua, `.toc`, textures, tests, perf budget, repo
   map) and the lints, failures only; `--full` adds the break check. A new
   test suite needs a break entry in `tools/break_check.py` and must be shown failing once. Which change needs
   which kind of test: `docs/testing.md`.
4. **Copy.** Only changed files, to the installed add-on (path in `CLAUDE.local.md`), compared with `cmp` first.
   Tell the user which applies: **`/reload` is enough** for changed Lua; **a full game restart** is needed for new
   files (TOC change) or new/changed TGAs.
5. **Check in game** (`docs/agents/workflow.md`) and say what was and wasn't checked there.
6. **Hand over** in `docs/STATUS.md` (3 KB at most). One milestone per session.

## Never
- Change behaviour or pixels unasked. Every `ns.*` name and `F.*` key (the tests use them), `CleanQuestLog.OpenQuest`
  / `.Toggle`, the saved-variable names and schema, `/cql`, named frames and the `.toc` tags keep their names.
- Undo a user decision or "fix" an open deviation (`docs/decisions.md`) unasked.
- Touch Kerzo, Questie, QuestieDB, Clean Quest Tracker (or its worktrees), saved variables or other add-ons: they are
  read-only references. Ship none of Kerzo's art or code.
- Commit, push or create a GitHub repo unless the user asks. Ask before deleting anything.
- Start WoW or call `open_application` on it: it is always open. Computer-use grants, in this order: "World of
  Warcraft", "wow.exe", "File Explorer". On a focus error, first find what is in front (`CLAUDE.local.md`); if focus is
  lost, stop and ask. `/run` probes stay under 255 characters.
- Hook or replace Blizzard frames' methods; in combat, change Blizzard's selected quest or make protected calls.
- Hand-edit `docs/REPOMAP.md` or `docs/map/` (generated). Open fixtures, `tools/mock-boxes.json`, PNG or TGA files or
  `tests/break-log.txt`. Read `docs/history/` (only a section a comment cites) and the mock's `index.html` by line
  ranges only.

## Shape of the add-on
- The root is the add-on: `CleanQuestLog.toc` is the load order. Lua in `Core/` (namespace, events, public API,
  `State`, `Layout` boxes, `Colors`, `Widgets`, the shared `Rules`), `Settings/` (saved variables and their setters,
  the ideas), `Data/` (the `Snapshot` model, the details cache, the Questie bridge, the chain rules, Spoken), `UI/`
  (one folder per screen area: `Frame`, `Header`, `List`, `Page`, `Footer`, `Drawer`, `Popups`; an area's pure
  rules sit in its `*Rules.lua`) and `App/` (lifecycle and the ticker, keys, boot, `/cql check`); textures in
  `Media/`, made by `tools/make_art.py`. `tests/`, `tools/` and `docs/` are not installed.
- Files share one table, `ns`: `ns.S` view state, `ns.F` frame registry, `ns.M` the model, `ns.db` / `ns.cdb` saved
  variables, `ns.Layout`, `ns.C` colours, `ns.Logic`. Cross-file calls go through `ns.X()` at call time. Tests and
  `/run` probes reach it as `CleanQuestLog._internal`.
- Clean Quest Tracker calls `CleanQuestLog.OpenQuest(questID)` via `pcall`; `true` only when the quest opened.
- The look: the mock (`..\Clean Quest Log - Mockup\index.html`, `data.js`, `assets\`, at `#heroic-gilded`) wins,
  then `docs/history/PLAN.md` ("PLAN.md 4.x" in comments), then the mock's `BUILD-SPEC.md`.

## Open when needed
- `docs/areas.md`: each area's files, entry points, tests, in-game check, "to change X, edit Y".
- `docs/agents/workflow.md`: tools, copying, driving the game, the Claudex loop, token habits.
- `docs/agents/quirks.md`: what this client and the test stub do that you wouldn't guess.
- `docs/testing.md`: the offline suites, the static and break checks, the perf budget, `/cql check`.
- `docs/probes.md`: the in-game `/run` probes and the pixel check.
- `docs/decisions.md`: the user's decisions and the open deviations, word for word.
- `CLAUDE.local.md` (not in git): this machine's paths and screen.
