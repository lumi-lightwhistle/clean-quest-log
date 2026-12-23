# Decisions: linking a quest in chat

## Any quest the window names links (23 Dec 2026)
The user: "allow any kind of like a quest that we have in our quest log, no matter where, to allow us to shift click it and
link it in chat, such as in the quest chain, etc. You know, I should be able to shift click on one of those and link it to
chat."

Built: the game's chat-link click (`IsModifiedClick("CHATLINK")`: shift unless the player bound another key) with a chat box
open puts the link in it and does nothing else. One path, `ns.LinkClick` (`Data/QuestActions.lua`); words on a frame of
ours: `ns.LinkNames`. Suite chatlink. No setting, no new look. With no chat box open: the next section.

- **The list**: a quest's row (a search's results and your zone's rows too), its party pill, its quest icon, its tick box.
- **The chain**: every step, finished, yours or to come; a folded one once the line is open.
- **The chain's header**: on "Next" and its name, that quest; anywhere else on it, the quest whose step it says.
- **The Rewards view**: each step's name.
- **The page's title**: your quest, or the chain's step in its place.
- **The abandon popup**: its words.
- **The map's icons**: Questie's and the game's link by themselves; ours leaves the click to them.

Not, as there is no one quest to link or nothing to click: "9 steps done", the places' names, the turn-in and giver (people),
the goals, tooltips (the XP bar's, the party's), the map highlight's label and the small map (they take no mouse).

## No chat box open: the quest chain opens one (23 Dec 2026)
The user: "Shift clicking, even if your chat box isn't open, I think it should populate that." "Specifically here, I mean
around the quest chain area, not the actual quest list page, because I know the quest list page does that combination for
tracking and untracking." "For example, shift clicking on my clean quest tracker will populate in the chat. If I right click a
quest in my quest list and I click on link in chat, it opens up the chat and puts it in."

- **The chain's steps, its header and the names in Rewards**: a chat box opens with the link in it, as the row menu's "Link in
  chat" and Clean Quest Tracker do. A plain click still picks the step, or shows and hides the chain.
- **The list** (rows, icons, tick boxes): shift-click tracks and untracks, as before.
- **The page's title and the abandon popup**: nothing, as before.
- In game 23 Dec: "looks good". Not said: a link of a step not in the log, clicked in chat.
- The game itself mostly wants a chat box open (items, its quest log and tracker); a few clicks open one (the PvP rating's).

## The link
- In the log: the game's own (`GetQuestLink`).
- Not in the log (a chain's step done or to come): `GetQuestLink` has none, so the link Questie writes on Forever:
  `|cffffff00|Hquest:<id>:0|h[<name>]|h|r`. Its authors checked it in game (`Questie/Modules/QuestLinks/Link.lua`): at level 0
  the game colours it, it can be linked on and General and Trade keep it; at any other level they strip it.
- The name is the game's, else Questie's. Neither knows the quest: no link is made up, and the click does nothing.

## My calls
- The focused quest's icon links too. The game's own icon stops focusing there before it looks for the link.
- The tick box links too (it tracked or untracked, whatever was held).
