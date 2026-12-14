# Status

The hand-over between sessions: 3 KB at most, lines of 160 characters at most. Updated 14 Dec 2026.

## Now: Map mode (branch `feat/map-mode-mm1`, not pushed). The plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md`
- MM1 (77e210c): Map mode's boxes (map 701 x 467.33, panel 330), grip, cog radios.
- Option B (37732ea, the user's pick): Blizzard's own `WorldMapFrame` docked in the map slot (`UI/Frame/MapDock.lua`,
  `MapDockWatch.lua`), opened only through `C_Map.OpenWorldMap`; no zoom, minimise or quest-panel calls from here (each
  taints the map: `docs/decisions.md`, last section, three open deviations). No map: the slot says so.
- MM2 (e19934e): the chain over the map (`UI/Frame/MapChain.lua`): drawer by the list / far edge / Quest | Chain tabs,
  the chain button, "No chain"; over the map via `F.mmOver` on UIParent (quirks).
- LR (14 Dec, the user): Lumi's mode removed; Map mode is the one layout (decisions.md, last entry). Suites drawer,
  widths, height and map went; places is new (the kept map data tests). The perf budget was rewritten for Map mode:
  most actions cheaper; a chain pick 722 -> 1062 widget calls and a page wheel 45 -> 79 dearer (the drawer re-sizes).
- MM3 (the looks): cog > Map mode options > Quest list (Ours / Blizzard's bars: zone bars, POI, goal rows), Quest page
  (Ours / Blizzard's details: no drop cap or rules), Rewards (Ours / Blizzard's block / + the chain's end), Rewards
  place (end of the page / pinned at the foot; greyed with ours). Client atlases only (probed). Checked in game.
- MM4 (the map options): our marks on Blizzard's canvas (`UI/Frame/MapMarks.lua`, at the game's quest-blob frame level):
  only the game's own quest area (where it has one: Forever's newer quests; classic ones have none) or pins only; list
  hover shows the hovered quest's area; zoom is a greyed line. Our rings / glow / dimmed others removed (the user).
  Open: the pick's area doubles when it is also the game's super-tracked quest (both draw). Checked in game.
- Swap (b28d91a): Where the picked quest goes: Split panel (default) / Swap (Blizzard): the quest replaces the list,
  Back (or Esc) returns. Checked in game.
- XP bar: the game's look (H1 + N1), no crest (decisions.md, last). Checked in game.
- Not checked in game yet: combat with the map docked, a tracker opening the quest panel while docked, a dungeon
  quest docked, the row menu's "Show quest chain", the cog radios by hand.

## Next (same branch, one commit each)
- MM5 (14 Dec, in game): both sides; chain near / far / tab; every look; Swap and split; a chained quest (93), a
  no-chain one (79362) and a dungeon one (Gnomeregan); /cql check all pass, lastError nil. Settings put back after.
- MT (the user, 14 Dec): the cog regrouped (Layout, Look, Quest chain, Map, Questie, Quest list; two-choice settings
  are checkboxes, saved values unchanged); a list hover glows the quest's spawns (Questie's data), skipped where
  Questie's always-glow already lights its focused quest; Questie section only with Questie. Checked in game: the
  menu groups, the glow on a real hover; not the skip (no Questie focus set; offline tests only).
- Next: the user's review of the whole of Map mode; Codex's cleanup inspection (owed); push only when asked.
