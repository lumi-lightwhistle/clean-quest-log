# Decisions: an opened zone in the list, and what came with it (round 56, 23 Dec 2026)
The headings themselves: `zone-headings.md`; your zone's card: `zone-first.md`.

## An opened zone, and the first heading flush
The user: "why is the zone header there at the top ... not flush with the header at the very top? Also ... whenever a zone is expanded ...
To help the user see the quests better or make it feel like it's more so a part of that zone than it is another zone". Of 1 to 8, then 9 to 16
drawn on their list: "14 ... But we have to also suffice for maybe people not wanting to actually have that on the background and actually going
for like 9 as well ... Could have the option as well to even make it like darker, you know, more of a fainter bit".
- **Behind an opened zone's quests** (`UI/List/OpenZone.lua`, `L.openZone`): the list 34% darker from under the heading to 8 px past the last
  quest, a shade under the heading and at both sides, a light line at the foot; on it the zone's map on from where the heading's slice ends, brown,
  0.22 strong, at most 300 px down; a dungeon's big painting likewise (24 of them, each with its landmark by the tick boxes). The next
  heading keeps its 8 px bare (`L.zone.after`). A dim quest's name is up to 15% brighter there, as on your card.
- **Setting** (Textures > Opened zone): "Faint map" (14, the default) or "Plain" (9: the darker ground alone); Strength 10 to 200%, 100 as
  picked; Darker 0 to 100%, 50 as picked, 0 none at all.
- **The first heading's map** starts at the pane's very top, flush with the header (`L.listPad.top`); it had 22 px. Your card keeps its own 10.
- **What the client does**: what you explored lies over the bare map, so each 0.22 counts twice; the approved picture has both. Where
  nothing is explored (a city) the one is drawn as strong as the two (`Logic.FadeOnce`), as the headings are. A part not explored yet is fainter.
  First built a third too weak (the picture taken for one layer): found in game, measured against the picture. Now within 1.3 of 255 of it over all 50 zones' own files.
- Every map as light as the next: `L.openZone.at`, each one's brightest tenth. **A new place in `L.headSpots`: measure it anew.**
- Weakest contrast over 8 zones, grey, green, orange, red names: 5.0, 8.5, 6.2, 4.0 (before: 4.1, 6.8, 6.5, 4.2).
- Not picked: quests stepped in, a line down their left side, a frame, the heading's colour carried down, hairlines between the quests,
  the drawing alone (10), the heading's colour in the closing line (15), a stronger drawing (16).
- In game 23 Dec: Ironforge, Moonglade, Mount Hyjal, Stratholme opened, the first heading flush (your zone first off, as a preview), the settings
  page; measured, Moonglade 27 of 255 against the picture's 30, Hyjal's mountains 26 against 27. Not seen there: Plain, the sliders moved, a raid.

## "You are here" pressed in again
The user: "It used to be like pressed in looking. Why isn't that there anymore? I want that back." It went with round 53's borders:
the picture they picked there ("5b") was drawn without it. Back as it was in round 47: the small dark well with its thin gold edge, the
same as the header's square buttons (`tag` in `HereArt.lua`, `L.here.tag`). The card's other borders stay gone. In game 23 Dec; not on a dungeon's card.

**The row on one middle** (the user, 23 Dec: "not correctly vertically aligned ... ensure that this entire row is"). Measured on their
screenshot: the name and the count stood half-way between the card's light and the line under the heading, the arrow, the box, its pin
and its words half to one pixel lower. Now all are on it (`L.here.up`), a dungeon's icon too: the box 27 px high (28 before), 6 px clear
over and under it; its words the count's size (they were a size smaller, which can't sit in the middle of whole pixels).
A dungeon's name that ends too near the box (The Temple of Atal'Hakkar, its icon after the box): the pin alone, no words.
In game 23 Dec (Eastern Plaguelands), measured there: 6 px over and under the box, all parts on the middle. Not in game: a dungeon's.
