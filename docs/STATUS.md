# Status

Hand-over: 3 KB, lines of 160 at most. 23 Dec.

## Map mode: on `main` (#2 5d40adc; 71e0242 the maximise arrow). Plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- In game (12-17 Dec): every part (`docs/decisions/`).
- Not in game: the settings window's map overlap at 120%.

## Lean-down audit (16 Dec; https://claude.ai/artifact/3vwvPpC8EeuoJo6QiRxaWQ): 3547ac0, in game; not yet: ST3 in a fight

## Check fixes (21 Dec): cf960e0, 640ceba
- Release tool (`docs/RELEASING.md`): long lines, betas.

## Bloat guards: workflow.md "Keeping it lean". Open rounds: `29-map-mode`, `38-dividers`, `43-links-reimagined`,
  `45-panel-texture`, `46-textures-explore`, `48-textures-settings`, `49-chain-header`,
  `50-list-spacing`, `51-heading-slices`, `56-open-zone`

## 21 Dec, the user's asks: all built, in game, committed
- fd3d945 page footer; f812a9d fixes.
- 40a13ab zone first (round 41, `decisions/zone-first.md`). Not in game: the settings rows.
- a27ba60: map clicks (`UI/Frame/MapClick.lua`; `decisions/map-view.md` "Map clicks"): Questie's turn-in and
  objective icons open the quest; not in game: Blizzard's pins (none drawn there). Hide the list (round 40,
  `decisions/frame.md`): not in game: the list on the left. Opened in combat (`decisions/map-view.md`): checked.
- Search clears on close, opening a quest, Back (22 Dec; `decisions/header.md`): in game; not: combat, a map icon, row menu.

## Missing choose-one items (22 Dec): committed, in game
- The game leaves some out (`quirks.md`); the page adds Questie's. Goldens tray-*: a hidden frame earlier.
  Not in game: login.

## Next
- Page links reimagined (round 43): a calmer star chart (five layouts) awaits the user's pick; no code yet.
  https://claude.ai/artifact/6ZgMxYYXoKyZoTjXvJseVU, tab "Round 9".
- Whole-window polish (round 44, https://claude.ai/artifact/BX3iZGp8kZVGyBGarE5iSR): committed, in game.
  Decisions: `colours.md`, `chain-panel.md`, `page.md`, `list.md`, `header.md`, `map-light.md`. Not in game: clicks in
  Settings > Colours, the chain as a tab, the log on the left, combat, a failed quest, a long path.
- Textures (round 46, `decisions/panel-texture.md`): for round 45's (zipped in 46's folder). Committed, in game.
- 47, 50, 51, the defaults (`settings.md`), gaps (`list-left.md`), 57 (`page.md`), the bar's stone (`panel-texture.md`): in game.
- Closed in combat (`decisions/map-view.md`): in game 22 Dec, X and L in the user's fight. Not there: `/cql`, "!", a locked map.
- 52 (`map-light.md`), 53 (`zone-first.md`, `list-left.md`), 54 (`list-sort.md`), 55 (`zone-headings.md`),
  49 and 59 (`chain-panel.md`, `party.md`; 49's last polish unchecked), 58 (`list-hover.md`), 56 (`open-zone.md`; new goldens; its padding still open): in game,
  committed.
- 60 (`header.md`), 62 (`list-hover.md`), links (`chat-links.md`; goldens): committed, in game.
- 61 (`page-head.md`): the line under the title, the map behind it: committed, in game.
- The user's review of Map mode. Push when asked.
