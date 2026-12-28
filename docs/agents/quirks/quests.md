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
- No `GetFactionInfoByID`: use `C_Reputation.GetFactionDataByID` (13 Dec; `Data/Faction.lua`).

## Items and rewards
- **A quest's choose-one items can be missing after a /reload** (22 Dec; `Data/Details.lua`), in Blizzard's log too.
  The client lists them as the interface loads, without the items it holds no data for:
  `GetNumQuestLogChoices` says 0, or 2 of 4, with `HaveQuestRewardData` true (every item listed is loaded). It drops
  unused item data in about 8 s, so each /reload differs. Accepting a quest brings them all back at once,
  not a hand-in, waiting, selecting, a zone, `RequestLoadQuestByID` or loading the items. Fixed rewards are always
  listed. The page reads afresh at each opening, adding what QuestieDB has.
- **The game says what any quest gives, in your log or not**, once `RequestLoadQuestByID` has brought its data (28 Dec: most in 3 s, all in
  10 s): `GetNumQuestLogChoices(id, true)`, `GetQuestLogChoiceInfo(i, id)`, `GetNumQuestLogRewards(id)`, `GetQuestLogRewardInfo(i, id)` are
  that quest's, not the selected one's. **But no choices of a quest it has on disk from an earlier session** (`Cache/WDB/enUS/questcache.wdb`),
  the fault above: 41 quests over 3 /reloads, 17 with none each time, all 17 on disk; 24 whole, 22 of them not. Never a part of a list.
  Nothing found brings them back for a quest that isn't in your log: not accepting a quest (84199, one try), nor, 20 quests, 0 of 5 each:
  `C_TaskQuest.RequestPreloadRewardData`, loading its items and then either request, a "quest:" tooltip.
  With that file renamed (the game shut) the same quest listed both of its choices at the next start.
  What is asked for today is on disk at the next start: `Q.GivesOf` keeps the longest list it gave (`db.questGives`).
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
