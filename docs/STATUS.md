# Status

Hand-over: 3 KB, lines of 160 characters at most. Updated 17 Dec.

## Now: Map mode (branch `feat/map-mode-mm1`, not pushed). The plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- MM1 (77e210c): boxes (map 697 x 465, panel 330), cog. Option B (37732ea): Blizzard's own `WorldMapFrame`
  docked (`UI/Frame/MapDock*.lua`), opened only via `C_Map.OpenWorldMap`; no zoom or minimise calls; the quest panel
  only parked off-screen (taint: `docs/decisions/map.md`). MM2 (e19934e): the chain over the map (`MapChain.lua`).
  LR (7e8822b): Lumi's mode removed. MM3 (eecf463): Blizzard's list bars, details, rewards block. MM4 (ecc6e6a,
  ec0a9cb): `MapMarks.lua` at the quest-blob level, the game's own area only. Swap (b28d91a, 17 Dec): the quest replaces the list.
- In game: Swap's motion and presses; quest areas; the XP bar (the game's look, earned + ready only); edges and level
  (crumbs only, headers 28.47); page picks; turn-in/chain lines, one Esc (`ns.Stack`); focus and hover (`RowFocus.lua`, `RowInput.lua`); the
  settings window (`UI/Options/`, CQT's style; not: map overlap at 120%); all roads (`R.Route`, `MapDockPanel.lua`).
- Rewards (17 Dec, page-rewards.md): one style, pinned, gaps 9, well rounded 4; in game but a well (no choice quest).
- Gutters (17 Dec, decisions/list.md): bars 2 in, rows 1.5 clear, tick box 12 from the frame; in game.
- 17 Dec, in game: Back shuts the chain, right-click Back (frame.md); the chain line pressed (page.md); Auto-open
  chains, the map's chain button gone, Back bar's tip (chain.md; perf: +55 widget calls, once). Settings: 12 gone.
- 17 Dec: the list's XP gone; rows' party pill (party.md), in game (test members, solo).
- 17 Dec: the map-icons question (app.md); in game: picks, Choose again.
- 17 Dec: Overview Showcase (chain-overview.md): Final reward, Earlier rewards; item clicks there, on the page
  and in the Rewards tab; in game.
- 17 Dec: others' Questie icons 35% with a quest open, Map tick box (map-dim.md); in game.

## Lean-down audit (16 Dec; report https://claude.ai/artifact/3vwvPpC8EeuoJo6QiRxaWQ): committed 3547ac0
- Built: SP1-4, SP6, SP7, ST2-ST4, CO1-CO5, AR1, AR3 (not the plate), DO1-DO5, TT1-TT4, TT6; idle: 192 to 6 API calls/s.
- In game (16 Dec): all pass; ST1's probe, CO4-CO6, AR3's TGAs seen. Not yet: ST3 in a fight.
- SP5: the model signs itself (no XP gain seen); quest levels held (quirks.md). ST1: `/cql check` lists the last 8 errors.

## Bloat guards (bb64276): workflow.md "Keeping it lean". Open rounds: `29-map-mode`, `38-dividers`

## Tracker click: ping, glow (decisions/map.md; round closed 17 Dec)
- Ring 90, 80%; one set of rings (the game's pin, else Questie's); near icons once; escort/extra spots pick the map.
- 3 smooth pulses from near the spot (2.6 s), every ping; crowds soft (65%, shrunk, fainter when many). In game.
- Blizzard's tracker opens ours, pings, 1 draw; Game Menu: reopen docks (in game).

## Next
- The user's review of all of Map mode. Push only when asked.
