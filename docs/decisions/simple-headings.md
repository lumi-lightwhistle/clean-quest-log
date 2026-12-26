# Decisions: Simple headings, the mark, and what lies behind the quests (round 74, 24 Dec 2026)
Settings > Quest list > Appearance. The other headings: `zone-headings.md`, `carved-lines.md`; the ground behind an opened zone: `open-zone.md`.

## Simple (was "Thin line"; the saved value is still `line`)
The user: "I want the thin line approach to be basically the one where it's like it's headerless almost ... just like the title and how it kind
of like fits in ... we move then like the zone title to be like ... a bit more left ... a bit more compact"; "our simple offering for the
quest log". Four rounds of pictures drawn with the add-on over their own list.
- **The name alone**, over the quest icons' left side (20 px in), no line after it. The arrow comes with the pointer, after the words. How many
  quests only while the zone is folded, right after the name.
- **A fine line between every two zones** ("Go with 3, the fine line between. That I'll lock that in"): none over the first, nor under your card;
  one under the last zone's picture.
- **Every zone's row is 44 px, folded or open, its capitals exactly in the middle** ("make them all consistent in the same size, making sure that
  they're properly vertically centered ... a wee minimum height"). An open zone's first quest is 32 px under its name, 6 px under its last one.
  Each row starts on a whole pixel (`L.zone.snap`), or the name and the lines round to different ones. The seven sizes of Size and order
  still count: Bar height and Gap between zones make the row higher, Gap to headings moves the quests (`Core/Layout/ListSize.lua`).
- **A dungeon's, raid's or battleground's painting** behind it, faint, at the right, from line to line, folded too; a zone's map behind its quests and
  its name. Their light up a fifth under the pointer. No ground, shades or shadow of their own: it lies straight on the list's background.
- With Zone maps off the list's own picture shows behind everything, but plain stone under a painting ("so many overlaying textures", `panel-texture.md`).
- Your zone's card as before, with no picture. The quest chain always has its zone maps, whatever is picked here.
- Not picked: 20 px and tighter spacing with no lines, one ground behind a zone's name and quests, headings of three groups, coloured words,
  a coloured edge, lines at open zones only (E).

## A heading with nothing to show is a Simple one (25 Dec 2026)
The user, of Booty Bay with a line after its name in a list of maps: "that is not a valid style of what is there currently. All these
things should always adhere to something ... it should fall back to like, I don't know, like the simple one that I have currently."
- With Zone map or Old paper, a heading with no map and no painting (a class, a profession, a place nobody knows) has Simple's words: the bare
  name, how many only while folded, the arrow under the pointer, a fine line over it (`K.IsSimple`). Its row is as high as the list's
  others, and its quests keep their ground. A carved one needs no picture and stays carved. The old line after the name is gone.
- **Towns** (Booty Bay) wear their zone's map from our own list (`Data/Towns.lua`, names from the game), with or without Questie (seen in game): a newer Questie
  knew Booty Bay's quest under no zone, and its map went (the user, 26 Dec: "a fix where it's not as fragile on Questy"). A place not on the list:
  Questie, by its quests, else by its name (`ns.Questie.AreaNamed`). A class or a profession has no area of its name.

## The mark, on every heading
The user: "I would love for them to be able to like choose either icon or the word and select whether they want it to be beside the name or to be to
the right" (`UI/List/HeadMark.lua`).
- **Icon or Word** (Dungeon, Raid, PvP); **By the name or At the right**. To begin with as it was: the icon, at the right.
- At the right: where the icon was, before the count; with Simple, which has no count there, over the tick boxes.
- With a word by the name the number comes first ("Stratholme 4 Dungeon"): "Dungeon 4" reads as a name.
- "You are here" stands left of a mark at the right; where a long name leaves no room, its pin alone.
- The sort panel's groups and the settings' pictures keep the icon at the right.

## Inside a zone: two switches (since round 82 two sliders, 0% is off: `settings.md`)
"The zone maps toggle should be ... in the section where it's titled inside a zone ... not just relying on them putting the strength down to 0. I
think we need to be intentional behind what we provide on the UI."
- **Zone maps** and **Dungeons, raids and PvP**, for every heading, both on to begin with; under them Darkness and Strength (10 to 200%; 0 is gone).
- A save with the strength at 0 has both off now (`migrate`, `Settings/Settings.lua`). The grey note under Map strength is gone.
- A control with nothing to do is faint and says why: Zone headings' Strength and Darkness with Simple, Strength with both switches off.
- One's own switch counts on your zone's card too: the picture behind its quests goes, its heading's stays.
- A battleground has no big painting in the journal, so its small one lies behind its quests, in the drawings' brown (new with the other headings).

Built 24 Dec 2026, compared pixel by pixel with the approved pictures. In game, 24 Dec: "Looks good". Suite simple. A second reader's eight finds are mended and
tested; the one to remember: the arrow's strength goes with its colour (`K.PaintArrow`), as SetAlpha is undone by the next theme.
