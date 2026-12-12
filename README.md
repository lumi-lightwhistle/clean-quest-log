# Clean Quest Log

A quest log for WoW Forever. Press L and it opens in place of the game's own log: your quests on the left, the
selected quest on a parchment page on the right, an XP bar along the bottom, and a pane at the side with the
quest's zone map and chain.

## What it shows
- **The list:** your quests by zone, in their level colours, with a mark on those ready to turn in. Its header has
  two tabs, All (with the count) and Ready (only the quests ready to turn in), a search box, and a − / + button that
  folds or opens every zone. Click a zone to fold it. Up and Down move through the list while the pointer is over it.
- **The page:** the quest's title, objective and goals, where to turn it in, its description and its rewards.
- **The XP bar:** your XP, how much the quests ready to turn in will add, and what is left to the next level. Hover
  it for the numbers.
- **The map pane:** open it with the Map button in the page's header (or the page's "Turn in" line). At the top, the
  quest's zone on the game's own map with Questie's pins: where to kill, loot or use things, and where to turn in;
  click a pin to see it in the tray below. The − button folds the map to a strip. Under it, the quest's chain (every
  step, where each one starts and ends, what it gives) and "Where to go": each objective and the turn-in.
- **The buttons:** Abandon (asks first, and names any quest items it would destroy), Track, Share (in a group, when
  the quest can be shared) and Close.

## Keys and commands
- **L** or `/cql`: open or close the window. Drag the title to move it.
- **Esc:** closes the abandon question first, then the map pane, then the window.
- `/cql check` and `/cql check <questID>`: a self-check that prints to chat, for bug reports.

## The look
The cog beside the close box opens a menu of 17 small touches in two groups, "Inside the window" and "Frame and headers",
all on at first. Untick any you don't want; "Turn all on" brings them all back.

## Works with (all optional)
- **Questie** (with QuestieDB): the map and its pins, turn-in places and quest chains. Without it the page has no
  turn-in line and the Map button is greyed.
- **Spoken** (with Spoken_Quests): a Read aloud button beside the quest's title when Spoken has audio for it.
- **Clean Quest Tracker:** clicking a quest there opens it here.
- **Kerzo:** it replaces the same window, so turn it off. If both are loaded, Clean Quest Log says so once in chat
  and the L key goes to whichever add-on claimed it last.

## Install
Put the add-on in `World of Warcraft\_forever_\Interface\AddOns\CleanQuestLog\` (the folder must be named
`CleanQuestLog`) and restart the game. Interface 16001.

Settings are saved in `CleanQuestLogDB` (the touches and the window's place, for the account) and
`CleanQuestLogCharDB` (folded zones, the selected quest and the drawer, per character).
