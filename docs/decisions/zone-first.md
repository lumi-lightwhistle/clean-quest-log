# Your zone first (round 41, 21 Dec 2026)

Playground: https://claude.ai/artifact/HzXcP5pD5MEARKUJY5yPJA. Built in `UI/List/ListHere.lua` (the order's rule:
`Logic.HereOrder` and `Logic.Rows` in `UI/List/ListRules.lua`); tests `tests/test_here.lua`.

## The first picks
The user's picks, word for word: "Setting: 'Show my current zone first' (Quest list page, new Order section), starts On;
Your zone's look: Here panel; Other zones: Game's order; No quests where you are: Say so; In a town with its own
heading: Town, then zone; Changing zone with the log open: Moves at once." And: "I like these settings, but I'm not
too sure about having the font size increase be a thing. I do like the panel approach though that you're doing. I
just don't think we should change the font sizes."

Built: where you stand, not the map's zone (the town's heading, then the zone's). The headings that are yours go
first, the rest in the game's own order. No quests there: your zone's heading with "No quests here" (not while
searching or on Ready). The panel's rows at the list's own font and size; its name gold, "You are here" with the map's
arrow at the heading's end (before the count since round 44). A zone change redraws an open list at once.

## The second round (41b)
The user asked for "an option to easily turn this on and off from the quest view", "a slight gradient of yellow, as a
background to that panel", a setting so the panel "actually disappears whenever you scroll down ... rather than it
being stickied", and a line "stronger in the middle, and then it kind of like gradients out towards the edges". Then:
"Yes, go with your recommended, but make sure you have scrolls away as like a actual settings thing that we can, like,
the user can turn off and on within the settings page. Also, can you make the search icon in that header a bit
smaller?"

Built (the recommended picks):
- The list header's switch: the map's player arrow, a square just left of All (41d: after Ready); lit gold while on, grey while off; it
  fades and hides with the tabs under the search. Its tooltip names the setting.
- Held at the top by default; Settings, Quest list, Order: "Keep it at the top" (41c: "Stickied at top"; Off: it scrolls away with the rest
  of the list), greyed while your zone isn't first. Held only while the block takes at most half the list.
- A gold wash, 16% at the top fading down the block (`C.hereWash`); the line under it gold, strongest in the middle,
  fading out at both ends (`L.here.line` 1.6); held, a soft shadow below.
- The search glass 15 (was 18).

## After the first look in game (41c)
The user: "Instead of the text where it says keep it at the top, say keep it sticky. Or just make it say Stickied at
top. Also, can you reduce the yellow background a tad? Also, you can see that the yellow background doesn't expand to
be flush with the very top of the quest list, and also doesn't expand to be to the very right either. It should be
flush. ... Also for the divider, where we have the divider, there should be some adequate padding above and below it
to help with the separation."

Built: the row reads "Stickied at top". The wash 12% (was 16%). The panel and the wash cover the list pane's top and
right edge (past the scroll area's 4-unit inset and the bar's lane), held or scrolling. The line has 5 units of room above
and 5 below (`L.here.padB`, `padA`); a scrolling block's next zone sits that much lower.

## The switch after Ready (41d)
The user: "Can you move the icon where it says show my current zone first? I move it to be to the right of ready and to
the left of the collapse and expand all button." Built: All | Ready, then the switch (`L.here.switchGap` after Ready),
then the fold button (`foldGap` on); the tabs shift left to make room. The search's well still ends at the fold
button's gap, so it covers the tabs and the switch, which fade together.

## Both off by default (21 Dec)
The user: "Make the default for show my current zone first off." "And make the sticky default off as well." Built:
`zoneFirst` and `zoneHold` default off (`Settings.lua`): a fresh install lists the log's own order with no panel. The
switches save true or false, so a player who set either by hand keeps it. Supersedes "starts On" above.
