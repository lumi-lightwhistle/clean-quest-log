# Quirks: the quest log's data, items and rewards, abandoning

What this client does that you wouldn't guess, seen in game or read in its code. Add facts here, each with its day; the other
topics are beside this file.

## The log
- Collapsed headers do **not** hide quests from `C_QuestLog.GetInfo`; `GetQuestLogRewardXP(id)` works without selecting the
  quest; `GetQuestLogRewardMoney(id)` too, 0 until its data is in.
- A quest's level can read differently now and then (95924: one 58 among 60s; rare). The game's log prints
  `GetInfo(i).difficultyLevel`; the model holds it till the player's level changes (17 Dec; `Snapshot.lua`).
- `GetQuestDifficultyColor` isn't a quest's colour: at 60, 57 is yellow, a quest of 57 green (QuestColors.lua).
- Some quests have one "log" objective that repeats the objective sentence; the page leaves such a goal out.
- The tracking limit: `Constants.QuestWatchConsts.MAX_QUEST_WATCHES`; its red line: `OBJECTIVES_WATCH_TOO_MANY` (24 Dec).
- **Inside a dungeon the zone's name follows the ground** (1 Jan 2027; from the game's tables, the fix works in game): `GetSubZoneText`, `GetRealZoneText`
  and `GetZoneText` are the area you stand on. The Shaper's Terrace (map 3001) holds a leftover "Excavation Site - Bael Modan" (area 16619) beside
  its own (16667): likely why Clean Quest Tracker lost it in parts. `GetInstanceInfo` is the same all through, so `ns.HereNames` asks it
  first (in the world: kind "none"). Its names are the Map table's; the log's, the AreaTable's, differ for 18 of 54 in some language
  ("Deadmines", "The Deadmines"): `INSTANCE_AREAS`.
- No `GetFactionInfoByID`: use `C_Reputation.GetFactionDataByID` (13 Dec; `Data/Faction.lua`).

## Items and rewards
- **A quest's choose-one items can be missing after a /reload** (22 Dec; `Data/Details.lua`), in Blizzard's log too.
  The client lists them as the interface loads, without the items it holds no data for:
  `GetNumQuestLogChoices` says 0, or 2 of 4, with `HaveQuestRewardData` true (every item listed is loaded). It drops
  unused item data in about 8 s, so each /reload differs. Accepting a quest brings them all back at once,
  not a hand-in, waiting, selecting, a zone, `RequestLoadQuestByID` or loading the items. Fixed rewards are always
  listed. The page reads afresh at each opening, adding what QuestieDB has.
- **The game says what any quest gives, in your log or not**, once `RequestLoadQuestByID` has brought its data: `GetNumQuestLogChoices(id, true)`,
  `GetQuestLogChoiceInfo(i, id)`, `GetNumQuestLogRewards(id)`, `GetQuestLogRewardInfo(i, id)` are that quest's, not the selected one's. Measured
  28 Dec 2026, some 800 quests with a choice:
  - **`QUEST_DATA_LOAD_RESULT` comes before the quest's items.** At the event: 0 choices, one of each thing. The choices are there a frame after
    `HaveQuestRewardData` turns true, up to 0.2 s later; no event says so reliably. Use `ns.OnQuestData`.
  - **An item without its name says amount 1.** The game lets go of unused items: a minute later the amounts of 567 of 800 read 1 again.
  - **No choices of a quest it has on disk from an earlier session** (`Cache/WDB/enUS/questcache.wdb`), the fault above. Nothing found brings them back
    for a quest that isn't in your log: asking again, loading its items first, a link or tooltip, accepting another quest.
    What is asked for today is on disk at the next start. With that file renamed (the game shut) they were all there at the next start.
  - **It can leave out some or all even fresh from the server**: 96982 listed 2 of 3; 38 of 731 listed none when 24 were asked at a time (shared items).
    So a short list proves nothing. All of your log's are whole once you accept a quest.
  - A few quests (8193, 94355, 96404, 96414, 96415) get items from elsewhere, 0.1 to 0.3 s after the event; for 96404 and 96414
    `HaveQuestRewardData` stays false though the choices are listed.
  - Choices aren't filtered by class. What the add-on does about all this: `docs/decisions/quest-rewards.md`.
- **That file has the choices all the same**: written when the game is shut, thrown away at each new version of it, one record a quest, as the
  server sent it. `tools/quest_choices.py` reads it. An add-on can't.
- Item names come late, even after `Item:ContinueOnItemLoad`: there by `GET_ITEM_INFO_RECEIVED` (22 Dec; `Core/Items.lua`).
- GameTooltip: after `SetItemByID` on an item the client doesn't have, the tooltip stays empty and ignores a following
  `SetText` (`ClearLines` doesn't help) until `SetOwner` is called again (15 Dec). Not seen 27 Dec: six items the
  client didn't have each said "Retrieving item information" at once and the game filled them in itself, one in 29 ms.
- **A first hover's freeze isn't the item loading** (timed in game, 27 Dec): the game's own part of an item tooltip is under 1 ms, and items asked
  for once were all still there 81 s on, untouched. It was ForeverLevelingBiS ranking all gear inside the first item tooltip after a /reload
  (121 ms for the hover), and again for each way to hold weapons (109 ms), the comparison tooltips' too. `App/Ahead.lua` has it done after
  login: 17 ms each then. It ranks again after your gear changes: the next hover is slow once more. Every hover: 7 to 12 ms, nearly all of it
  other add-ons' lines, on the item and on the comparison tooltips. With ForeverLevelingBiS off: the first
  hover 21 ms without the login step (ForeverDungeonJournal gets ready in it), 9 with; the step itself 4 to 7 ms a tooltip, about 30 in all.
- **`GetQuestLogItemLink(kind, i)` takes no quest**: it is the selected quest's (`C_QuestLog.SetSelectedQuest`), and the log puts the old selection back
  after each read. Auctionator (361) asks it on every `SetQuestLogItem` tooltip, whatever quest that was given: no price, or another item's. On
  `SetItemByID` it goes by the ID (30 Dec; `Core/Items.lua`). In game the selected quest was 0 and the link nil.
- **The quest log's item tooltip has no Sell Price line**, the item's own has: the only difference on four rewards read in full (30 Dec).
- **No global `GetCoinTextureString`.** Use `C_CurrencyInfo.GetCoinTextureString` (present), or `GetMoneyString`.
  `ns.MoneyText` in UI/Page/PageRewards.lua does this.

## Abandoning
- The old globals `AbandonQuest`, `SetAbandonQuest` and `GetAbandonQuestItems` are nil: only `C_QuestLog.*` (`/cql check`, 15 Dec).
  `QuestMapQuestOptions_AbandonQuest` exists at startup (`Blizzard_WorldMap` isn't load-on-demand). StaticPopup runs a dialog's
  OnAccept while the dialog is still shown. Spoken_Quests also post-hooks `C_QuestLog.AbandonQuest`.
- The micro menu's "!" button opens the world map with the game's quest list; right-click a quest -> Abandon Quest
  shows the game's own confirmation (StaticPopup, Yes / No); closing the map closes it too. Don't press Enter while
  a game popup is up (click the chat box first).
- `StaticPopup1:GetPoint()` is TOP, UIParent, TOP, 0, -135 at scale 1: `L.pop.top` = 135.
