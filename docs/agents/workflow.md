# Workflow: tools, copying, the game, Codex, token habits

How work on Clean Quest Log is done. The rules are in `AGENTS.md`; this file is the detail. Machine paths, the
screen and click spots are in `CLAUDE.local.md` (not in git).

## Tools (`tools/`, not installed)
Python 3.13 with lupa (Lua 5.1), numpy and Pillow. CI pins the versions the textures were made with (lupa 2.8,
numpy 2.5.5, Pillow 13.0.0): `make_art.py --check` compares bytes.

| Command | What it does |
|---|---|
| `python tools/prereview.py` | Every offline check below plus the lints; prints failures and one summary line. `--full` adds the break check, `-v` lists the warnings. Exit 0 / 1. |
| `python tools/runtests.py [suite ...] [-v]` | The offline suites. Quiet by default (one line per suite, the total, each failure with its error); `-v` lists every passing test. |
| `python tools/check_lua.py [--self-test]` | Structure (balanced blocks and brackets) of every Lua file (the add-on's, found by discovery, and the tests'), and the scope-aware globals check of the `.toc`'s files (Lua 5.1 bytecode). A new game global goes in `tools/globals.txt`, or is read with `rawget(_G, name)` when it may be missing. |
| `python tools/check_toc.py [--self-test]` | The `.toc` lists every add-on Lua file (every `*.lua` outside `tools`, `tests`, `docs` and hidden folders) and each exists; Interface 16001; saved-variable names; OptionalDeps. |
| `python tools/golden.py [name ...] [--update]` | The golden frame trees (8 states) and the dispatch trace in `tests/golden/`: prints every difference from today's code. `--update` only for a deliberate new baseline. |
| `python tools/locals.py FILE FIRST-LAST` | The file-locals those lines use from the rest of their file: run it before moving them. |
| `python tools/shotdiff.py ...` | The in-game pixel check: region rects, noise floor, before / after diff, the motion burst (`docs/probes.md`); `--self-test` runs offline. |
| `python tools/make_art.py [--check]` | Writes `Media/*.tga` from `tools/art-src/` and the mock's CSS; `--check` regenerates every texture and compares bytes (25/25). |
| `python tools/break_check.py [suite ...] [--show]` | Shows each suite failing on a named assertion with its rule broken (a text found once across the add-on, changed in a temporary copy that must still load); writes `tests/break-log.txt`. |
| `python tools/repomap.py [--check]` | Writes `docs/REPOMAP.md` (index) and `docs/map/*.md` (one per area); `--check` fails when any is out of date. prereview rewrites them. |
| `python tools/profile.py [--check]` | Widget and API calls per user action on the stub; `--check` against `tests/perf-budget.json` (prereview and CI run it); `--write-budget` after a deliberate change. |
| `python tools/media_usage.py` | Which `Media/` textures the code loads, names or never uses. |
| `python tools/sync_game.py [--apply]` | Compares the shipped files with the installed add-on; `--apply` copies the changed ones; `--remove PATH` deletes an installed leftover. |
| `python tools/make_chain_fixtures.py [QuestieDB folder]` | Rewrites `tests/fixtures/chains.lua` from the installed QuestieDB (read only), with the mock's `tools/reference/questdb.py`. |
| `python tools/boxes_fixture.py` | Rewrites `tests/fixtures/boxes.lua` from `tools/mock-boxes.json`. |
| `tools/extract_boxes.js`, `tools/rasterise_svgs.js` | Run in the Browser pane on the mock served by `tools/devserver.py`; they post `tools/mock-boxes.json` and `tools/art-src/<name>.png`. |

`tools/img.py` and `tools/luacheck.py` are libraries for the above; `tools/reference/` holds the mock's own
`questdb.py` and `gen_data.py` (read only). `tools/art-src/` also keeps copies of make_art's two outside inputs: the
mock's `ico_elite.png` (the game's group icon) and Clean Quest Tracker's `Media/Settings.tga` (the user's own art).

prereview's lints follow the restructure: each lint is a warning until the milestone set in `ERROR_FROM` and an
error from then on. Raise `MILESTONE` at the top of `tools/prereview.py` when a milestone starts.

## The method (from BUILD-NOTES §3)
1. Read the plan's section and the mock's code for the piece (slices by line number), then write the Lua.
2. Offline tests: `python tools\runtests.py [suite ...]` (lupa Lua 5.1, the stand-in API is `tests\wow.lua`,
   helpers in `tests\harness.lua`). Every new suite needs a break entry in `tools\break_check.py` (one textual
   change that breaks the rule it guards, and the assertion it must trip) and must be shown failing once:
   `python tools\break_check.py <suite>`
   (output goes to `tests\break-log.txt`).
3. Static checks: `python tools\check_lua.py` (structure + scope-aware globals; a new game global must be added to
   `tools\globals.txt`, or read with `rawget(_G, name)` when it may be missing), `python tools\check_toc.py`,
   `python tools\make_art.py --check`. `python tools\prereview.py` runs all of these at once.
