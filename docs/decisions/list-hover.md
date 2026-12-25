# Decisions: the light under the pointer in the quest list (rounds 55, 58 and 62)

## The light under the pointer comes softly (round 55, 23 Dec 2026)
The user, with the brighter headings in the game: "Scrolling over a lot of them kind of feels laggy ... make it snappy again or make it
feel good and not like it's flickering like mad". The light jumped on and off, and 30% brighter made each jump bigger.
- In over 0.09 s, out over 0.16 (`L.rowFade`), soft at both ends, from wherever it is: a heading only brushed past hardly lights
  (**replaced by round 62, below**: at once, out over 0.1; `paint`, `UI/List/RowInput.lua`). Headings only: on quests too at first, until the user saw it (next).
- While the wheel moves the list nothing lights under the pointer; the row it ends on does, 4 units before it lies still, and a cut
  title's name waits with it.
- A press lights its row whole at once. A hidden window, or a row that shows another quest now: no fade, dark at once.
- `ns.Gradient` fills one pair of colours over and over: a crossing made about 20 new ones, each a table of functions; now none.
- The full light and the rest are as they were. The sort panel's groups still light at once.
- In game 23 Dec: a heading's light on and off 0.21 ms, now 0.045; down four headings, then a wheel notch each way: the row between never lit;
  `/cql check`. Not seen there: a press, a cut title's name, your card.

## Pointed at, the map lights up; a quest's light is there at once (round 58, 23 Dec 2026)
The user, of three pictures: "I like for the hovering the zone names, I like A, the map lights up." And of the soft light above, on
quests: "the more I drag it, the more it looks like a snake following me. I don't want the animation thing to apply to quest titles. It was
just the zone titles, zone headers."
- **A**: nothing is laid over a heading's map any more (was a white wash): the name white, the map brighter as before, its two thin lines 1.1
  as bright and 1.9 as strong (`L.rowLight.lines`; `tintLines`). Blizzard's own headings light by their own art too.
- A heading with no map (Simple, Carved lines, or none known) keeps the white light. The sort panel's groups: as they were.
- **A quest's light is whole, or gone, at once** (`go`, `UI/List/RowInput.lua`): each row left behind glowed on for 0.16 s, a tail of three or
  four on a quick sweep. While the wheel moves the list it still waits.
- Not picked: B a light from the heading's foot, C the map opening out to the left end.
- In game 23 Dec, `/reload`: headings pointed at, a zone and a dungeon, lit by their own maps; a fast sweep down and up your zone's five
  quests: never more than one lit. Not seen there: a press, the wheel, a heading with no map.

## A quest's light: "8 Pale light" (round 58, 23 Dec 2026)
The user, of the amber band (round 44): "it's the hover there that I'm not quite liking ... it's come from the days of us being smooth"; of six
bolder ideas: "I didn't want it to be more busy. I just wanted to improve what the highlight I have currently is or does"; of four calm
ones: "do number 8."
- The same band with no yellow in it: even, pale (`C.rowLight`, the chain panel's own, so the two match) and added to the stone, which shows
  through, not laid over it. Pointed at 0.11, the picked quest 0.052, a press 0.165; 0.78 of each on your zone's lighter card
  (`L.rowLight`; `light`, `UI/List/RowArt.lua`). First copied to the game it was a white bar: `SetAlpha` had wiped its strength (`quirks/drawing.md`);
  the stub does the same now, so a test sees it.
- A heading with no map: white, even too. The amber pair (`rowTop`, `rowFoot`) is gone.
- A red title, the hardest: contrast 3.3 on Collections, 3.4 on Deep book, 3.1 on the card (was 3.4, 3.4, 3.0).
- Not picked: Blizzard's own (a gold glow behind the title), today's gold at 70%, the same pale light fainter; before those: a light from
  the foot, a gold edge, two lines, the stone itself lit ("scrap every idea").
- In game 23 Dec, `/reload` (10:45): a quest pointed at on your zone's card and in an open zone, one held down, the picked quest at rest and
  pointed at, one row lit after a wheel notch; `/cql check`: no errors (its one failure is round 57's page art). Not seen there: a red title,
  a heading with no map.

## A quick sweep lights every heading: "2, at once, then a quick fade" (round 62, 23 Dec 2026)
The user: "whenever I go down kind of quickly, it looks like it skips some. Actually, I can't see things smoothly highlight as I'm going
down." Of pictures 1 to 4 (today; at once and out over 0.1 s; softly in over 0.04; at once and out over 0.25): "Build 2".
- **Why**: the light needed 0.09 s on a heading. Ten headings passed in 0.4 s got 26 to 36% of it, in 0.2 s 3 to 13%; and 4 px in 40 between two
  took no mouse.
- **At once, out over 0.1 s** (`L.rowFade.outT`; `go`, `step` in `UI/List/RowInput.lua`): each passed is whole, one or two behind it fade.
- **No strip between two**: a heading takes the mouse as far as its map reaches, 3 px over and under it (`row.past`, `UI/List/ListRows.lua`).
- **Jumped over**: the game looks at the pointer once a frame; the headings a quick one passed since the last look light as well
  (`jumped`; up to `leap`, 240 px).
- Why it doesn't flicker as before round 55: then the list went dark in the 14 px between two headings, at each one; now one is always lit.
- The look is round 58's "A", untouched; quests as they were; while the wheel moves the list nothing lights, as before.
- Checked in game 23 Dec (90 frames a second; a recorder over `/run`): step by step down eight headings each reached 1.00, no frame of 132 dark;
  strides over one heading and jumps over four, down and up: each jumped over 0.91 or more. So a leave and an enter in one frame do share `GetTime()`.
- `IsMouseOver()` leaves the hit-rect insets out (in game: false in the strip, true with the reach as offsets): hence `row.past` in `K.Rehover`.
- The user's own quick sweep in game, 23 Dec: "Smooth now". The wheel was not tried there (the list was too short to scroll).
