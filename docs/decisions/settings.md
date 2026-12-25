# Decisions: settings

The settings window, word for word: what it offers, how it shows it, everyone's first settings. Older windows (the cog menu,
the pages docked beside the log) are in `docs/history/decisions-archive.md`.

## Open deviations (BUILD-NOTES: reported, not "fixed")
- **Untested risk:** another session's review found that `MenuUtil.CreateContextMenu` taints gamepad-mode state in
  CleanQuestTracker; our cog menu uses the same call. Not tried here with the gamepad UI on.

## Every page drawn again as one window (rounds 78 and 80, 24 Dec 2026)
The user: "it looks like you're trying to cram a lot of stuff into a small space ... I don't want you to be limited by the size"; then, of
the first tries, "too chunky ... today is too compact and too crammed ... try and find a middle ground"; of side arms from a control to the
list: "too much garbage". Quest list: "go with A" (tabs along the top), "we'll lock that in". The rest: "I very much like the direction";
"Yes, build it with the parent sessions one above as well." Pictures: stills in the chat.

| Page | Its parts | Settings |
|---|---|---|
| General | | Quest list side, Window size, XP bar; two sounds |
| Theme | Theme | ten themes, each its own corner of the window; Buttons |
| | Quest names | four looks; then each of six kinds of quest: its number, its name |
| | Chain steps | Finished steps, Your step, Later steps: a colour each |
| Quest list | Background | five pictures, Emblem, Darkness; Open zones: Zone maps, Dungeon paintings, Darkness, Picture strength |
| | Zone headings | four looks, Strength, the mark (four, an icon or a word, by the name or at the right) |
| | Size and spacing | Compact, Standard, Roomy; the seven sizes |
| Quest page | | Page animation, Reputation, Reward choice box |
| Quest chain | | Chain position, Text under a step, Steps with text |
| Map | | Quest icons, Dim other quests |

- **One grid**: the pages' names along the top, a foot saying what the page does, Undo and Done, Reset; a setting is a row 76 high, its name
  over a grey note, the control at the right end, the light edge to edge. A page's parts are names along its top. A control with nothing to
  do is faint, its note saying what it needs.
- **Settings move aside, never the thing shown**: "I'd much rather it appear actually where it does appear". For Quest chain, Map and Chain
  steps the window is only as high as its rows, its foot staying put; the example chain has four steps, so all of it fits above.
- **Nothing here that the log has a control for**: "remove anything that we have an option for already in the UI ... sorting and pinning to
  the top ... and also auto open chains". Auto-open chains (the tick over a quest's page) and Current zone (the pin) are gone from here;
  your zone, once pinned, always stays at the top (`zone-first.md`).
- **Quest names in steps**: "what does level only mean?"; then "It's a lot just in your face ... have you ever heard of ... partitioning?"
  First one question, a look of four; "Choose colours" leads to one kind of quest at a time. How it works: `colours.md`, "Six kinds of
  quest".
- **Fewer clicks to a colour of one's own** ("It's quite a lot of clicks"): a click on a quest in the list picks its kind, from both of
  Quest names' pages; in Edit mode the quest, then the colour (`edit-mode.md`). Settings open on the part last used.
- **An example list** beside Background and Zone headings (`UI/List/ListSample.lua`), so each choice shows whatever is in the log. Not a
  click, fold, search or place in the player's own list is touched. Size and spacing is on their own, the size pointed at lit as tall as it
  is.
- **Every picture is a piece of the real list or window** at its real size, the backgrounds' excepted: all of the list, small.
- My calls: a side's emblem as one picture and three ways to stand it (the same nine saved values); a gap of 0 is lit 4 px high; the
  examples' levels follow the player's.
- Passed over for Quest list: six ready-made lists to pick from, a low shelf under the log, the list in the middle with its parts round it.
- Built 24 Dec; seen in game that day, two faults mended: the example quests' colours, Undo after the wheel's Cancel. Not seen there: another
  theme or own colours kept, a slider dragged, without Questie, a fight. `UI/Options/`: `OptionsWindow`, `OptionsTurn` (`K.Stack`:
  one of several things in one place), `OptionsRows`, `OptionsPages`, `PageTheme`, `PageNames`, `PageSteps`, `PageList`, `Swatches`,
  `ColorWheel`, `OptionsLight`, `OptionsShow`. Suites options, optionsview, pagetheme, pagelist, kinds.

