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
- Item names come late, even after `Item:ContinueOnItemLoad`: there by `GET_ITEM_INFO_RECEIVED` (22 Dec; `Core/Items.lua`).
- GameTooltip: after `SetItemByID` on an item the client doesn't have, the tooltip stays empty and ignores a following
  `SetText` (`ClearLines` doesn't help) until `SetOwner` is called again (15 Dec).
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
