# Decisions: settings

The settings window, word for word: what it offers, how it shows it, everyone's first settings. Older windows (the cog menu,
the pages docked beside the log) are in `docs/history/decisions-archive.md`.

## Open deviations (BUILD-NOTES: reported, not "fixed")
- **Untested risk:** another session's review found that `MenuUtil.CreateContextMenu` taints gamepad-mode state in
  CleanQuestTracker; our cog menu uses the same call. Not tried here with the gamepad UI on.

## Fewer settings, shown on the log (round 66, 23 Dec 2026)
The user asked for mocks "regarding settings": some removed, the others polished; of the colours page, "This doesn't really
sell the theme very much". Textures only where they matter (zone headings, the quest list, the opened zone, the foot of the
list, the reward choice box): "Everything else can go". Page: https://claude.ai/artifact/CgtK4w2drEkSdmsY7RpqWt. Their word on
the recommended versions: "Build recommended". 69 settings on ten pages became 35 on six; 33 since the list footer and its strength
went (24 Dec, `panel-texture.md`).

| Page | Settings |
|---|---|
| General | Quest list side, Window scale, Show XP bar, Quest page animation (None, Fade, Slide), two sounds |
| Theme | ten themes; the one in use: Quest names, Completed, Buttons |
| Quest list | Background, Zone headings, Inside a zone; Size and spacing (seven sizes); Current zone (Normal order, At the top, Pinned to the top) |
| Quest page | Reward choice box, Show reputation medallion |
| Quest chain | Auto-open chains, Chain position, Step details, Steps with details |
| Map | Quest icons and areas, Dim other quests |

- **The window** opens exactly over the map, so the list or the page beside it shows each change. Quest chain and Map are about
  what the map's room holds, which the settings would cover, so there it drops to a low strip at the map's foot. One Esc shuts
  it with the log.
