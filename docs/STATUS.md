# Status

The hand-over between sessions: 3 KB at most, lines of 160 characters at most. Updated 16 Dec 2026.

## Now: Map mode (branch `feat/map-mode-mm1`, not pushed). The plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- MM1 (77e210c): boxes (map 697 x 465 since 16 Dec, panel 330), grip, cog. Option B (37732ea): Blizzard's own `WorldMapFrame`
  docked (`UI/Frame/MapDock*.lua`), opened only via `C_Map.OpenWorldMap`; no zoom or minimise calls; the quest panel
  only parked off-screen (taint: `docs/decisions/map.md`). MM2 (e19934e): the chain over the map (`MapChain.lua`).
  LR (7e8822b): Lumi's mode removed. MM3 (eecf463): Blizzard's list bars, details, rewards block. MM4 (ecc6e6a,
  ec0a9cb): `MapMarks.lua` at the quest-blob level, the game's own area only. Swap (b28d91a): the quest replaces the list.
- In game: Swap's motion (none / fade / slide + presses); quest areas (Questie / Blizzard / Both); the XP bar (the
  game's look, earned + ready only); the grip (lean + settle, rod); edges and level (crumbs only, headers 28.47);
  page picks; turn-in/chain lines, one Esc (`ns.Stack`); focus and hover (`RowFocus.lua`, `RowInput.lua`); the
  settings window (`UI/Options/`, CQT's style; not: map overlap at 120%); all roads (`R.Route`, `MapDockPanel.lua`).
- Not in game: the rewards (medallions 24, pinned on a plate, soft rules, rep switch; 15 Dec); combat.

## Lean-down audit (16 Dec; report https://claude.ai/artifact/3vwvPpC8EeuoJo6QiRxaWQ): committed 3547ac0
- Built: SP1-4, SP6 (1d8ddae), SP7, ST2-ST4, CO1-CO3, CO4 (0bd3f0f), CO5 (f8ea912), AR1, AR3 (not the plate), DO1-DO5, TT1-TT4; idle: 192 to 6 API calls/s.
- In game (16 Dec, after a restart): `/cql check` all pass, no error; ST1's probe, CO4-CO6, AR3's TGAs seen. Not yet: ST3 in a fight.
- SP5 (uncommitted): the model signs itself; XP ticks read the player only; one login layering walk; no Questie:
  warm at once; atlases cached; `Data/SnapshotLive.lua` split off. Stub: all reads 6299 to 4363. Reviewed. In game:
  `/cql check` all pass shut and open, signatures equal (0.22 to 0.02 ms). Not seen: an XP gain (AFK).
- ST1 (5d4caf2): errors kept (last 8) and listed by `/cql check`; every step and per-frame driver guarded.
- CO6: gone, the hidden places header and the footer's plate (the XP bar covers it); 10 goldens new. A17: the
  elite icon the game's atlas, `EliteIcon.tga` its fallback (no tex-coord carry-over in game); 7 goldens.
- Next: TT6 (Claude reviews).

## Bloat guards (bb64276): `CQL-session-prompts/39-bloat-guards/BRIEF.md`; workflow.md "Keeping it lean"

## Tracker click (16 Dec): map ping, glow (`40-tracker-ping`)
- No game pin: soft pulse on Questie's icons (ready: full), rings sized by gap to the quest's nearest icon;
  also a Swap list click opening a page; glow 1, then 70%, none while Questie glows; Back clears ours; not-ready
  turn-in solid grey, unglowed; ping pace 1.8 (~2.1 s). In game; not combat.

## Next
- The user's review of all of Map mode. Push only when asked.
