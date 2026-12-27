# Decisions: settings

The settings window, word for word: what it offers, how it shows it, everyone's first settings. Older windows (the cog menu,
the pages docked beside the log) are in `docs/history/decisions-archive.md`.

## Open deviations (BUILD-NOTES: reported, not "fixed")
- **Untested risk:** another session's review found that `MenuUtil.CreateContextMenu` taints gamepad-mode state in
  CleanQuestTracker; our cog menu uses the same call. With a controller the log draws its own menus since 27 Dec (`gamepad.md`).

## Designed again from nothing: ten pages beside the log (round 82, 25 Dec 2026)
The user: "Completely forget how it looks today ... design the best architecture and partitioning and grouping of information"; "It can't be cluttered. It
can't be so compact. Spacing of information is paramount"; "give a user an example of what that would change"; words for someone "10 years old entering this
game for the first time". Drawn, then reviewed in four rounds by six independent readers until all said yes. "Yes, build it as pictured. But also remove
edit mode In its entirety." Pictures: stills in the chat.

| Menu | Page | Its settings |
|---|---|---|
| Colours | Theme | ten themes |
| | Theme colours | eight parts of the worn theme |
| | Quest names | five sets; the colours of each of six kinds |
| Quest list | Background | five pictures (an emblem stands three ways); All pictures; Map picture, Dungeon picture (0% is off) |
| | Zone bars | four looks, Picture strength, Gold zone name, Dungeon mark: as what, and where |
| | List size | Small, Normal, Big; the seven sizes on two tabs |
| Quests | Quest page | How the page opens, Reputation reward, Box around rewards |
| | Quest chain | Side of the map, Show what to do |
| General | Map | Show quest icons from, Fade other quests |
| | Window | Quest list side, Window size, XP bar |
| | Sound | Open and close, Clicks |

"Window & sound" was one page until later on 25 Dec 2026: the user found its name "very close there to its border" in the menu. Two short names
instead, and the group over them is General, so that Window isn't said twice.

- **The settings stand at one side, always as wide**; the chain (or the map) and the list (or the quest's page) stay in sight, live. They take the room
  those two leave, and changing page never moves them. No page scrolls. This takes the place of the window over the map (rounds 66 to 80).
- **Example quests | My quests**: every page starts on made-up quests named after what they show ("A quest in a dungeon"), at the player's own level,
  so each setting has something to change whatever is in the log. My quests is the player's own list, chain and words. Nothing of theirs is touched.
- **Pointing at a setting darkens all it does not change.** What is kept stays gold; what is tried is lighter, its words white. A page or list that is needed
  to see it comes after about 0.2 seconds, and only if needed. The two sides and Window size act on a click, never on pointing.
- **Every strength is a slider, more = more picture**, with a tick at the value it comes with. The two darknesses became one brightness; two switches and a
  strength became two sliders.
- **Undo** goes back step by step until logout. **Reset** asks: This page, Everything, Cancel; grey while nothing differs.
- What needs Questie is greyed under a line that says so.
- **Gone, with the user's yes:** Edit mode, whole (its colours are Theme colours, its zone switch Gold zone name); Save colours and its question; the chain
  steps' three colours; "Which zone" under a step, which repeated the heading over it. The old text: the archive. (The steps are green, gold and off-white again,
  as the theme has them, with no setting: `colours.md`.)
- **Still true from before:** nothing here that the log has a control for (sorting, the pin, Auto-open chains); no lines or arms from a control to the log;
  settings move aside, never the thing shown.
- The reviewers' leftover wishes, not built: a hint for colour-blind players, fewer fine sliders.

## Fewer settings, shown on the log (round 66, 23 Dec 2026)
69 settings on ten pages became 35 on six: "Build recommended". Page: https://claude.ai/artifact/CgtK4w2drEkSdmsY7RpqWt. What of it stands:
- **Pointing at a choice tries it on the log**, nothing saved; leaving puts it back; a click keeps it. One Esc shuts the settings with the log.
- **The log shows what a page is about**; the player's own view comes back after. Theirs too once they go on from it (a quest picked, Back).
- Textures only where they matter: the list, its bars, an open zone, the reward choice box. The rest is fixed (`Logic.TEX_FIXED`).

## An example chain; no chain in a tab (24 Dec 2026; since round 82 one of the example quests above)
"I didn't realize that there was an option for the chain position to be in a tab. Remove that"; and of the player's own chain beside the
page: "you're not actually able to see the changes ... is there not ... an example quest".
- **A made-up chain** (`Data/ExampleChain.lua`): you on step 3 of 6, two zones and a dungeon. Its steps can be clicked; its buttons, chat links and party
  are off; nothing is saved. The player's own page, step, view, scroll, fold and map come back however the settings are left.

## The words (round 66, 23 Dec 2026; the names of 24 Dec)
"some settings aren't very intuitive ... do a review of copy ... making them like consistent"; "Yes, those copy changes are good." For any
new setting too:
- A label names its thing, never "it" or "its". One name for one thing, the log's own.
- A grey note under a setting says where it is seen or what it does. Pointing at one of the choices of Quest chain or Map changes the note
  to what that choice does; it comes back as the pointer leaves.
- Every slider is named; a size shows its real number (Height 20, 24 in Roomy).
- Footer, not foot; Blizzard, not "the game's". "Clicks and page turns" read better than its rewrite.
- The chain's side says Left side and Right side; saved is still near or far from the list, so with the list on the left the two swap.
- "Point at a choice to try it. Click to keep it." stands at the foot where there are pictures.
- 24 Dec: Collections is Stone; Smooth, Plain; Zone map, Colour map; Old paper, Old map; Carved lines, Carved stone; Inside a zone, Open
  zones; Bar height, Height; Window scale, Window size; Step details, Text under a step; Steps with details, Steps with text; By difficulty,
  Softer, Level only and One colour: Full colour, Soft colour, White names, Gold names. Tried on readers who saw only the pictures.
- 25 Dec (round 82): every word again, short and plain: a zone's heading is a zone bar, a detail is "what to do", Reputation says what it is.

## Reputation medallion off by default (17 Dec 2026)
The user, relayed: "Make the reputation medallion off by default." `db.repMedal`: true = on, unset = off (was unset =
on, false = off). Saves made before load as off (they could hold only false or nothing); Quest page > Reputation reward turns it back on. `page-rewards.md`, the reputation medallion setting.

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
