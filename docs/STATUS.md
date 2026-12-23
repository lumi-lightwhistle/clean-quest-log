# Status

Hand-over: 3 KB, lines of 160 characters at most. Updated 23 Dec.

## Map mode: on `main` (#2 5d40adc; 71e0242 the maximise arrow). Plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- Built and checked in game (12-17 Dec): every part, each in its `docs/decisions/` file.
- Not in game: the settings window's map overlap at 120%.

## Lean-down audit (16 Dec; https://claude.ai/artifact/3vwvPpC8EeuoJo6QiRxaWQ): 3547ac0, in game; not yet: ST3 in a fight

## Check fixes (21 Dec): cf960e0, 640ceba
- Parallel sessions in one checkout: `sync_game.py --apply PATH ...` / `--verify PATH ...`; `prereview.py --read-only`.
- Release tool (22 Dec; `docs/RELEASING.md`): wrapped lines, betas, old runs. Offline only.

## Bloat guards (bb64276): workflow.md "Keeping it lean". Open rounds: `29-map-mode`, `38-dividers`, `43-links-reimagined`,
  `45-panel-texture`, `46-textures-explore`, `47-pinned-zone`

## 21 Dec, the user's asks: all built, in game, committed
- fd3d945 page footer (round 39); f812a9d quick fixes.
- 40a13ab zone first (round 41, `decisions/zone-first.md`): both settings off by default.
  Not in game: the settings rows (stub only).
- a27ba60: map clicks (`UI/Frame/MapClick.lua`; `decisions/map-view.md` "Map clicks"): Questie's turn-in and
  objective icons open the quest; not in game: Blizzard's pins (none drawn there). Hide the list (round 40,
  `decisions/frame.md`): not in game: the list on the left. Opened in combat (`decisions/map-view.md`): checked.
- The hide arrow under the chain's drawer; page links (`decisions/page-links.md`).
- Search clears on close, on opening a quest and on Back (22 Dec; `decisions/header.md`): in game; not there: in combat, a map icon, the row menu.

## Missing choose-one items (22 Dec): committed, in game
- The game leaves some out (`quirks.md`); the page adds Questie's. Goldens tray-*: a hidden frame earlier.
  Not in game: login, combat. Not covered: what Questie lacks.

## Next
- Page links reimagined (round 43): a calmer star chart (five layouts) awaits the user's pick; no code yet.
  https://claude.ai/artifact/6ZgMxYYXoKyZoTjXvJseVU, tab "Round 9".
- Whole-window polish (round 44, https://claude.ai/artifact/BX3iZGp8kZVGyBGarE5iSR): committed, in game; closed.
  Decisions: `colours.md`, `chain-panel.md`, `page.md`, `list.md`, `header.md`, `map-light.md`. Not in game: clicks in
  Settings > Colours, the chain as a tab, the log on the left, combat, a failed quest, a long path.
- Textures (round 46, `decisions/panel-texture.md`): picked and built 23 Dec in place of round 45's (zipped in 46's folder,
  `replaced/`). Committed, in game. Next: the user's look at the settings, then close both.
- Your zone's card (round 47, `decisions/zone-first.md`) and flush levels (`list.md`): committed, in game.
- Closed in combat (`decisions/map-view.md`): in game 22 Dec, X and L in the user's fight. Not there: `/cql` and "!" in a
  fight, a locked map.
- The user's review of all of Map mode. Push only when asked.
