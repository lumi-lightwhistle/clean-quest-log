# Sorting the quest list (round 54, 23 Dec 2026)

Built in `UI/List/SortRules.lua` (pure), `ListSort.lua` (the button), `SortPanel.lua` (its panel), `Settings/Sorting.lua`
(saved); sizes `L.sort`; tests `tests/test_sort.lua`.

## The user's words and picks
Asked for "a sorting button, which would sit in between these two icons" (the map pin and the red plus), to "move dungeons
or instances to the bottom", "raids ... before dungeons, or dungeons to be before raids". Picked from pictures:
- "I really like number 6. I think that's bang on what I kind of had in my head": a small panel, the groups dragged into order.
- "Regarding the icons ... can we go for number 1?": an arrow and three lines, drawn by us in the pin's gold.
- Then Clean Quest Tracker's sorting in a zone, by difficulty and "completed quests to top or bottom", "into our sort as well".
- "Build 6B": those choices as the game's own round ticks (6A was Settings' buttons, 115 px shorter).

## What it does
- **Four groups**: zones, dungeons, raids, battlegrounds, that order to start with. A class's or a profession's heading counts as a
  zone. In a group the game's order stays.
- **Quests in each zone**: easiest first (the default, the game's own order left alone) or hardest first. No "Off", unlike the
  tracker: the log is lowest level first already, so Off and Easiest would be one list. Quests of one level stay as they were.
- **Ready quests**: mixed in, at the top or at the bottom of their zone; with hardest first too, each lot hardest first.
- The three are apart: hardest first doesn't regroup the list. All, Ready and a search are sorted alike; folded headings stay folded.
- **Your zone first** goes before any of it, on its card, a dungeon or raid too.
- Choosing Ready opens the first ready quest of the order the list is in.
- Out of the box: these groups in that order, easiest first, the ready ones at the bottom (the user's own, 24 Dec 2026, `settings.md`; it was the
  game's order). Saved account-wide.

## The button and the panel
- The button: as the pin (its square, its lit look), 6 px from it and from the fold button; the tabs moved 42 px left. Lit while the
  list is sorted in any of the three ways. A right-click puts all three back (since 23 Dec, round 66: to how they come, ready ones at the bottom, and lit only when
  you sort another way; `settings.md`); since 24 Dec the groups' order too, being part of how it comes.
- The panel: the game's menu art, laid twice so the list doesn't show through it. It stays open while you pick, the list
  following; it shuts on a click elsewhere and with the list. Picking up a group picks "My order" (a click alone picks
  nothing); the list follows as it passes each place. No glide. The groups are greyed while the game's order is on, bright under the pointer.
- Settings > Quest list > Order has the same three; the groups are dragged in the panel only, and the row says so.

## In game (23 Dec 2026)
Seen: the button and its three looks, the panel as drawn (its corners, the ticks, the greyed groups), a drag with the list following,
hardest first, ready at the top and at the bottom, a search, Ready, your zone first over it, the panel shut by a click elsewhere, by hiding the list and
by opening a quest, the right-click; `/cql check` all pass. No quest of 39 out of level order, so easiest first is the game's order.
Fixed after it: a dragged group trailed behind the pointer (the game starts a drag late); it is dragged from the press now, seen in
game too: slow, in one jump, and a click alone. Maximised, the game's own map has no list, so no button; the panel shuts as it opens.
Not seen there: the settings rows, a raid's or a battleground's heading in a real log, the list on the left, combat.

## Left out
Four orders by name in a menu (5) and a click through them (7); "A to Z" and "By level" (the log is that already); newest,
nearest or most experience first (too much); labels or lines between the groups: their colours part them.