4. Copy only changed files to the installed add-on, `...\_forever_\Interface\AddOns\CleanQuestLog\` (the full path is
   in `CLAUDE.local.md`; compare with `cmp` first). Tell the user which applies: **`/reload` is enough** for changed
   Lua; **a full game restart** is needed for new files (TOC change) or new/changed TGAs.
5. Check in game (below), fix, re-copy, `/reload`, recheck.

During the restructure nothing is copied to the game folder until the one in-game pass after R9
(`docs/history/RESTRUCTURE-PLAN.md` §6, "Unattended run"): the installed build stays the pre-restructure code.

## Driving the game (computer use)
- **Never call `open_application` on WoW.** It is always open. Grants needed: "World of Warcraft" (full; that is
  the launcher), **then "wow.exe"** (full: the game window belongs to it; without it the game is hidden from
  screenshots), and "File Explorer" (click tier). If keys are blocked because another window is in front, click once
  on the game at a neutral spot (`CLAUDE.local.md`), or ask the user; if it is Discord's in-game overlay, wait a
  minute and retry the screenshot (it blanks captures only while full screen; up to ~5 minutes), then ask the user
  to turn it off. If focus is lost, stop and ask. On this machine the user skill `wow-ingame-check` has the steps.
- Probes can reach the add-on's namespace as `CleanQuestLog._internal` (e.g. `.F.chainRows`, `.Questie.Quest(id)`).
  `/run print(CleanQuestLog._internal.lastError)` should print nil (`Data/Snapshot.lua` stores a failed read's error
  there).
- `/run` probes must stay under 255 characters (longer ones fail silently). `/cql check` prints the box checks and
  ends with "check: all pass"; `/cql check <questID>` prints the membership report.
- Reload: Enter, type `/reload`, Enter, wait ~20 s (the screen goes grey while loading). `L` opens the window.
- Pixel checks: zooms come back at native resolution and are saved as JPGs under the session's tool-results folder.
  The screen's size, the window's place (don't move it) and the useful zoom rectangles are in `CLAUDE.local.md`.
- Don't press Enter while a game popup is up (`docs/agents/quirks.md`).

## The Claudex loop (Codex reviews, read only)
- Multi-step work starts with a written plan. Codex reviews it read-only; revise and send it again until Codex
  answers "Verdict: Go" (at most 5 rounds for a plan). Build only after that and the user's go-ahead. Then Codex
  inspects the code, read-only, at most 2 rounds. Codex only reads; it never edits.
- From `WoW Forever Add-ons`: `python .claude/hooks/codex_plan_review.py --plan-file <plan.md>` prints the review
  (about 45 s; set `PYTHONIOENCODING=utf-8`, or a non-cp1252 character in the review crashes the print, though the
  review is still saved). The same script runs as a PreToolUse hook on ExitPlanMode: the first submission comes back
  with Codex's review, the next goes through. Reviews are kept in `.claude/codex-reviews/`.
- Each run starts fresh, so a later round's plan file must carry the earlier findings and what was done about them.
- Settings: `CODEX_EXE` (default: the Codex app's own `codex.exe`), `CODEX_REVIEW_EFFORT` (default high),
  `CODEX_REVIEW_OFF=1`.

## Token habits
Read `AGENTS.md` (auto-loaded), `docs/STATUS.md`, the area in `docs/areas.md`, its map in `docs/map/`, then a
slice. Never open fixtures, `tools/mock-boxes.json`, PNG/TGA or `tests/break-log.txt`; `docs/history/` and the mock's
`index.html` only by line ranges. Tests run quiet; prereview prints failures only. Pixel checks by shotdiff numbers
(`tools/shotdiff.py`); one look at a zoom (scale 0.5) after every code milestone, as BUILD-NOTES §3 asks,
and another whenever shotdiff reports a change. A cheaper subagent for wide searches. One milestone per session,
fresh context, the handoff in `docs/STATUS.md` (40 lines max). Keep `AGENTS.md` stable (prompt cache). Batch
independent calls. No read-deny rules in `.claude/settings.json` (the user chose none, D4).

## Mock and tool facts (from BUILD-NOTES §6)
- The mock's JS (index.html): `rowHTML` 557, `renderList` 567, `reveal` 584, `renderPage` 593, `renderXP` 617,
  `xpTip` 646, `detailHTML` 657, `renderDrawer` 667, `setDrawer` 682, `syncDrawer` 683, `renderAll` 689,
  `select` 693, `toast` 702, list handlers 708-725, `setSearch` 728, tooltips ~790-805. CSS: list 58-76, page
  77-128, drawer 129-160, ideas 240-290.
- Dev server: `.claude\launch.json` in `WoW Forever Add-ons` has `cql-tools` (port 8766, serves the mock and
  tools) and `clean-quest-log-mockup` (port 8765). Start with the browser pane's `preview_start` by name.
- Headless Chrome render of the mock (for side-by-sides): `chrome.exe --headless=new --force-device-scale-factor=1.5
  --window-size=2400,1500 --user-data-dir=<scratchpad>\chrome-prof` (Chrome's path: `CLAUDE.local.md`); it renders at
  the mock's "Fit" zoom 1.13, so rescale by 1.2 / 1.13. The mock's Game size is CSS zoom 1.2.
- `docs\history\m1-side-by-side.png`: mock left, game right, at 1.8 px per unit (from M1).
- numpy: `.ptp()` is gone in new numpy; use max - min.
- `tests/fixtures/boxes.lua` keeps JSON's `·` escapes, which Lua 5.1 reads as the letters `u00b7`: tests map them
  back (`txt()` in test_chainrows / test_turnin).
- The stub's `GetNumLines` is always 1 (tests override it on one font string where wrapping matters); its text width
  is 0.5 em per character, so compare x of a value against its key's measured width, not the mock's.
