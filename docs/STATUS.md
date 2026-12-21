# Status

Hand-over: 3 KB, lines of 160 characters at most. Updated 21 Dec.

## Map mode: on `main` (#2 5d40adc; 71e0242 the maximise arrow). Plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- Built and checked in game (12-17 Dec): Blizzard's docked map (taint: `docs/decisions/map.md`), the chain over it,
  marks, Swap, the XP bar, edges and level, page picks, one Esc, focus and hover, the settings window, all roads,
  rewards, gutters, Back, auto-open chains, the party pill, the map-icons question, Overview Showcase, dimmed icons,
  the icon, the player's zone. Each in its `docs/decisions/` file.
- Not yet in game: the settings window's map overlap at 120%; a rewards well (no choice quest).

## Lean-down audit (16 Dec; https://claude.ai/artifact/3vwvPpC8EeuoJo6QiRxaWQ): 3547ac0, in game; not yet: ST3 in a fight

## Check fixes (21 Dec; 19 Dec review 1-4, and room): cf960e0
- prereview fails on any nonzero exit, named; rechecks a rewritten map; runs make_cover; warns of CR. Cover:
  FAILs at every Scale. `golden.py --stored`; where.py: aliases, strings; map: made names.
- AGENTS.md has Questie's two run-time cases; guides trimmed for room (workflow.md: Codex loop out);
  decisions.md's cap 9500 (was 8000; the user).
- Parallel sessions (review 5): `sync_game.py --apply PATH ...` / `--verify PATH ...` copy and check only
  those; `prereview.py --read-only` writes nothing (a stale map fails; `break_check.py --no-log`). Self-tests for both.

## Bloat guards (bb64276): workflow.md "Keeping it lean". Open rounds: `29-map-mode`, `38-dividers`

## Tracker click: ping, glow (decisions/map.md): built, in game.

## Page footer (round 39, 21 Dec; closed): one button bar, item icons 32; in game
- Buttons one red bar in thirds, flush under the page, shown with the page only; the list down to the footer; greyed
  thirds keep the gold rims. Decisions: `decisions/page.md`, `page-rewards.md`. Not in game: a choose-one quest.

## Three small fixes, list fade, List style removed (21 Dec): committed, in game
- Reopens on the list; tick column at the rows' end; XP tooltip bar; list fades, both ends; Blizzard's list look
  gone, with `ListBz.lua`, `TrackedCheck.tga`, `art-src/check.png` (the game's copies stay, unloaded). list.md.
- All checked in game.

## Your zone first (round 41, 21 Dec; closed): committed, in game. decisions/zone-first.md
- `UI/List/ListHere.lua` (new, in the .toc): your zone's block first, held as a gold panel (or scrolling: "Stickied
  at top"); flush, padded line; the header's arrow switch (after Ready); the glass 15.
- In game: check all pass, panel, switch, scroll. Not: the settings rows (stub only). Both off by default (21 Dec). Map-open budget raised (+2);
  login over from others' work (mine ~50 calls).

## Next
- The user's review of all of Map mode. Push only when asked.