## Fewer settings, shown on the log (round 66, 23 Dec 2026)
69 settings on ten pages became 35 on six: "Build recommended". Page: https://claude.ai/artifact/CgtK4w2drEkSdmsY7RpqWt. As it was built
then, and Quest list's two tabs (round 67): the archive. What of it stands:
- The window opens exactly over the map; one Esc shuts it with the log.
- **Pointing at a choice tries it on the log**, nothing saved; leaving puts it back; a click keeps it. Not tried: what would move the window
  or needs a click (Quest list side, Window size, switches, Page animation, the map's icons).
- **The log shows what a page is about**; the player's own view comes back after. Theirs too once they go on from it (a quest picked, Back);
  a quest that leaves the log meanwhile isn't that: their page comes back, on the next one.
- Save colours and Back to defaults show only once something is changed; a changed theme not in use has a dot (`colours.md`).
- Textures only where they matter: the list, its headings, an open zone, the reward choice box. The rest is fixed (`Logic.TEX_FIXED`).

## An example chain; no chain in a tab (24 Dec 2026)
"I didn't realize that there was an option for the chain position to be in a tab. Remove that"; and of the player's own chain beside the
page: "you're not actually able to see the changes ... is there not ... an example quest". The first build (seven steps): the archive.
- **Quest chain shows a made-up chain** (`Data/ExampleChain.lua`): you on step 2 of 4, two zones and a dungeon, so every choice changes
  something. The page beside it is that step's. Its steps can be clicked; its buttons, chat links and party are off; nothing is saved.
- **The player's own come back however it is left**: page, step, view, scroll, fold and the map as they had turned it.
- Without Questie: greyed, on their own quest. Edit mode's Quest chain: their own chain, else the example.

## The words (round 66, 23 Dec 2026; the names of 24 Dec)
"some settings aren't very intuitive ... do a review of copy ... making them like consistent"; "Yes, those copy changes are good." For any
new setting too:
- A label names its thing, never "it" or "its". One name for one thing, the log's own.
- A grey note under a setting says where it is seen or what it does. Pointing at one of the choices of Quest chain or Map changes the note
  to what that choice does; it comes back as the pointer leaves.
- Every slider is named; a size shows its real number (Height 20, 24 in Roomy).
- Footer, not foot; Blizzard, not "the game's". "Clicks and page turns" read better than its rewrite.
- Chain position says Left side and Right side; saved is still near or far from the list, so with the list on the left the two swap.
- "Point at a choice to try it. Click to keep it." stands at the foot where there are pictures.
- 24 Dec: Collections is Stone; Smooth, Plain; Zone map, Colour map; Old paper, Old map; Carved lines, Carved stone; Inside a zone, Open
  zones; Bar height, Height; Window scale, Window size; Step details, Text under a step; Steps with details, Steps with text; By difficulty,
  Softer, Level only and One colour: Full colour, Soft colour, White names, Gold names. Tried on readers who saw only the pictures.

## Reputation medallion off by default (17 Dec 2026)
The user, relayed: "Make the reputation medallion off by default." `db.repMedal`: true = on, unset = off (was unset =
on, false = off). Saves made before load as off (they could hold only false or nothing); Quest page > Reputation turns it back on. `page-rewards.md`, the reputation medallion setting.

## The user's own settings are everyone's first (23 Dec 2026)
The user: "Can you make my current settings in the game the default for everyone? First time loading this add-on. Such as
the strength, my quest list. And all that such." Their save was read and each setting that differed became the default:

| Setting | Was | Now |
|---|---|---|
| Show my current zone first, Stickied at top | off | on |
| XP bar, Dividers | Bronze posts | Hairlines |
| Quest chain, XP on each step | on | off |
| Quest list's background | Collections, Darker 20 | Deep book, Darker 15 |
| Foot of the list | Old scroll, Strength 100 | Scrolls, Strength 40 |
| Reward choice box | 100% | 110% |

- Checked with that save against an empty one: 58 settings, none different. The rest already were as they have them.
- What a player set by hand stays: a switch and a choice are saved as picked. XP on each step was always written down, so an
  older save keeps it. A slider left on its old default was never saved, so it moves to the new one.
- Not carried over, being answers and not settings: the map icons' first question, help tips seen, the window's place.
- Reset to defaults gives these too.

## Their settings again, the evening of 23 Dec 2026 (round 66)
The user: "make what I have currently at the moment the defaults, almost like a checkpoint here ... the default for any user
coming through." From their save of 19:41 that day:

| Setting | Was | Now |
|---|---|---|
| Look, Game classic: Ready and done | Two greens | Done in gold (their mix is Game classic with this); Two greens again since round 69 (`colours.md`) |
| Quest list's background | Deep book, Darker 15 | Collections, Darker 50 |
| Foot of the list | Scrolls, Strength 40 | Leaves, Strength 50 |
| Title bar; Path and tabs, Darker | 15; 20 | 30; 0 |
| Quest chain; Rewards, Darker | 20; 20 | 15; 30 |
| Reward choice box | 110% | 120% |
| Show my current zone first | on | off (Stickied at top stays on, for when it is) |
| Ready quests | Mixed in | At the bottom |
| Auto-open chains | off | on |

- **Zone headings stay on Zone map until the user says**: that save has Thin line (now Simple), their screenshot three minutes older Zone map.
- Checked with that save against an empty one: 941 settings and colours, that one different.
- Auto-open chains off was never written down, so an older save with it off gets the new default; turned off from now on, it stays.
- The sort button's light: on while you sort the list another way than it comes (was: any way but the game's).

## Their settings a third time (24 Dec 2026)
The user, after a /reload: "I want those to be the default settings for any new user coming in". From their save of 01:54:

| Setting | Was | Now |
|---|---|---|
| Quest list's background, Darkness | Collections, 25 | Old book, 65 |
| Inside a zone, Darkness | 50 | 20 |
| Order of the list | The game's | Zones, dungeons, raids, battlegrounds (`list-sort.md`) |

- Checked: that save against an empty one, 914 settings and colours, none different.
- The headings' pictures here and the Theme page's samples keep the light they had (`L.opt.list.dark`), not the new default's.
