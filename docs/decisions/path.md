# Decisions: the path over the map, and the book

The world path in the band over the map (World, the continent, the zone) and the round icon in the window's corner.

## The book in the ring, and the path cut in the stone (24 Dec 2026, round 71)
The user, of the round icon and the world path: "do we need to use codex maybe to generate an icon, or do we use one of the icons that we
actually have for the add-on"; "what we could do to this world path to bring it more in line with the theme that we have for the entire
rest now of the add-on". Stills in the chat, seven icons and five paths: "Use B, Blizzard's newer book. And for the world path ... I think
4 works well. The cut in stone variant." Then, shown in every state and theme: "Build them".
- **The book:** the game's newer painting of its quest log book (atlas `questlog-up-c60`), 94 px wide in the ring, its corners just clear of
  it, on a black disc (`F.bookBack`: the painting has no ground, the older one had). Turned down: our own icon made round, the book with
  our "!", two painted by Codex, the ribbon alone. The add-on list keeps our own icon.
- **The path** (`UI/Map/MapPath.lua`, `L.mm.path`, art `PathCut`, `PathArrow`): no red, no arrow fills. A pointed groove after each step, as
  the one between the two headers; the place shown lit from its foot, its name gold; a step under the pointer lit a little, white; a soft
  arrow where a step has a menu, up while it is open, on the names' middle. World alone is the place shown, so it is lit. Turned down: the
  arrows in quieter colours, one box as All / Ready's, a box a step, words alone.
- **Its colour** (Theme colours > Place name on top): World is part of it, no longer of "Buttons"; that colour is the light's, and the names' and arrows' follow it
  as light as they are (`Core/OwnColors.lua`). Its offered colours are lighter than they were: a light, not a fill.
- My call: the light starts at the groove; in the picture 3 px of plain stone lay between them on its left.
- In game 24 Dec: book, grooves, names and light within a pixel of the picture; World alone, a continent, a zone; both lists; the pointer on
  each; Edit mode's box. A step's name stayed grey while its list was open (white in the picture): white now, and seen by the user ("Yes, all good"). Not seen: a dungeon, a path
  too long for the bar, other themes, another colour picked in Edit mode.

## The world path over the map (22 Dec 2026, round 44 part 4)
Its look then (red, brown and gold arrows) went in round 71, above. What stays:
- The docked map's nav bar lies clear (alpha 0) over it, so its clicks, menus and tips are the game's own; nothing hooked.
  Ours follows its buttons (`ns.SyncPath`). A bar too short shows "..." first. From the review: the bar is clear only
  while our path shows (a map the fight holds after the window shut keeps its own), and World's button, which reaches 15
  over the next, takes clicks only to its point (`ns.HoldNav`; `ns.FreeNav` gives both back).
- No map in the slot: the same path as a label.
- The user, same day: "the clickable area for the dropdown is extremely small. My intuition is that you're able to click on the
  entire box and it would open up that dropdown." So the place shown opens its list from all of it, and lights with
  its name. On a step before it the name still goes to its map, the rest opens the list. The game's own button
  reaches further (`fitMenu`; given back by `ns.FreeNav`); its list hangs where it did.
My calls: names keep the bar's own places and the small size (10.5); the band behind keeps the header's own fill, so both
headers match.
