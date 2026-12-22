# Status

Hand-over: 3 KB, lines of 160 characters at most. Updated 22 Dec.

## Map mode: on `main` (#2 5d40adc; 71e0242 the maximise arrow). Plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- Built and checked in game (12-17 Dec): every part, each in its `docs/decisions/` file.
- Not yet in game: the settings window's map overlap at 120%; a rewards well (no choice quest).

## Lean-down audit (16 Dec; https://claude.ai/artifact/3vwvPpC8EeuoJo6QiRxaWQ): 3547ac0, in game; not yet: ST3 in a fight

## Check fixes (21 Dec): cf960e0, 640ceba
- Parallel sessions in one checkout: `sync_game.py --apply PATH ...` / `--verify PATH ...`; `prereview.py --read-only`.

## Bloat guards (bb64276): workflow.md "Keeping it lean". Open rounds: `29-map-mode`, `38-dividers`, `43-links-reimagined`, `44-ui-polish`

## 21 Dec, the user's asks: all built, in game, committed
- fd3d945 page footer (round 39): one red button bar flush under the page, only with a page; item icons 32.
  Not in game: a choose-one quest.
- f812a9d quick fixes: reopens on the list; tick column at the rows' end; XP tooltip bar full width, darker; list fades
  at both ends; Blizzard's list look gone.
- 40a13ab zone first (round 41, `decisions/zone-first.md`): a gold panel, held at the top; both settings off by default.
  Not in game: the settings rows (stub only).
- a27ba60: map clicks (`UI/Frame/MapClick.lua`; `decisions/map-view.md` "Map clicks"): Questie's turn-in and
  objective icons open the quest; not in game: Blizzard's pins (none drawn there). Hide the list (round 40,
  `decisions/frame.md`): the map-corner arrow, kept; not in game: the list on the left. Opened in combat
  (`decisions/map-view.md`): no refused action, a dimmed placeholder map till the fight ends; checked in the user's fight.
  Login and map budgets raised for these three.
- The hide arrow under the chain's drawer (the user's bug, 21 Dec; `ns.LevelMapOver`): in game with a 17-step chain.
- Chain tabs: whole tab clickable, Rep one total, level 60 stone bar (`chain-overview.md`); in game; not there: a Loss box.

- Page links (round 42, closed; `decisions/page-links.md`): the turn-in in the words, the chain line a raised plate.
- Search clears on close, on opening a quest and on Back (22 Dec; `decisions/header.md`): in game; not there: in combat, a map icon, the row menu.

## Next
- Page links reimagined (round 43): a calmer star chart (five layouts) awaits the user's pick; no code until then.
  https://claude.ai/artifact/6ZgMxYYXoKyZoTjXvJseVU, tab "Round 9".
- Whole-window polish (round 44, Iteration 8 OK'd 22 Dec): `44-ui-polish/BUILD-PLAN.md`, one part a session.
  Part 1, colours (`decisions/colours.md`): in game, committed; not there: clicks on looks, swatches, sliders and the
  colour picker (its last fix is offline only). Next: part 2, the quest chain.
- The user's review of all of Map mode. Push only when asked.
