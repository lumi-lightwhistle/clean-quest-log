# Decisions: the medallions' seat (round 63, 23 Dec 2026)

What the medallions are, their sizes, the count and reputation's own: `page-rewards.md`. Here: how they stand out on the
dark rewards bar.

- The user asked for "colors or like changes to the color to help it stand out a bit more", then: "I was mostly just
  wanting to get like the actual glyph of my medallion ... be in different colors". Sixteen shades of the ring: "I don't
  really like any of them. Are you able to look into other ways that we can kind of use what we have today, but make it a
  bit more noticeable here on the rewards background?" Of sixteen ways: "I'm leaning towards a couple 35, 36, 38, 29".
- **Picked, of variations on those four: 43, "I like the look of 43"** (35 and 29 together): today's bronze ring and
  picture as they are, set into the bar in a round dark seat, with a fine line round it in the colour of what it pays.
- The line: XP violet, reputation blue, money gold, silver or copper by the largest coin it holds (`C.rwMedal`), the same
  in every look; the ring still takes the look's tint. The same seat on the bar and on the paper.
- The art: `Media/MedalSeat`, one white line on a black well, tinted (`tools/make_art.py`, `medal_seat`). It is 48 px for
  the 65 it covers: larger, the line comes out thinner and harder than in the picture picked.
- The XP icon is cut in a little (`rw.medal.xpCrop`): its own grey edge showed at the top of the hole.
- My call: rows of medallions, when they wrap, stand 6 apart (were 4), or two seats would touch.
- Turned down: ten new designs of the medallion (1 to 10), sixteen shades of the ring (11 to 26), glows, plates and other
  lifts (27 to 42), the raised rim with the picture's colour on the ring (45).

In game 23 Dec 2026 (XP alone): "Yes, they look good."

## The spacing round them (23 Dec 2026)
The user: "I'm just kind of wondering about maybe spacing now between, like, with the XP and the medallion itself. Whether
we need to kind of do like some sort of spacing review here now as well, especially whenever we have like XP, gold, and
reputation." The line had left 6 px to its figure (10 before it) and 20 between medallions. Of two options: "Build 50".
- The figure 10 px past the line (`rw.medal.gap`); medallions as far apart as the row lets them, up to 36 px (`wide`), never
  under about 18 (`gx`): with three the row fills the bar from "Rewards" to its end.
- A row of its own starts with its line under the R of "Rewards" (`left`; it stuck out 6 px).
- Figures, and "Rewards" beside them, 1 px lower (`down`): their digits sat that much over the medallion's middle, measured
  in the user's screenshot.
- The gaps to the divider count from the line, not the ring (`out`): 4 px more under the medallions, and over a row of
  their own. Without items the bar keeps its height.
- Not picked: 49, the same gaps always (24 px). Dropped: 14 px to the figure (some bars grew a row).

In game 24 Dec 2026: "looks good, commit it".

## Their size, a setting (31 Dec 2026)
The user: "maybe like a slider to like allow us to change the size of the reward icon medallions ... I would like to maybe reduce
its default size by 10%"; from pictures of 70, 90, 100 and 120%: "Do the medallion update and setting".
- **90% as it comes** (`medalSize`, 70 to 120 in fives; 100% is the 24 of 14 Dec), for players from before too: Settings > Quest page,
  "Reward icon size", under the reputation's switch. Pointed at, all the medallions stay bright.
- The ring, its picture, its seat and line follow (`L.SetMedalSize`); the figure, the count's badge and the gaps stay. The bar is as
  high as they need: 4 px less at 90%, the text's gain. The first one's line stays under the R of "Rewards".
- In the hand they grow and shrink with it, between the steps too (`fine`).
- In game 31 Dec 2026: 70, 90 and 120% on the settings' example page, 90% on three quests' pages. Not: a reputation's.
