# Decisions: the window's textures (round 46; built 23 Dec 2026)

Playground: https://claude.ai/artifact/8he9m5ypS7swjipm8Zg6jZ ("Clean Quest Log textures", the approved page).
It replaces round 45's textures (22 Dec; "What it replaced" below).

## What the user asked for
- 22 Dec: "I'm not sure I'm happy with all of my options ... Maybe the texture strength needs to be darkened more ... how
  we can not make it visually overwhelming in terms of the quest list". Then: "I do not like things that are grainy with a
  lot of detail ... The collections is probably like the gold standard in terms of ... the amount of texture at play."
- "I would like it if rewards, quest chain, and quest list would have deep book and collections as their options, and for
  each of those individually, the user can designate the strength and the darker in the settings".
- The foot of the list: "looking like it was embossed like into the background", in different shades; "do the corners like
  the cobwebs do"; behind the quests, so it shows under a long list too.
- Not textured: the picked quest and the pointer's row ("in line with like how World of Warcraft does its hovers"), the
  Settings window, the reward slots ("I do not want the reward box changed").

## The picks (23 Dec 2026)
"allow all of them to be options", "add it all as like settings and configurability", "a high degree of quality so the user
knows exactly what it is they're changing there and what things reflect what". Each part has its own settings and none
follows another (to begin with: the user's own settings, `settings.md`, 23 Dec):

| Part | Choices | To begin with | Sliders |
|---|---|---|---|
| Quest list | Smooth, Collections, Deep book | Deep book | Strength 100, Darker 15 |
| Quest chain, Rewards | the same | Collections | Strength 100, Darker 20 |
| Zone headings | Thin line, Zone map, Old paper (below, "One light") | Zone map | Strength 90 |
| Foot of the list | Nothing, Old scroll, Scrolls, Cobwebs, Leaves, Hooks, Thin curls, Carved | Scrolls, Pressed in, Natural | Strength 40 |
| Foot of the chain | the same | Nothing | Strength 100 |
| Title bar | Plain, Collections, Sandstone | Sandstone | Strength 100, Darker 15 |
| Path and tabs | Collections, Sandstone | Sandstone | Strength 100, Darker 20 |
| Reward choice box ("Choose 1 of 2") | none: its strength only, 0 to 300% | 110% (100% is as it was) | Strength |

- A foot's picture sits Pressed in, Raised or Flat, in Natural, Dark, Gold or Pale; the cobwebs keep a pair of their own
  (Flat, Pale to begin with), the others share one.
- The chain: "make it defaulted then to collections, but don't have it auto take on the foot of the list style ... its own
  separate settings".
- **The window's frame has no setting**: "thin line kind of reveals things a bit too much ... just stick with what we have
  current day. We can kind of come back to that." The title bar's Dark wood is out.

## Built
- Rules, pure: `Core/TextureRules.lua` (what each part may wear, its saved keys in `Logic.TEX_FIELDS`, the colours in each
  look), `UI/List/HeadRules.lua` (a heading's slice of a map). Sizes: `Core/Layout/Textures.lua`, from the page's pixels.
  Saved account-wide, `Settings/Textures.lua`; read with `ns.Tex(part, what)`, set with `ns.SetTex`.
- Drawn: the panels `UI/Frame/SurfaceArt.lua`, their feet `FootArt.lua`, the two bars `BarArt.lua`, the headings
  `UI/List/HeadMap.lua`, the choice box `UI/Page/PageSlots.lua`. Settings > Textures: `UI/Options/OptionsTextures.lua`.
- The stones, the Collections shadow and the book are the game's own files (`tools/art-src/tile_*.png`,
  `collections_corner.png`, `book_closed.png`). A foot's shapes are traced as smooth strokes over pieces of the game's art
  (`tools/foot_art.py` names each), sharp at any size, into four maps each: shape, slopes that face up, slopes that face
  down, shadow. So one picture gives every finish and shade in every look.
- The stones are grey pictures tinted in the look; in Game classic they are the game's own colours.
- **Under rows the art's light parts quieten and its dark ones stay** (`Logic.FootTones`, `under`): a word is never eaten.
- **A picked foot picture on the chain makes the panel taller** (`ns.ChainFootRoom`): that panel is as high as its steps, so
  the picture would lie behind them. With Nothing its height is as before.
- A heading's map is the zone's own, what you have explored on it over the base (`ns.MapFiles`). A heading with no map (a class, a profession) keeps the thin line.
- The title bar's stone is a frame of its own over the frame's opaque strip, under the buttons (`F.titleArt`).

## Dungeon, raid and battleground headings (23 Dec 2026)
Part of Zone headings' "Zone map" (Thin line leaves them out too). Picked from pictures drawn over the real list:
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
  the glow from it and increase the size a tad"): the quest log's own double-size portals (`questlog-questtypeicon-*-2x`).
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
  whole where it fits. 12 paintings moved up or down; 5 strips cut anew. 17 stay: they were the best already.
- Darkspear Islands, WoW Forever's battleground, has a strip: the gate and tusks of its loading screen (8423398).
- Strips are cut 2000 x 500 from a loading screen, 256 x 64 from a battleground's `ToastBG`. Top left: Dalaran 900, 520;
  Lordaeron 800, 480; Thanes 496, 560; Wetlands 665, 600; Darkspear 380, 650; Warsong 0, 8; Arathi 0, 20; Alterac 0, 0.
- In your zone's card the map starts 45 px higher (`zone-first.md`).
- Nothing iconic there: The Stockade, Uldaman, Razorfen Kraul; the seven new places with only the journal's plain painting.
- Not picked: Warsong Gulch as the orc's face on its own map, which fits only at half size.
- Where a character hasn't been, the game's map is bare, so the landmark shows once it is found.

## One light, and Old paper (round 55, 23 Dec 2026)
The user, of the folded list: "I want the dungeons to somewhat stand out, but like not like out of this world ... some sort
of consistency and brightness between all of the maps"; "go with 8 with the blue B. But I also like 12 ... offer them as an
option within the settings".
- **Zone map** (8): each picture brought most of the way to one light: new = T * (was / T) ^ 0.25, `was` its mean light (of 255) at
  Strength 90, T 60 for a map, 47 for a painting; the quarter keeps snow light. Zones 58 to 67 (were 51 to
  92), dungeons 42 to 51 (30 to 67). Beside each slice: the fourth in `L.headMap.at`, `list` in `L.headPlace.at`.
- **A new slice**: L the art's mean light there (0.299, 0.587, 0.114), 303 to 483 px across (a painting: to 383), 36 high. A map:
  0.58 * (60 / (0.5515 L)) ^ 0.75; a painting: lit * (47 / (0.44 lit L + 6)) ^ 0.75, what is over whole laid on top, adding.
- **Blue B**, green and red alike: the tint a fifth greyer, 0.85 as bright, the lines 0.42 strong.
- **Old paper** (12): the same, a zone's map with a fifth of its colour, warm; all of it back under the pointer.
- Under the pointer the light fills the whole band (was 3 px short).
- Your zone's card stays as it was: `mineTint`, `line.mine`.
- Not picked: a "?" on ready zones, fewer lines, shorter maps, blues A, C.

## Settings > Textures (the page's overhaul)
- At its top a small picture of the two windows, each part in what it wears now; pick a part there or by its name (what it
  wears stands beside it). Under it that part's own choices, drawn as the real thing, then its sliders. One part at a time,
  so nothing on the page is about another. Every part but the two feet fits without scrolling.
- Pointing at a part or its settings edges it on the real log, with no tint over it: the tint hid the shade being judged.
  Something not on show says how to see it ("Back shows it").
- The rest greys what has no effect: Strength on Smooth and Plain, how a foot's picture sits with Nothing.

## What it replaced (round 45, 22 Dec 2026; https://claude.ai/artifact/24wrkaaXk9b1DUatGekuFW)
Old book, Parchment and the two crests at Faint, Soft or Clear, a Rewards area of its own and Blur, in Settings > Colours.
Its saved keys (`panelArt`, `panelArtLevel`, `panelArtBlur`, `rewardArt`) are cleared; its art is out of the repo. Learnt:
- Draw the prototype's own picture at its size; a stand-in was "nothing like what you had in your mocks".
- Art laid over another texture loses its dark half; one finished picture for each panel.
- The book at Blizzard's own proportions, never widened. A live blur gives blotches in the client.