- **Pointing at a choice tries it on the log**, nothing saved; leaving puts it back; a click keeps it. Not tried: what would move
  the window or needs a click (Quest list side, Window scale, switches, Quest page animation, the map's icons).
- **The log shows what a page is about**: Quest list the list, Quest page an example quest with everything a quest can give,
  Quest chain a quest that has one, Map the map with no chain over it. The player's own view comes back after. At a setting of the list's ground, zones fold so it
  can be seen; at one of its sizes, a zone opens.
- **Theme**: each is a real corner of the window ("I like your recommended at the moment with the real corners"). Made calmer 24 Dec
  ("not seem as cluttered? ... It's very condensed ... very visually overwhelming"; of small tiles, two tabs or a list: "go with your
  recommended"): five small tiles to a line, names under them, the one in use lit; three plain rows change it. Save colours and
  Back to defaults show only once something is changed; a changed theme not in use has a dot. What is changed in a theme ("80% of iron") is kept with that theme;
  "Back to defaults" clears it (`colours.md`, "Save colours"). My mix and a colour of your own are gone: an old mix loads as the theme it began as, with what
  of it can still be changed.
- **Quest list**: two darknesses, the list's ground and the opened zone's, so few quests on bare stone look right (Background 25,
  Opened zone 50; a soft shadow under a short list). Headings and quests have their own words and spacing ("And include its own
  series of spacing and capabilities"); Compact, Standard and Roomy set all seven at once.
- **Gone, as they were by default:** the textures of the chain, the title bar and the paths (fixed: `Logic.TEX_FIXED`), the foot's
  finishes and colours, XP on each step, the XP bar's bronze dividers, the drop cap's switch, the sound switches but two, "Show
  sections".
- An older save is carried over once (`db.schema` 3, `simplify` in `Settings/Settings.lua`).
- Built: `Settings/Picks.lua` (tried, kept), `ListSize.lua`; `UI/Options/`: `OptionsWindow`, `OptionsPages`, `PageTheme`
  (`ThemeCorner`), `PageList` (`ListTiles`), `OptionsShow` (what the log shows), `OptionsKit`, `OptionsControls`;
  `UI/Page/PageExample.lua`; `Core/Layout/ListSize.lua`. Suites options, optionsview, cover.

## Quest list in two tabs (round 67, 24 Dec 2026)
With nine backgrounds the page got tight; two layouts in one row or two were shown and turned down: "I don't know if it have to be so
compact ... we could probably just move the slider to be like kind of grouped below each section ... make better use of the space while
still showing the user exactly what it is they can choose". Then, of full-width sections (C) or two columns (D): "just go with C".
- **Appearance** and **Size and order**, a tab each in the page's head; it always opens on Appearance.
- Appearance: Background, Zone headings, Inside a zone, one under the other over the full width, **each slider under its own pictures**.
- **Every picture has its name under it**, the picked one's lit. The backgrounds stand in threes under Neutral, Alliance and Horde, so
  their names are short there (Lion, Side lion, Banner, Crest); each background picture is the whole list, small.
- A grey line under Map strength: "At 0% the list's background shows there instead".
- Edit mode's Background box shows the same nine in three named rows; More settings on quest and zone names opens Size and order.

## The words (round 66, 23 Dec 2026)
The user: "some settings aren't very intuitive ... on the quest chain bit ... where it opens under each step and show it on ...
do a review of copy throughout the settings pages ... using proper terminology ... making them like consistent". Shown today over new for every page, and
two ways for Quest chain (A, clear names with a grey note under each; B, questions). "Yes, those copy changes are good. Please go with those": A.
Rules, for any new setting too:
- A label names its thing, never "it" or "its". A switch that shows something starts with Show. One name for one thing, the log's own.
- A grey note under a setting says where it is seen or what it does. Pointing at one of the choices of a low strip (Quest chain, Map) or of Current
  zone changes the note to what that choice does; it comes back as the pointer leaves.
- Every slider is named (Darkness, Strength, Map strength); a size shows its real number (Bar height 20, 24 in Roomy).
- Bottom or footer, not foot; Blizzard, not "the game's"; Completed, not done or finished, for the setting.
- Chain position says Left side and Right side; saved is still near or far from the list, so with the list on the left the two swap.
- "Point at a choice to try it. Click to keep it." stands at the bottom of Theme and Quest list, the pages with pictures.
- Three readers who saw only the words: worst had been "Show it on", the Ready and done choices, "First, stays put", "Its map" and bare
  percentages. "Clicks and page turns" read better than its rewrite and stays.
- In game 23 Dec: all six pages, the notes while pointing on Quest chain, Map and Current zone, back as the pointer left. Not there: the list on the left.

## Rewards style and Keep in view removed (17 Dec 2026)
The user, relayed: remove Blizzard's reward style, "With chain" and the pin option; "no reward-style setting of any kind
should remain". Quest page > Rewards keeps only Reputation medallion. Details and the picks: `page-rewards.md`, "One
style, always pinned".

## Reputation medallion off by default (17 Dec 2026)
The user, relayed: "Make the reputation medallion off by default." `db.repMedal`: true = on, unset = off (was unset =
on, false = off). Saves made before load as off (they could hold only false or nothing); Quest page > Rewards >
Reputation medallion turns it back on. `page-rewards.md`, the reputation medallion setting.

## List style removed (21 Dec 2026)
The user, relayed: "Kindly remove from the quest list part of the settings in the look part where it says the list
style, it says clean or blizzard. Can you remove blizzards option here? I don't want blizzards at all. It should be just
ours as default." Replaces MM3's choice (`list.md`, "Map mode: the map is Blizzard's own"): the row and its "Look"
group are gone; `db.mapList` is cleared at load (`Settings/Settings.lua` migrate).

## Your zone first (21 Dec 2026, round 41)
Quest list page, a new Order group: "Show my current zone first" and "Stickied at top" (off, the panel scrolls away
with the list; greyed while the first is off); the first off and the second on by default since 23 Dec (below). The list header's map pin flips the first. The
user's words and the rest: `zone-first.md`.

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

- **Zone headings stay on Zone map until the user says**: that save has Thin line, their screenshot three minutes older Zone map.
  Thin line (and Carved lines, 24 Dec) also takes the maps off the chain, its header and an opened zone.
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
