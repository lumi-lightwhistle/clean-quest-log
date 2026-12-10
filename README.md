# Clean Quest Log

A quest log for WoW Forever. Press L and it opens in place of the game's own log: your quests on the left, the
selected quest on a parchment page on the right, an XP bar along the bottom, and a drawer at the side with the
quest's chain.

## What it shows
- **The list:** your quests by zone, in their level colours, with a mark on those ready to turn in, a count, and a
  search box. Click a zone to fold it. Up and Down move through the list while the pointer is over it.
- **The page:** the quest's title, objective and goals, where to turn it in, its description and its rewards.
- **The XP bar:** your XP, how much the quests ready to turn in will add, and what is left to the next level. Hover
  it for the numbers.
- **The chain drawer:** every step of the quest's chain, where each one starts and ends, what it gives, and the XP
  across the chain. "Show on map" opens the world map at the place. Open it with the tab on the window's right edge.
- **The buttons:** Abandon (asks first, and names any quest items it would destroy), Track, Share (in a group, when
  the quest can be shared) and Close.

## Keys and commands
- **L** or `/cql`: open or close the window. Drag the title to move it.
- **Esc:** closes the abandon question first, then the drawer, then the window.
- `/cql check` and `/cql check <questID>`: a self-check that prints to chat, for bug reports.

## The look
The cog in the toolbar opens a menu of 19 small touches in two groups, "Inside the window" and "Frame and toolbar",
all on at first. Untick any you don't want; "Turn all on" brings them all back.

## Works with (all optional)
- **Questie** (with QuestieDB): turn-in places, quest chains and Show on map. Without it the page has no turn-in
  line and the drawer's tab is greyed.
- **Spoken** (with Spoken_Quests): a Read aloud button beside the quest's title when Spoken has audio for it.
- **Clean Quest Tracker:** clicking a quest there opens it here.
- **Kerzo:** it replaces the same window, so turn it off. If both are loaded, Clean Quest Log says so once in chat
  and the L key goes to whichever add-on claimed it last.

## Install
Put the add-on in `World of Warcraft\_forever_\Interface\AddOns\CleanQuestLog\` (the folder must be named
`CleanQuestLog`) and restart the game. Interface 16001.

Settings are saved in `CleanQuestLogDB` (the touches and the window's place, for the account) and
`CleanQuestLogCharDB` (folded zones, the selected quest and the drawer, per character).
