# Clean Quest Log

A quest log for WoW Forever. It opens in place of the game's own log, with the game's world map docked beside it:
your quests in a panel at the map's side, the quest you pick on a parchment page, its chain over the map, and an XP
bar along the window's foot.

## What it shows
- **The map:** the game's own world map, docked in the window. The quest you pick shows its area there (the game's
  own, Questie's spawn glows, or both: a setting).
- **The list:** your quests by zone, in their level colours, with a mark on those ready to turn in, the track tick
  and the game's focus. Its header has All / Ready, a search box and a button that folds or opens every zone. Up and
  Down move through the list while the pointer is over it.
- **The page:** the picked quest's title, goals, where to turn it in, its description and its rewards, with Abandon,
  Track and Share. It sits under the list, or takes the list's place (a setting); then Back or a right-click brings
  the list back.
- **The quest chain:** for a quest in a Questie chain, every step over the map with your place in it, how many of
  your party are on each step, and tabs for the chain's overview, route, rewards, and XP and reputation.
- **The XP bar:** your XP and what your quests ready to turn in will add. Hover it for the numbers.

## Keys and commands
- **L**, **M**, the quest tracker, "View in quest log" and Questie's links open this window. `/cql` opens or closes
  it.
- **Esc** closes the whole window at once.
- The cog, or `/cql options`, opens the settings: General, Animation, Sounds, Map, Quest list, Quest page, XP bar
  and Quest chain.
- `/cql check` and `/cql check <questID>`: a self-check that prints to chat, for bug reports.

## Works with (all optional)
- **Questie** (with QuestieDB): quest chains, turn-in places and its quest areas on the map. Without it there are no
  chains, and the map shows only the game's own areas.
- **Spoken** (with Spoken_Quests): a Read aloud button beside the quest's title when Spoken has audio for it.
- **Clean Quest Tracker:** clicking a quest there opens it here.
- **Kerzo Classic Quest Log:** it replaces the same window, so turn it off. If both are loaded, Clean Quest Log says
  so once in chat.

## Install
Put the add-on in `World of Warcraft\_forever_\Interface\AddOns\CleanQuestLog\` (the folder must be named
`CleanQuestLog`) and restart the game. Interface 16001.

Settings are saved in `CleanQuestLogDB` (the settings and the window's place, for the account) and
`CleanQuestLogCharDB` (folded zones, the selected quest and whether its chain is open, per character).
