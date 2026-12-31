# Decisions: the quest list's zone headings (rounds 46, 51 and 55, 23 Dec 2026)
The picture behind each heading (Settings > Quest list > Zone headings). The textures themselves: `panel-texture.md`.

## Dungeon, raid and battleground headings (23 Dec 2026)
Part of Zone headings' "Zone map" ("Simple", once Thin line, has them behind the name: `simple-headings.md`). Picked from pictures drawn over the real list:
- "I really like the ... instance icon and then the blue tint, and the same thing for the raid ... if the raid one should be
  green to kind of match its raid icon instead, and whether that should be the legend." So: blue a dungeon, green a raid,
  red a battleground, each with its icon before the count.
- "don't have the green and blue gradients be on the left-hand side, but instead just have the remaining bit be the artwork.
  And the right-hand side is where we have the color gradients fading over it".
- The widest view of the painting of three: "it's easier to discern the dungeon to people that know the art".
- A battleground's icon: your own side's PvP badge, as beside your portrait. "I like kind of sticking to some of the things
  that people know." Not picked: the quest log's swords, both sides' crests, emblems, flags.

Built: which place a heading is `UI/List/HeadPlace.lua` (the area's name in the client's language, else where Questie files
its quests), the drawing `HeadMap.lua`, the pictures by area `L.headPlace.at`.
- The paintings are the game's own journal's (`Interface/EncounterJournal/UI-EJ-DUNGEONBUTTON-*`), from the player's disk.
  Those too dark or not there are small copies in `Media/PlaceArt`: the four battlegrounds, Dalaran, Lordaeron, the Hall of
  Thanes, the Wetlands excavation. A new dungeon with neither: the journal's plain painting, its colour and icon.
- Each slice was picked by eye (round 51, below). An unlisted place is green once a quest there is tagged Raid.
- The icons stand in the quests' column of chain icons, the count over the tick boxes ("in line with the column ... remove
  the glow from it and increase the size a tad"): once the quest log's own portals (`questlog-questtypeicon-*`), now ours, sharp (below).
  The map's ("Dungeon", "Raid"), used first, have a gold glow and centre in the game.
- On your zone's card: its big painting, the icon in its column (round 53, `zone-first.md`).

