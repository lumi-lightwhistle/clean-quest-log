# Status

The hand-over between sessions: 3 KB at most, lines of 160 characters at most. Updated 16 Dec 2026.

## Now: Map mode (branch `feat/map-mode-mm1`, not pushed). The plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- MM1 (77e210c): boxes (map 701 x 467.33, panel 330), grip, cog. Option B (37732ea): Blizzard's own `WorldMapFrame`
  docked (`UI/Frame/MapDock*.lua`), opened only via `C_Map.OpenWorldMap`; no zoom or minimise calls; the quest panel
  only parked off-screen (taint: `docs/decisions/map.md`). MM2 (e19934e): the chain over the map (`MapChain.lua`).
  LR (7e8822b): Lumi's mode removed. MM3 (eecf463): Blizzard's list bars, details, rewards block. MM4 (ecc6e6a,
  ec0a9cb): `MapMarks.lua` at the quest-blob level, the game's own area only. Swap (b28d91a): the quest replaces the list.
- In game: Swap's motion (none / fade / slide + presses); quest areas (Questie / Blizzard / Both); the XP bar (the
  game's look, earned + ready only); the grip (lean + settle, rod); edges and level (crumbs only, headers 28.47);
  page picks; turn-in/chain lines, one Esc (`ns.Stack`); focus and hover (`RowFocus.lua`, `RowInput.lua`); the
  settings window (`UI/Options/`, CQT's style; not: map overlap at 120%); all roads (`R.Route`, `MapDockPanel.lua`).
- Not in game: the rewards (medallions 24, pinned on a plate, soft rules, rep switch; goldens redone; 15 Dec); combat
  (all roads, settings rescale); Up / Down.
- All committed 15 Dec (d508167 on); the list restructure steps 1-6 after it.

## Lean-down audit (16 Dec; report https://claude.ai/artifact/3vwvPpC8EeuoJo6QiRxaWQ): uncommitted
- Built: SP2, SP4 (watchdog every 5 s), SP7, ST2-ST4 (a locked map waits for combat's end; reviewed, fixed),
  CO1-CO3 (the cog's old menu and the drawn map's rules gone, -709 lines; CQT's track guard), AR1, AR3 (not the
  plate), DO1-DO5 (decisions by area in `docs/decisions/`), TT1-TT4. Goldens redone once (the pinned rewards'
  level 16 to 17); the perf budget lowered (window open, idle: 192 to 6 API calls a second).
- Copied to the game 16 Dec: needs `/reload` (the StoneEdges and xp_bar TGAs: a restart). Not checked there yet:
  `/cql check`; ST3 with `taint.log`; marks on a row hover; settings kept over `/reload`; TT5's pixels.
- SP1 (`MapDockOnce.lua`, in game 16 Dec): an unchanged reopen sets the map once (29 ms; was 3, 78 ms), twice
  (48 ms) when the player is elsewhere (the game's show sets their map after ours). Map, Scale: right. Codex-reviewed
  (all of it).
- Waiting: Codex steps SP3, SP5, SP6, ST1, CO4-CO6 (a session each); TT6. AR2, TT5's tools, game leftovers: deleted.
- Fixed 16 Dec (the user's yes; each with a test and a break): a failed `Q.Chain` read kept the list's chain mark
  off for the session; the Scale slider's drag fed back on itself; `/cql check` failed "window in pixels" at any Scale
  but 100% (ST1 drops that part).

## Next
- The user's review of all of Map mode. Codex's cleanup inspection is still owed. Push only when asked.
