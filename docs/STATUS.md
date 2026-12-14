# Status

The hand-over between sessions: 3 KB at most, lines of 160 characters at most. Updated 14 Dec 2026.

## Now: Map mode (branch `feat/map-mode-mm1`, not pushed). The plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- MM1 (77e210c): Map mode's boxes (map 701 x 467.33, panel 330), grip, cog. Option B (37732ea): Blizzard's own
  `WorldMapFrame` docked (`UI/Frame/MapDock*.lua`), opened only via `C_Map.OpenWorldMap`; no zoom, minimise or
  quest-panel calls from here (taint: `docs/decisions.md`). MM2 (e19934e): the chain over the map (`MapChain.lua`).
- LR (7e8822b, the user): Lumi's mode removed; Map mode is the one layout. Perf budget rewritten (a chain pick
  722 -> 1062 widget calls, a page wheel 45 -> 79; most actions cheaper).
- MM3 (eecf463): the looks: Blizzard's list bars, details, rewards block (+ the chain's end), pinned or in the flow.
- MM4 (ecc6e6a, ec0a9cb): `UI/Frame/MapMarks.lua` at the game's quest-blob level: the pick shows only the game's own
  area (classic quests have none); our rings / dimmed others removed (the user). The pick's area doubles when it is
  also the game's super-tracked quest. Swap (b28d91a): the quest replaces the list, Back / Esc returns.
- MM5: every setting in game on a chained, a no-chain and a dungeon quest, both sides; /cql check all pass.
- MT (e506a8f, the user): the cog regrouped (Layout, Look, Quest chain, Map, Quest list; checkboxes for two choices).
- MA (the user): one "Show quest areas with: Questie / Blizzard / Both" for the pick and the hover alike (Questie =
  our glow on its spawns, the default with Questie; Blizzard = the game's area, the only one without); never doubles
  Questie's glow or the game's super-tracked area. Checked in game: all three. Without Questie the map isn't moved.
- Not checked in game: combat with the map docked, a tracker opening the quest panel while docked, Up / Down.

## Next
- The user's review of the whole of Map mode. Codex's cleanup inspection is still owed. Push only when asked.