## Their colours, more pop (23 Dec 2026)
The user, of their list: "for the gradient, are you able to make like the blue a bit more, with a slight bit more pop, just to
help differentiate itself". Measured there: a slate blue, 40 to 45% colour, gone nearly black at the frame, among zone maps of 55 to
75%. Shown on one list: 1 richer, 2 brighter, 3 coloured lines, 4 both, 5 the painting tinted too (Molten Core's lava went green).
Picked: "I like number 3, the colored lines, yes, but for the current zone that you're in bit, I don't like how the color
bleeds into the area below. Is it possible to just maintain that to the header section?"
- Richer blue, green and red (`L.headPlace.tint`), less shade under the count (`dark`), and the heading's two thin lines in its
  kind's colour (`line`), so it shows from the name on. A zone's stay the list's gold. The count 5.5:1 or better.
- In your zone's card the colour stays in the heading; the picture goes on down in brown (`zone-first.md`).
- In game 23 Dec: dungeons' headings blue with blue lines. Not seen there: a raid, a battleground.

## The most iconic slice of each (round 51, 23 Dec 2026)
The user: "try and get like the most iconic part of each of those, rather than the random kind of like snippets ... I'm not
saying to scale up images ... or scale images down ... a different slice, which is a wee bit more representative"; perfect
already: "the Blackrock Spire. You can see like the orc's face". Shown all 92 places, today's beside a new one, as the
add-on draws them: "I think a lot of these are great. go with all of these changes."
- All 50 zones have a picked slice (`L.headMap.at`, each with what it shows), its landmark 60 to 85% across, a place's name
  whole where it fits. Since "A named place" below it is your card's and the quest chain's alone. 12 paintings moved up or down; 5 strips cut anew. 17 stay: they were the best already.
- Darkspear Islands, WoW Forever's battleground, has a strip: the gate and tusks of its loading screen (8423398).
- Strips are cut 2000 x 500 from a loading screen, 256 x 64 from a battleground's `ToastBG`. Top left: Dalaran 900, 520;
  Lordaeron 800, 480; Thanes 496, 560; Wetlands 665, 600; Darkspear 380, 650; Warsong 0, 8; Arathi 0, 20; Alterac 0, 0.
- In your zone's card the map starts 45 px higher (`zone-first.md`).
- Nothing iconic there: The Stockade, Uldaman, Razorfen Kraul; the seven new places with only the journal's plain painting.
- Not picked: Warsong Gulch as the orc's face on its own map, which fits only at half size.
- Where a character hasn't been, the game's map is bare, so the landmark shows once it is found.
- In game 23 Dec, the user: "Looks good". Committed in 6e019ae; the round is closed.

## One light, and Old paper (round 55, 23 Dec 2026)
The user, of the folded list: "I want the dungeons to somewhat stand out, but like not like out of this world ... some sort
of consistency and brightness between all of the maps"; "go with 8 with the blue B. But I also like 12 ... offer them as an
option within the settings".
- **Zone map** (8): each picture brought most of the way to one light: new = T * (was / T) ^ 0.25, `was` its mean light (of 255) at
  Strength 90, T 60 for a map, 47 for a painting; the quarter keeps snow light. Zones 58 to 67 (were 51 to
  92), dungeons 42 to 51 (30 to 67). Beside each slice: the third in `L.headSpots`, `list` in `L.headPlace.at`.
- **A new slice**: L the art's mean light there (0.299, 0.587, 0.114), 303 to 483 px across (a painting: to 383), 36 high. A map:
  0.58 * (60 / (0.5515 L)) ^ 0.75; a painting: lit * (47 / (0.44 lit L + 6)) ^ 0.75, what is over whole laid on top, adding.
- **Blue B**, green and red alike: the tint a fifth greyer, 0.85 as bright, the lines 0.42 strong.
- **Old paper** (12): the same, a zone's map with a fifth of its colour, warm; all of it back under the pointer.
- Under the pointer the light fills the whole band (was 3 px short).
- Your zone's card stays as it was: `mineTint`, `line.mine`.
- Not picked: a "?" on ready zones, fewer lines, shorter maps, blues A, C.

## Full width: "13 Long fade" (round 55, 23 Dec 2026)
The user: "variants where the gradient kind of goes all the way over to the left, showing us actual full width sections"; of six
fades, "Let's try 13 first".
- A zone's map comes in from the heading's left end, faint under the name, whole at 85% (`L.headMap.shares`), its lines with it.
- A dungeon's painting keeps its size and place: stretched to the whole width it blurred and lost its landmark. Its colour fills
  the left instead, 8% to 50% (`win.left`), so blue shows behind the name; told apart by more than strength: cool, flat, on brown.
- A neighbour's name that would lie under the zone's: the map starts after it (`from`). Labels right after a name stay, faint.
- The sort panel's groups keep the short fade (`short`): too narrow. Your card is as it was.
- Not picked: 14 quiet behind the name, 15 starts after the name, 16 the same all the way, 17 fades downwards, 18 colour comes in.

## A named place in the middle of each (round 55, 23 Dec 2026)
The user: "for everywhere that we have a map ... one of the most iconic places for each of them ... making sure that like those
titles are vertically center aligned within inside of the zone heading"; theirs: Gadgetzan, Bloodhoof Village, Razor Hill, Kharanos,
Booty Bay, Dolanaar. Then: "any zone that contains a dungeon ... do not use the dungeon for the zone, because we already have
dungeons ... Feralas should just use the Feathermoon Stronghold". Shown all 50 as drawn; "Build them".
- `L.headSpots` (`Core/Layout/List.lua`): each zone's place, its printed name in the middle of the heading's height and 72% across, so
  the names stand in one column. **A new one: never a dungeon, a raid or its door** (QuestieDB `Zones/dungeons.lua` lists them).
- Near its map's left edge (Booty Bay, Menethil Harbor, Kargath): the map starts part-way into the heading, past its torn edge; one
  starting after 59% comes in over 7%, not 17 (`late`), or the name lies in the fade.
- A neighbour's name under the count: 0.3 as strong from there (`to`, `past`).
- Mount Hyjal: the Shrine of Aviana, as the raid is Hyjal Summit. Eastern Plaguelands: Corin's Crossing, as the map prints no name at
  Light's Hope Chapel ("keep what you have"). Undercity has no name there: its heart.
- The cities keep their maps ("fine as they are"), the names centred too. Orgrimmar's, the Cleft of Shadow, holds Ragefire Chasm: left.
- Not picked: the cities' paintings and crests ("I don't really like any of what you've done there for the main cities").
- Your zone's card, the quest chain and the sort panel's groups keep the slices they had (`L.headMap.at`); a settings picture
  follows the list.
- In game 23 Dec: eight headings (Winterspring, Tanaris, Mount Hyjal, Ironforge ...), the dungeons', the settings pictures, `/cql check`.
  Not seen there: a map starting part-way in (Booty Bay), a name faint under the count (Teldrassil).

## 30% brighter, and the cities as strong (round 55, 23 Dec 2026)
The user, with the named places in the game: "what all of these zone bits would look like if they were all like 10% brighter, 20%
brighter ... maybe even higher percentages as well ... to help be easily discernible". Shown at 10 to 75% on their list; picked: "30% brighter".
- `L.headMap.bright` (1.3) over each one's own `dim`: a zone's map, a dungeon's painting and blue, the settings pictures, the sort
  panel's groups. Not the names, counts and lines; your card and the quest chain's header keep theirs. "One light"'s sums stay as they are.
- The count on the lightest map: contrast 4.7 (was 5.8; 4.1 at 50%: over 30%, deepen the shade under it, `dark`).
- **Cities**: the client lays a zone's explored parts over its base, so each fade counts twice; a city has only the base and was 15 to 20%
  fainter half way in (seen on the user's screenshot). `Logic.FadeOnce` draws one layer as strong as two; in the list only.
- In game 23 Dec, measured: twelve headings within 7% of the picture, Ironforge and Stormwind within 3; pointed at, a zone, a city, a dungeon;
  `/cql check`. Not seen there: the sort panel's groups, the settings pictures, Old paper, the other cities.

## Sharp portals (31 Dec 2026)
The user, of the dungeon's icon: "kind of like a bit blurry ... I would love something a bit more high def". The game's is 36 px, painted soft;
nothing bigger in its files here, and the crisp one in DialogueUI has no licence with it. So ours: `Media/DungeonMark` and `RaidMark`, in the
headings and the quest chain's places.
- Glossy ones with many arms: "a touch too big and too circular ... I want to maintain what we have today ... 3 swirls ... the raid one is 4 ...
  a very soft touch as well ... make them the same size". So the game's own shape, measured: three arms and four, a notch at each tip.
- Soft: "along the right track ... still just looks like it's blurry ... not as tainted with the orange". Sharp, with a hint of brown (A3) or
  none, the rim a deep blue or green: "A4".
- Both 31 of 36 across, as the game's dungeon one; 60 px, twice the 30 they show at, so the game shrinks them cleanly.
- In game 31 Dec: the Deadmines' and Blackfathom Deeps' headings; the raid's drawn on its own (no raid quests); the Stockade's, and the quest chain's
  in the settings' example. Not: a raid's heading.
- The quest page's line keeps the game's swirl (`page-head.md`).

## Carved lines (round 70, 24 Dec 2026)
Headings of plain stone: `carved-lines.md`. The bare name, and the mark (icon or word, by the name or at the right): `simple-headings.md`.
