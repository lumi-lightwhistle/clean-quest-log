# Decisions: the gold a quest gives

## Round 77 (built 24 Dec 2026)
The user, on Villains of Darrowshire: "investigate to see whether it's possible for you to show the how much gold a quest gives, and
in the reward section … If we do, then how could we display that information?" Drawn over the game's own render. Then "I like A for
both in the rewards view and in the under the chain", every state of the foot asked for, "especially whenever it's at its busiest",
and, those seen: "Build it as drawn".

**The picks**
- **Under the chain** (1A, `Tray.lua`): the gold at the right end, no label. The whole chain's, on the experience's line, or beside one
  reputation at the maximum level; several reputations there: "and 3 more" goes to a second line, beside the gold. Neither: "The whole
  chain" and its gold (no foot before).
- **An item at the end**: the last quest's own gold, not the chain's: beside "Final reward" a total reads as that quest's. Three icons or
  more leave the two no room: the gold takes the label's place, no icon goes. It pays nothing: no gold there.
- **Rewards** (2A, `TrayLists.lua`): "Gold", "4g 11s 25c in all", after Items: a line a quest that pays, finished green, yours gold, to come
  grey. A+: the finished steps in one line, "15 steps done", only when all of them won't fit the panel.
- **A step on the page**: its gold in the medallion, beside its experience.
- Passed over: a line of its own (1B), medallions (1C), a coin picture (1D); a total with a bar (2B), gold and reputation quest by quest
  (2C). Not on the quest list's rows: their XP was taken off (`list.md`).

**My calls**
- A hover on the gold: the whole chain, earned so far, still to come (told with 1A, not drawn).
- `Data/QuestGold.lua` asks for a chain's quests together and draws once, when all have answered or after 3 seconds.

## Other classes' quests left out of a chain (24 Dec 2026)
Found in the game on An Earnest Proposition, one version a class. The user: "it says the very first step, I have 1, 2, 3, 4, 5, 6, 7, 8,
9 iterations of the exact same quest … Is that an edge case you need to handle for any other quest at all?" It was in 14 of some 595
chain families, and in their experience, reputation and items. Asked whether to hide them: "Hide them".
- `Logic.ClassOK` (`Data/ChainRules.lua`), beside the faction's: Questie's `requiredClasses`. The quest the chain is asked for always
  stays. In game: 65 rows to 29, one a step; no other chain in the log changed.
- It narrows "always have the visibility for all quests in the chain" (`chain.md`) to those you can do.

## A quest's versions are one row (24 Dec 2026)
The Great Masquerade is two quests in the game, one from each giver, and you can do one; both were listed and paid. The user asked
"what causes them, and whether it's an issue or not", then: "Make the fix".
- `oneVersion` (`Data/ChainRules.lua`): a step's quests of one name that Questie's `exclusiveTo` says rule each other out. Kept: the open
  quest, else the one in your log, else the one done, else the first. A quest with versions and no other step has no chain (Camping 101).
- One name alone isn't enough: Beached Sea Turtle's five are separate quests, each a row and each paid. So a few versions Questie doesn't
  mark still repeat (The Treasure of the Shen'dralar; a druid's and a shaman's in An Earnest Proposition's chains).
- In game: Drakefire Amulet 17 rows to 16, Stormwind 1,169 to 969, 16g 68s 1c; no step in the log is listed twice.
