# Workflow: tools, copying, the game, Codex, token habits

How work on Clean Quest Log is done. The rules are in `AGENTS.md`; this file is the detail. Machine paths, the
screen and click spots are in `CLAUDE.local.md` (not in git).

## Tools (`tools/`, not installed)
Python 3.13 with lupa (Lua 5.1), numpy and Pillow. CI pins the versions the textures were made with (lupa 2.8,
numpy 2.5.5, Pillow 13.0.0): `make_art.py --check` compares bytes.

| Command | What it does |
|---|---|
| `python tools/prereview.py` | Every offline check below plus the lints; prints failures and one summary line. `--full` adds the break check. Exit 0 / 1. |
| `python tools/runtests.py [suite ...] [-v]` | The offline suites. Quiet by default (one line per suite, the total, each failure with its error); `-v` lists every passing test. |
| `python tools/check_lua.py [--self-test]` | Structure (balanced blocks and brackets) of every Lua file, and the scope-aware globals check of the `.toc`'s files (Lua 5.1 bytecode). A new game global goes in `tools/globals.txt`, or is read with `rawget(_G, name)` when it may be missing. |
| `python tools/check_toc.py [--self-test]` | The `.toc` lists every add-on Lua file (every `*.lua` outside `tools`, `tests`, `docs` and hidden folders) and each exists; Interface 16001; saved-variable names; OptionalDeps. |
| `python tools/golden.py [name ...] [--update]` | The golden frame trees and the dispatch trace in `tests/golden/`: prints every difference from today's code. `--update` only for a deliberate new baseline. |
| `python tools/where.py NAME ...` | Where a name is defined (aliases too), the lines that use it, the suites that mention it and its map. |
| `python tools/locals.py FILE FIRST-LAST` | The file-locals those lines use from the rest of their file: run it before moving them. |
| `python tools/shotdiff.py ...` | The in-game pixel check: region rects, noise floor, before / after diff, the motion burst (`docs/probes.md`); `--self-test` runs offline. |
| `python tools/make_art.py [--check]` | Writes `Media/*.tga` from `tools/art-src/` and the mock's CSS; `--check` regenerates every texture and compares bytes. |
| `python tools/break_check.py [suite ...] [--show]` | Shows each suite failing on a named assertion with its rule broken (a text found once across the add-on, changed in memory; the add-on must still load); updates its suites' lines in `tests/break-log.txt`. |
| `python tools/repomap.py [--check]` | Writes `docs/REPOMAP.md` (index) and `docs/map/*.md` (one per area); `--check` fails when any is out of date. prereview rewrites them. |
| `python tools/profile.py [--check]` | Widget and API calls per user action on the stub; `--check` against `tests/perf-budget.json` (prereview and CI run it). `--write-budget` only lowers it; a rise takes `--raise "ACTION" --reason "TEXT"` (kept in the budget). |
| `python tools/media_usage.py` | Which `Media/` textures the code loads, names or never uses. |
| `python tools/space.py [--top N]` | Read only: the add-ons folder's sizes, each round folder (flagged over 20 MB or closed), the git worktrees and whether merged. |
| `python tools/sync_game.py [--apply]` | Compares the shipped files with the installed add-on; `--apply` copies the changed ones; `--remove PATH` deletes an installed leftover. |
| `python tools/cqt_drift.py [CQT folder]` | Read only, by hand: how far CQL's copies of Clean Quest Tracker code have drifted from CQT (its version, how alike each pair is, API names one side lacks). |
| `python tools/make_chain_fixtures.py [QuestieDB folder]` | Rewrites `tests/fixtures/chains.lua` from the installed QuestieDB (read only), with the mock's `tools/reference/questdb.py`. |
| `tools/rasterise_svgs.js` | Runs in the Browser pane on the mock served by `tools/devserver.py`; posts `tools/art-src/<name>.png`. |

`tools/luacheck.py` is check_lua's library; `tools/reference/` holds the mock's own `questdb.py` (read only).
`tools/art-src/` keeps make_art's outside inputs, listed in its docstring. Every prereview lint's hits are errors.

## The method (from BUILD-NOTES §3)
Read the plan's section and the mock's code for the piece (by line ranges), write the Lua, then `AGENTS.md` steps 3-5:
prereview (the stand-in API is `tests/wow.lua`, helpers `tests/harness.lua`; a new suite's break entry is one textual
change that breaks its rule and the assertion it trips), copy (`sync_game.py`; `--verify` after), check in game, fix,
re-copy, `/reload`, recheck.

## Keeping it lean (the bloat guards, 16 Dec 2026)
- **Done includes the leftovers.** A change that replaces something removes, in the same change: the old art and its
  recipe in `tools/make_art.py`; its saved keys (with a clearing line in `LoadSettings`' `migrate`); its names (in
  `tools/names-removed.txt`, with the user's OK); its tests; its decisions (to `docs/history/decisions-archive.md`,
  leaving a pointer). The hand-over names what went; prereview's `art`, `savedkeys` and `unused` lints catch what
  stays.
- **Code that runs constantly** (OnUpdate, the 0.1 s ticker, timers): use the game's event when there is one; return
  early when nothing has changed; no new tables per frame; lay out once. The perf budget only goes down.
