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
- Not in game: the rewards (medallions 24, pinned on a plate, soft rules, rep switch; 15 Dec); combat; Up / Down.

## Lean-down audit (16 Dec; report https://claude.ai/artifact/3vwvPpC8EeuoJo6QiRxaWQ): committed 3547ac0
- Built: SP1-2, SP4, SP7, ST2-ST4, CO1-CO3, AR1, AR3 (not the plate), DO1-DO5, TT1-TT4; idle: 192 to 6 API calls/s.
- In game: `/cql check` all pass, no error. Not yet: ST3 in a fight (`taint.log` off); AR3's TGAs (a restart); Scale drag.
- SP3 (uncommitted, `tests/test_lean.lua`): an unchanged show keeps the model, XP bar and chain rows. Stub:
  open 1449 to 1212 calls, reopen 1135 to 849. In game: RenderAll 4-7 to 3.7 ms; the open's other ~22 ms is the game's
  (CQT: 0). Reviewed, no Codex (the user's call).
- Waiting: Codex steps SP5, SP6, ST1, CO4-CO6; TT6.

## Bloat guards (16 Dec, uncommitted): `CQL-session-prompts/39-bloat-guards/BRIEF.md`
- `profile.py --write-budget` only lowers (`--raise A --reason T`); lints `art`, `savedkeys`, `unused` (allowlists
  in `prereview.py`); `tools/space.py` (4.6 GB, 21 rounds over 50 MB); workflow.md "Keeping it lean"; `..\CLAUDE.md`.
- Removed (the user's OK): the Title knots idea, `F.knots`, `L.knots`, TitleKnot.tga; goldens lose 2 hidden
  textures only; budget lowered. In game: `/cql check` all pass shut and open, no error. Kept: test hooks; `schema`.

## Tracker click (16 Dec, uncommitted)
- Slot = the game's canvas (697 x 465), the map at the window's Scale; refresh only if the view doesn't fit (presize
  gone); OpenQuest picks before showing; no 946; goldens redone. In game: 33-51 ms (was 92-140); 90% ok. Not: combat.

## Next
- The user's review of all of Map mode. Codex's cleanup inspection is still owed. Push only when asked.
