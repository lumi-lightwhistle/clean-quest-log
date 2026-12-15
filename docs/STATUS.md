# Status

The hand-over between sessions: 3 KB at most, lines of 160 characters at most. Updated 15 Dec 2026.

## Now: Map mode (branch `feat/map-mode-mm1`, not pushed). The plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- MM1 (77e210c): Map mode's boxes (map 701 x 467.33, panel 330), grip, cog. Option B (37732ea): Blizzard's own
  `WorldMapFrame` docked (`UI/Frame/MapDock*.lua`), opened only via `C_Map.OpenWorldMap`; no zoom or minimise
  calls; the quest panel is only parked off-screen (taint: `docs/decisions.md`). MM2 (e19934e): the chain over the map (`MapChain.lua`).
- LR (7e8822b): Lumi's mode removed; Map mode is the only layout.
- MM3 (eecf463): the looks: Blizzard's list bars, details, rewards block (+ the chain's end), pinned or in the flow.
- MM4 (ecc6e6a, ec0a9cb): `UI/Frame/MapMarks.lua` at the game's quest-blob level: the pick shows only the game's own
  area (classic quests have none); our rings / dimmed others removed. The pick's area doubles when it is
  also the game's super-tracked quest. Swap (b28d91a): the quest replaces the list; Back/right-click return.
- Swap motion (15 Dec): none / fade / slide + presses; `F.listCtl`. In game.
- MA: "Show quest areas with: Questie / Blizzard / Both", pick and hover alike; no doubled glow. In game.
- XP bar (14 Dec): the game's look (H1 + N1), earned + ready only, Rested & ice + lime, glass top,
  posts / hairlines setting. In game.
- Grip (14 Dec): limits held, lean + settle, rod handle (GripRod.tga). In game.
- Edges (14 Dec): titles at the zone name; headers lifted 2.6; window 6.1 past the panes each side;
  Blizzard's nav bar and filter in the band at 0.875; title buttons cog, lock, max, X.
  Level (15 Dec): crumbs only, headers 28.47, grey C1 join, no Ready icon, title buttons 5.2 left. In game.
- Page picks (14 Dec): no caps, Compact, top 13, Even 16, slim hover bars, fade, ink cap, zone rule; in game.
  Rewards: medallions 24, pinned. Soft dividers, rep switch (15 Dec): not in game.
- Turn-in/chain lines, one Esc shuts all (`ns.Stack`) (14 Dec). In game.
- Focus (15 Dec): Blizzard's row (`RowFocus.lua`): icon focuses, tick box, chain; shift-click
  only tracks; menu Focus; rows indented; no zone rule; goldens redone. In game. Hover (`UI/List/RowInput.lua`): even
  brightness; kept through redraws, the wheel, icon/tick box; Swap's press is the list's, dropped on hide. In game.
- Settings window (15 Dec): the cog opens `UI/Options/` (CQT's style, docked right); scale,
  2 sounds, XP bar off, spacing. In game (not: map overlap at 120%).
- All roads (15 Dec): every way into the game's log (tracker, L, M, View in log, Questie) opens ours,
  map docked, the game's panel parked (`R.Route`, `MapDockPanel.lua`). In game.
- All committed 15 Dec (d508167 on); the list restructure steps 1-6 after it.
- Not in game: combat (all roads, settings rescale); Up / Down.

## Next
- The user's review of all of Map mode. Codex's cleanup inspection is still owed. Push only when asked.