- **Restructure an area within the change** when a file hits the size cap, the area's card no longer describes it, the
  same code turns up a third time, or a change has to reach into another area's internals. Across areas: a milestone.
- **A new area starts complete:** its card in `docs/areas.md`, its `docs/decisions/<area>.md`, a `*Rules.lua` for its
  logic, a test suite with a break entry, and a profile action if it does work while idle.
- **After a design round lands:** a light re-measure (`profile.py --check`, `tools/cqt_drift.py`, `prereview.py
  --full`, `/cql check`), no full audit; then the round closes (`..\CLAUDE.md`).
- **Snapshots and worktrees:** a repo snapshot before a milestone is a git tag, when the user asks, not a folder
  copy (the game folder's stays a copy). Agent worktrees (`.claude/worktrees/`) go at the end of the session that
  made them, after asking; the hand-over runs `python tools/space.py`.

## Driving the game (computer use)
- **Never call `open_application` on WoW.** It is always open. The user skill `wow-ingame-check` has the routine
  (the grants in order, a blank screenshot, a refused key, focus lost: stop and ask).
- Probes can reach the add-on's namespace as `CleanQuestLog._internal` (e.g. `.F.chainRows`, `.Questie.Quest(id)`).
  `/run print(CleanQuestLog._internal.lastError)` should print nil (the newest error kept; `/cql check` lists them).
- `/run` probes must stay under 255 characters (longer ones fail silently). `/cql check` prints the box checks and
  ends with "check: all pass"; `/cql check <questID>` prints the membership report.
- Reload: Enter, `/reload`, Enter, ~20 s (grey while loading). `L` opens the window.
- Pixel checks: the screen, the window's place (don't move it) and the zooms are in `CLAUDE.local.md`.
- Don't press Enter while a game popup is up (`docs/agents/quirks.md`).

## The Claudex loop (Codex reviews, read only)
- Ask the user, for each piece of work, whether Codex reviews it (their rule since 12 Dec). If yes: Codex reviews
  the written plan read-only; revise and send it again until Codex answers "Verdict: Go" (at most 5 rounds). Build
  only after that and the user's go-ahead. Then Codex inspects the code, read-only, at most 2 rounds. Codex never
  edits.
- From `WoW Forever Add-ons`: `python .claude/hooks/codex_plan_review.py --plan-file <plan.md>` prints the review
  (about 45 s; set `PYTHONIOENCODING=utf-8`, or a non-cp1252 character crashes the print; the review is saved). The
  same script runs as a PreToolUse hook on ExitPlanMode: the first submission comes back
  with Codex's review, the next goes through. Reviews are kept in `.claude/codex-reviews/`.
- Each run starts fresh, so a later round's plan file must carry the earlier findings and what was done about them.
- Settings: `CODEX_EXE` (default: the Codex app's own `codex.exe`), `CODEX_REVIEW_EFFORT` (default high),
  `CODEX_REVIEW_OFF=1`.

## Token habits
The reading order and what never to open: `AGENTS.md`. Never open `tools/mock-boxes.json` either. Pixel checks by
shotdiff numbers; one look at a zoom (scale 0.5) after every code milestone (BUILD-NOTES §3) and whenever shotdiff
reports a change. Keep `AGENTS.md` stable (prompt cache); batch independent calls. No read-deny rules in
`.claude/settings.json` (the user chose none, D4).

## Mock and tool facts (from BUILD-NOTES §6)
- The mock's JS (index.html): `rowHTML` 557, `renderList` 567, `reveal` 584, `renderPage` 593, `renderXP` 617,
  `xpTip` 646, `detailHTML` 657, `renderDrawer` 667, `setDrawer` 682, `syncDrawer` 683, `renderAll` 689,
  `select` 693, `toast` 702, list handlers 708-725, `setSearch` 728, tooltips ~790-805. CSS: list 58-76, page
  77-128, drawer 129-160, ideas 240-290.
- Dev servers: `.claude\launch.json` in `WoW Forever Add-ons`: `cql-tools` (port 8766, serves the mock and tools),
  `clean-quest-log-mockup` (8765) and three rounds' sites. Start one with the browser pane's `preview_start` by name.
- Headless Chrome render of the mock (for side-by-sides): `chrome.exe --headless=new --force-device-scale-factor=1.5
  --window-size=2400,1500 --user-data-dir=<scratchpad>\chrome-prof` (Chrome's path: `CLAUDE.local.md`); it renders at
  the mock's "Fit" zoom 1.13, so rescale by 1.2 / 1.13. The mock's Game size is CSS zoom 1.2.
- `docs\history\m1-side-by-side.png`: mock left, game right, at 1.8 px per unit (from M1).
- `tests/fixtures/boxes.lua` keeps JSON's `·` escapes, which Lua 5.1 reads as the letters `u00b7`: tests map them
  back (`txt()` in test_chainrows / test_turnin).
- The stub's `GetNumLines` is always 1 (tests override it on one font string where wrapping matters); its text width
  is 0.5 em per character, so compare x of a value against its key's measured width, not the mock's.
