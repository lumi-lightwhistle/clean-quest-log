# Workflow: tools, copying, the game, reviews, token habits

How work on Clean Quest Log is done. The rules are in `AGENTS.md`; this file is the detail. Machine paths, the
screen and click spots are in `CLAUDE.local.md` (not in git).

## Tools (`tools/`, not installed)
Python 3.13 with lupa (Lua 5.1), numpy and Pillow. CI pins the versions the textures were made with (lupa 2.8,
numpy 2.5.5, Pillow 13.0.0): `make_art.py --check` compares bytes.

`python tools/repomap.py tools` lists them, each in its own words; the head of a tool's file says how to run it. On every change:
`repomap.py` and `where.py` (find your way), `prereview.py` (every check; its lints' hits are all errors), `sync_game.py` (copy). By hand:
`unmissed.py` once a change has its tests (`docs/testing.md`), `locals.py` before moving code, `profile.py --sites` for what a click costs.

`tools/luacheck.py` is check_lua's library; `tools/reference/` holds the mock's own `questdb.py` (its reader of QuestieDB's rows is
kept up). `tools/art-src/` keeps make_art's outside inputs, listed in its docstring; `tools/rasterise_svgs.js` makes some of them, in the
Browser pane on the mock (`tools/devserver.py`).

## The method (from BUILD-NOTES §3)
Read the plan's section and the mock's code for the piece (by line ranges), write the Lua, then `AGENTS.md` steps 3-5:
prereview (the stand-in API is `tests/wow.lua`, helpers `tests/harness.lua`), copy (`sync_game.py --apply` your files; `--verify` them after), check in game, fix,
re-copy, `/reload`, recheck.

## Fix it at the source (the user, 24 Dec 2026)
Before a fix, ask: a one-off, or a symptom? A symptom when this spot was fixed before (`git log -L`), a sibling has
the same bug, or the fix needs a new flag, delay, copy or special case. Then fix the shared cause and move the
siblings onto it in the same change, across areas too, without asking; looks, behaviour and saved settings stay as
they are. Too big for the session, or a stage of `docs/rework.md` covers it: add a row there, never just a patch.

## Keeping it lean (the bloat guards, 16 Dec 2026)
- **Done includes the leftovers.** A change that replaces something removes, in the same change: the old art and its
  recipe in `tools/make_art.py`; its saved keys (with a clearing line in `LoadSettings`' `migrate`); its names (in
  `tools/names-removed.txt`, with the user's OK); its tests; its decisions (to `docs/history/decisions-archive.md`,
  leaving a pointer). The hand-over names what went; prereview's `art`, `savedkeys` and `unused` lints catch what
  stays.
- **Code that runs constantly** (on the clock, `Core/Clock.lua`; the 0.1 s ticker; timers): use the game's event when there is one; return
  early when nothing has changed; no new tables per frame; lay out once. The perf budget only goes down.
- **Restructure an area within the change** when the map says a file is nearly full (split it by job first, then add; never squeeze
  a file under its limit), the area's card no longer describes it, the same code turns up a third time, or a change has to reach
  into another area's internals.
- **A new area starts complete:** its card in `docs/areas.md`, its `docs/decisions/<area>.md`, a `*Rules.lua` for its
  logic, a test suite, and a profile action if it does work while idle.
- **Write a thing down once.** A list a tool can make is made when asked for, not stored; a rule's reason is in its
  decision, how it is built in its code, what breaks it under its test, where the work stands in `docs/STATUS.md`; what the game does
  that you wouldn't guess in `docs/agents/quirks/`, by topic.
- **After a design round lands:** a light re-measure (`prereview.py`, `tools/cqt_drift.py`, `/cql check`), no full audit;
  then the round closes (`..\CLAUDE.md`).
- **Snapshots and worktrees:** a repo snapshot before a milestone is a git tag, when the user asks, not a folder
  copy (the game folder's stays a copy). Agent worktrees (`.claude/worktrees/`) go at the end of the session that
  made them, after asking; the hand-over runs `python tools/space.py`.

## Driving the game (computer use)
- **Never call `open_application` on WoW.** It is always open. The user skill `wow-ingame-check` has the routine
  (the grants in order, a blank screenshot, a refused key, focus lost: stop and ask).
- Probes can reach the add-on's namespace as `CleanQuestLog._internal` (e.g. `.F.chainRows`, `.Questie.Quest(id)`).
  `/run print(CleanQuestLog._internal.lastError)` should print nil (the newest error kept; `/cql check` lists them).
- `/run` probes must stay under 255 characters (longer ones fail silently). `/cql check`: `docs/testing.md`, In game.
- Reload: Enter, `/reload`, Enter, ~20 s (grey while loading). `L` opens the window.
- Pixel checks: the screen, the window's place (don't move it) and the zooms are in `CLAUDE.local.md`.
- Don't press Enter while a game popup is up (`docs/agents/quirks/quests.md`).
- Dismissing the menu by clicking the list selects a quest: click the page instead (the spot on this screen is in
  `CLAUDE.local.md`).
- `/reload` loads a file newly named in the `.toc` (12 and 15 Dec) and new and changed pictures (TGA 14-24 Dec; BLP 25 Dec).
- `Screenshot()` in a `C_Timer` callback saves nothing; in `/run`, `format('%s', bool)` fails silently: print 1 or 0
  (15 Dec).
- Zooms blur thin lines and can be stale: measure rows at native size in the saved JPG (15 Dec).
- What our code costs in the game: `C_AddOnProfiler` (`docs/rework.md`, Measuring again).

## Reviews
Codex is not used for reviews (the user, 16 Dec 2026: "forget codex, it will always hit its limit"); a review is an
independent Claude subagent given the code, not the conclusion. The ExitPlanMode hook in `WoW Forever Add-ons`
(`.claude/hooks/codex_plan_review.py`) still fires in plan mode: set `CODEX_REVIEW_OFF=1`, or say it was skipped.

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
- Python's text mode writes CRLF on Windows; files here keep exact bytes (`* -text`): write bytes (14 Dec).
- The stub's `GetNumLines` is always 1 (tests override it on one font string where wrapping matters); its text width
  is 0.5 em per character, so compare x of a value against its key's measured width, not the mock's.
