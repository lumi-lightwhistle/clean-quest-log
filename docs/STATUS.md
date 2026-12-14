# Status

The hand-over between sessions: 3 KB at most, lines of 160 characters at most. Updated 14 Dec 2026.

## Now: Map mode (branch `feat/map-mode-mm1`, not pushed). The plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- MM1 (77e210c): Lumi's mode and Map mode, one window re-laid out (map 701 x 467.33, panel 330), grip, cog radios.
- Option B (the user's pick): Blizzard's own `WorldMapFrame` docked in Map mode's map slot (`UI/Frame/MapDock.lua`,
  `MapDockWatch.lua`). Opened only through `C_Map.OpenWorldMap` (the game's own WORLD_MAP_OPEN); the dock only moves,
  sizes, re-strata's and hides the map's border/blackout; Blizzard's NavBar sits in our band. A pick sets the quest's
  zone. No zoom, no minimise, no quest-panel calls from here: each taints the map (`docs/decisions.md`, last section,
  has the three open deviations). Fallback: today's drawn map (no WorldMapFrame / the map never opens); no chips in
  Map mode. Goldens unchanged by the dock.
- Checked in game (14 Dec, after /reload): docks windowed and maximised (no blackout), every map value secure after
  docking, a pick, closing (X, Esc), M while docked (note, click reopens), M afterwards (the game's map in its own
  place), our maximise, side left and back, Lumi's mode unchanged, `/cql check` all pass, `lastError` nil.
- Not checked in game: combat with the map docked (the user played a while with it, no error seen), a tracker opening
  the quest panel while docked, a dungeon quest docked.

- MM2: the chain over the map (`UI/Frame/MapChain.lua`): drawer by the list / far edge / Quest | Chain tabs, the map's
  chain button, "No chain"; over the map via `F.mmOver` on UIParent (a child can't draw above its window's strata,
  `docs/agents/quirks.md`). Checked in game 14 Dec: all three places, both sides, no chain, the page's chain line,
  the button, `/cql check` all pass. Not checked: the row menu's "Show quest chain", the cog radios by hand.

## Next (same branch, one commit each)
- The user (14 Dec): remove Lumi's mode completely; Map mode is the only mode, layouts change within it. Do it first.
- Then MM3 looks, MM4 map options (adapted to Blizzard's map: zoom options are moot, say so), MM5 the full pass.
- Codex's final cleanup inspection is still owed (usage limit). Pushing: only when the user asks.
