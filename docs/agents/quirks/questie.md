# Quirks: Questie and QuestieDB

What they do that you wouldn't guess (BUILD-NOTES, M3 and "After M3"; later facts have their day). Add facts here.

- Questie gives some quests object finishers / givers only (79008: 2 objects, first 415106; its step 2 "Stepping
  Stones"): `Logic.FirstPlace(by, place)` takes the first NPC, else the first object; items have no place.
- The bridge (`Data/Questie.lua`, `Q.Lib`) asks QuestieDB for its public API by our name (`GetLibQuestieDB(5, "CleanQuestLog")`; its
  global `LibQuestieDB` is to go away) and, refused, uses Questie's internal module: the same data. `/cql check` prints which, and
  a refusal's words. QuestieDB packs a row with no gaps as a list (1.1.16), any other as a map.
- Still internal (no public equivalent): Questie's `ZoneDB:GetUiMapIdByAreaId` (Show on map, zone names fallback)
  and `QuestXP:GetQuestLogRewardXP` (chain XP). If they break: no Show on map / no XP sums, nothing else.
- An object's zone is Questie's, which can differ from the zone the log files the quest under (79008's turn-in
  object is in The Barrens; the log files the quest under Westfall).
- `Questie.Turnin` returns nil until Questie is ready (nothing half-loaded is cached). Questie says when it is
  (`Questie.API.RegisterOnReady`, asked at login: `Q.WhenReady`): `Q.BecameReady` drops every cache and has it all drawn once.
- "A Dark Threat Looms": all 7 steps share the title, so they merge into one "1-7." row (PLAN 4.11 line 400).
- Questie knows a dungeon quest's floor (ZoneDB), never its spot: in BRD 0 of 104 NPC spawns have x, y (all -1, -1)
  (12 Dec).
- QuestieDB gives the header faction 469 "Alliance" a share of every capital's reputation: leave out header factions
  with no standing (13 Dec; `Data/Faction.lua`).
- A quest's `zoneOrSort` is its log header, not where you go: use the objectives' spawns and trigger areas, then the
  NPCs' zones (13 Dec; `Q.StepPlaces`).
- 225 of 5,338 QuestieDB objectives open with "<Giver> wants you to" (or needs / would like / wishes); the step line
  drops it (14 Dec; `DrawerRules.lua`).
