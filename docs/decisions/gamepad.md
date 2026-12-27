# Decisions: the controller

The log with a controller, where the game's controller interface is on (`InputUtil.IsGamepadUIEnabled`). Pictures and the overview of all the
game's own log does with one: round 83, sent in the chat on 27 Dec 2026.

## Asked for and picked (round 83, 27 Dec 2026)
The user: "do a full overview of gamepad mode for the clean quest log. Ensure that anything that Blizzard's UI can do surrounding the quest log that it
has, that we facilitate all of those avenues along with our own. But it's the baseline. I'm interested to see what you would come up with." Then, to
the design as pictured: "Build it".
- Everything the game's log does with a controller works here, on the same buttons; ours are only on those its log leaves free.
- No second look for it: the same window, with the game's own pointer, a strip of prompts under it, and the button's icon by what it presses.
- Nothing of it without the controller interface; with a mouse there no pixel is changed.
- One setting, seen only with a controller: "Use the game's quest log" (`padStock`), Settings > Window.
- For the mouse too: "Track all" and "Untrack all" in a zone's menu.

## The buttons
| | List | Quest | Chain | The game's map |
|---|---|---|---|---|
| A | open the quest, fold the zone | press what it is on | show that step | the game's |
| B | end the search, close | back to the list | back to the quest | back to the log |
| X | focus | focus | | the game's |
| Y | the menu | the menu; on a reward its own | | the game's |
| Up, Down | line by line, then the header and the title bar | goals, people, rewards, buttons | step by step | the game's |
| Left | the map | the chain, else the map | the map | |
| Right | who else is on the quest | what is beside it | the quest | back to the log |
| LB, RB | zone by zone | the quest before, after | Quest chain, Rewards | the game's |
| Right stick | scroll | scroll | scroll | zoom |
| View | search | the game's | the game's | the game's |

- Over the log: a menu, a question, sorting and the settings have the pointer while they are open. Sorting: A picks up and puts down, B puts it
  back. Settings: Left and Right change, A flips or presses, X undoes, LB and RB turn the page, B is Done.
- The triggers and Menu are always the game's: they step from window to window and open its own.
- Our calls: the menu's words stay the log's own ("Share quest", "Link in chat") where the picture had the game's; "Link in chat" is off unless a chat
  box is open (`quirks/gamepad.md`).

## A fight
Add-ons can't have the controller in one. Open as it starts: the log stays to be read, the pad goes back to the game, and comes back to where it
was. Asked for in one while shut: the game's own log, which the controller can use (`App/Redirect.lua`).

## How it is made
- The game gets one plain frame of ours and one button that lies on what the pointer is on (`PadHand.lua`); it never sees the log's frames.
- What can be gone to is found, not listed (`PadStops.lua`): whatever takes a click or explains itself, so a new button is reached with nothing more
  done. `padSkip` on a frame: never gone to (it is pressed through what holds it); `padOut`: gone to, though it is no part of what holds it.
- test_pad walks every part and every settings page and fails on what the D-pad can't come to.

## Seen in game (27 Dec 2026)
By presses sent to the pad's own scripts, not a real controller: list, menu, page, goal lit on the map, chain, abandon question (B), search, settings;
the controller back after chat; the game's own state untainted; no errors; the mouse's window as before.
Not seen: a real controller's press (Left through to the game's map in one go, Right and B back, the right stick, a held D-pad), a fight.
The user has no controller and chose to release without that test ("I'll just trust you", 27 Dec 2026): 1.1.0's notes say so and ask players to tell us.
