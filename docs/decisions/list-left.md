# Decisions: the quest list's spacing: its left side, its highlight

## Marks on one line, names on the next (23 Dec 2026, round 50)
The user: "equal amount of space to the right as there is to the left ... give a wee bit of room to breathe". Shown 23 px
each side of the icon: "How far from the left? Should it be under the accordion arrow? Should it be off center? How close
should things be? ... How balanced?" Five layouts drawn beside 9 px (before) and 23; picked: "Build 2" ("Lined up, a little
air"). In game pixels (`L.zone`, `L.quest`):
- The quest icon stays: its room to your card's line (11) and the list's side (23) is the tick box's at the other end.
- A zone's arrow is centred over the quest icons (it was 5.5 left of them), as its count is over the tick boxes.
- A zone's name and a quest's level start at one place (`L.zone.x`), 16 clear of the icon; the quest's name 12 after its level.
- Not picked: 12 or 23 to the level; the icons pulled left under the old arrow; quests stepped in under the zone's name, as
  Blizzard's (it cuts the most names short).

The one gap after the level, whatever its letter, stands (the user, 23 Dec: "they're all flush ... That's the way all of
them should be").

In game 23 Dec, measured on the user's list: each as above, within 1 px; the user: "Looks right". Not seen there: your card,
`[60R]`, `[60+]`.

## One gap, and the highlight from side to side (23 Dec 2026)
The user, of the light under a lone quest in Stormwind City: "a spacing review on the highlight here ... Spacing left, right,
up, down, spacing between it and its zone header, and the zone that comes below it". Measured on their screenshot: 5 px bare over
it, 9 under it, 6 between two folded zones; 20 before the quest icon but 8 after the tick box, then 8 bare to the headings' end
(the scroll bar's lane), and the headings 4 short of the frame. Drawn: 6, 8 and 12 px everywhere, each from side to side. Picked:
"2, Even". Built, in game pixels:
- **8 bare everywhere** (between zones: flush since, `open-zone.md`): from a heading's map to the next one's (`L.zone.above`), from a map to a quest's light (`below`), from a
  light to the next map (`after`, new). In your zone's card too, down to its line (`L.here.padB`, 9; was 10).
- **From side to side**: a row's light (the pointer's, the picked quest's, a heading's white) and the headings' maps end at the
  list's own side, 20 past the tick box as they begin 20 before the icon. The rows, the tick boxes and the slim bar are where they
  were; the bar lies over the light. The list's scroll area reaches the side as the chain pane's does (`L.ls.w`; the bar's
  lane `L.thumb.w`, 6.5; its place: below). This changes "their bands stop 1.5 before it" (`list.md`, 17 Dec).
- Left alone: 4 over and under the icon and the tick box inside the light.
- In game 23 Dec (the user's picture); a light under the pointer not seen there yet.

## One gap round your zone's card, and the bar's own track (23 Dec 2026, round 53)
The user, of the held card in game: "equal spacing between the stickied sections left and right, but also top and bottom between
it and the quests that then start to come below it ... the scroll bar kind of goes up as well ... It feels a little bit too
close-knit." Measured on their screenshot: 11 px to the frame at both sides and to the line over it, but 20 to the next zone; the
bar 1 px from the card's corner and 5 from the frame, starting at the card's foot. Drawn: 8, 11 and 14 px all round. Picked: "1,
Even all round". Built, held or scrolling:
- **The gap**: `L.here.card.pad` (10; 11 seen) on all four sides, the next zone's map as far below (`L.here.below`, 13; was 22).
- **The shadow** ends at that map (`shade`, 11 out and 2 down; was 24 and 5): the old one halved its top line's light there.
- **The bar** (`K.Track`): from level with the first zone under the held card, else that gap under the list's top, to the same gap
  over the list's foot; midway between card and frame (since 31 Dec 2026 between the tick boxes and the frame, `scroll-bar.md`). A drag follows the shorter track. The page's, the chain
  pane's and the tray's bars are as they were (`L.lbar`).
- Not picked: 14 (the card's inside tighter); 8, as between zones (closer still).
- In game 23 Dec, measured: 11 px on all four sides, the bar 3 from the card and 3 from the frame, 10 over the list's foot; dragged,
  at the list's end, folded, and with "Stickied at top" off (the card shows its quests again). The user, of the card: "Yes, it's done".
