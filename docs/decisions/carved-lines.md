# Decisions: Carved lines, the zone headings of plain stone (round 70, 24 Dec 2026)
The fourth choice of Settings > Quest list > Zone headings (`carve`), "a new option": Zone map stays the default, Thin line as it was (now "Simple": `simple-headings.md`).
Colours `Logic.CarvedGround`, sizes `L.headCarve`, drawing `K.DrawCarved` (`UI/List/HeadPlace.lua`). The others: `zone-headings.md`.

## What the user asked for
- Of the plain headings: "it can be quite hard to discern them sometimes". First built "1f": the list's own stone, a little lighter, a groove
  under each; dungeons, raids and battlegrounds all across in their colour. Checked in game, committed (6f074e1).
- Of that in the game: "Did something happen to remove like the top border ... Is there some sort of texture that we can kind of use for the
  zone headings ... the collection being like a very good one". The solid heading had covered the opened zone's light foot over it.
- Of the first textures: "there's no like oomph ... I want to know that these are zone headers ... enough distinction between them and the
  background ... the instance in red highlights, and outlines, and gradients are ... similar ... in terms of strength, not style".
- Of the strong one in the theme's colour: "in something like midnight ... it's quite difficult to discern the different levels of blue". Picked
  from three ways out: "Build C1a".

## What it is
- **A zone's heading**: solid, so the list's picture never shows through. One stone in every theme, Classic's brown grey with 0.35 of the theme's own
  colour in it, 17 to 25 lighter than the list from left to right, 21 to 31 opened (44 at most). So Midnight's zones are not its dungeons' blue.
- **A dungeon's, a raid's, a battleground's**: blue, green or red all across, darker at the left, its icon; deeper than a zone's, so light alone tells
  them apart. None of the theme's colour: faded into it they "don't really mix well". Where the theme is near that colour (a raid in Pine): lighter.
- **On all of them**: the Collections window's stone, small (`Media/HeadStone.tga`; each zone its own piece of it, always the same), a soft shadow
  round the inside, a thin line over and under (the list's gold, or the kind's colour), the count nearly as bright as the name.
- **Edges**: a groove at the foot, 2 px dark and 1 of light; the dark one over it too where another zone's open quests end (`r.below`).
- **Your card**: the same, a little deeper, round with its corners, the line under it alone; no groove where a folded heading ends it.
- Strength 90 is the picture; less: a zone's less light, those colours nearer it, marks, shadow and lines weaker; never see-through.
- As with Simple, your card has no picture (`ns.HeadPictures`); the sort panel's groups keep theirs.

## Measured (ten themes, seven list backgrounds)
- A zone from each kind: 18 or more apart (CIEDE2000; Midnight's dungeon was 5), 10 or more for red-green and blue-yellow colour-blind eyes. A raid
  and a battleground stay alike for those: their icons tell them apart.
- Contrast: names 6.9 (4.8 with Darkness at 0), counts 4.7 or more.
- Built as pictured: within one shade of 255 at every pixel, 23 pictures; your card's differs only at its corners, where the picture's stone
  ran over the round.

## Not picked
- 1: raised, dark or grey grounds; one even colour, or from black.
- 2: the top edge alone, the title bar's sandstone, stronger marks; a gold band (brown on Midnight, olive on Pine); no lines; bigger names.
- 3: Classic's stone alone, the same in every theme; the theme's own colour, only lighter (Midnight's dungeon still 11).

## In game
24 Dec: only the first one, "1f" (zones, dungeons, four themes). The stone: copied, not seen yet; a new picture, so it takes a full restart of the game.
