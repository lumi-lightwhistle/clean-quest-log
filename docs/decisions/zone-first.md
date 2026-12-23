# Your zone first (round 41, 21 Dec 2026)

Playground: https://claude.ai/artifact/HzXcP5pD5MEARKUJY5yPJA. **How it looks now: round 47, at the end.** Built in
`UI/List/ListHere.lua` (the order's rule:
`Logic.HereOrder` and `Logic.Rows` in `UI/List/ListRules.lua`); tests `tests/test_here.lua`.

## The first picks
The user's picks, word for word: "Setting: 'Show my current zone first' (Quest list page, new Order section), starts On;
Your zone's look: Here panel; Other zones: Game's order; No quests where you are: Say so; In a town with its own
heading: Town, then zone; Changing zone with the log open: Moves at once." And: "I like these settings, but I'm not
too sure about having the font size increase be a thing. I do like the panel approach though that you're doing. I
just don't think we should change the font sizes."

Built: where you stand, not the map's zone (the town's heading, then the zone's). The headings that are yours go
first, the rest in the game's own order. No quests there: your zone's heading with "No quests here" (not while
searching or, until 23 Dec, on Ready). The panel's rows at the list's own font and size; its name gold, "You are here" with the map's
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

## A raised card, no gold wash (round 47, 22 Dec 2026)
The user, of the held section and its button: "It's hard to notice it ... it doesn't feel like it's actually in theme
... Maybe it needs rounded borders ... there's too much space at the top. At the bottom ... we have the yellow divider.
And then there's space and then a drop shadow. That seems wrong. That should be more flush. And then black hold should
have adequate spacing above it ... the yellow background is pretty distracting. Is there any other kind of way we can
have this bit look pinned or stickied even whenever it's not stickied".

Playground: https://claude.ai/artifact/JW8EWttRD4yNSRzSBvLsbq (six sections, three icons, three buttons, three labels).
The picks, word for word: "Section: Raised card; Shade: As drawn; Room inside: 8; Room before the next zone: 22; Icon:
Map pin; Button: Rounded; "You are here": Tag".

Built (`UI/List/HereArt.lua`; sizes `L.here`; art `Media/Here*`, `Card*`), replacing the wash, the fading gold line and
the map's arrow of 41 to 41c:
- **The card**: 9 px corners, a thin gold line, a soft shadow, a little lighter than the list; 10 px clear of the pane's
  top and sides (this supersedes 41c's "flush"). The same held or scrolling. A row's light ends at its sides.
- **The room**, in 4K pixels from letter to edge: 18 over the name and under the last quest (were 32 and 17), the
  shadow from the card's very edge (was 9 px off it), 32 before the next zone's name (was 19). Folded, 18 under the name
  too: the picture had 15 at both, but there the name would jump as you fold it.
- Held, a second shadow comes in as rows go up behind it. The list's two fades now cover the pane's whole width, so the
  scrolling card fades with its rows; the scroll bar lies over them.
- Checked in game 22 Dec (two zones in one card, held and scrolling, folded, the button on, off and hovered). Found there
  and fixed: the held shadow was drawn at full strength and over the card's gold line (`docs/agents/quirks.md`).
- **The pin**: the game's `Waypoint-MapPin-Tracked` / `-Untracked`. **The button**: rounded as the tick boxes; lit, a
  gold line and glow; off, the untracked pin dimmed. **"You are here"**: pin and words in a small dark well.

## Nothing here: the card stays (23 Dec 2026)
The user, in Ironforge on the Ready tab with the pin lit: "whenever we have it selected that we show like nothing for
current zone ... it still does the kind of UI, but it's very bare minimal ... it does Ironforge, but then for the quest
list it just says you have nothing here or something even better along those lines"; "basically an empty state."

Built (`Logic.Rows`; part of the pin, no setting of its own): with the pin on, the card shows on All **and Ready**
(before, Ready dropped a zone with nothing ready). Your zone's name, "You are here", and one line in the count's grey:
"No quests here right now"; on Ready with some of its quests unfinished, "Nothing ready yet, 2 in progress"; with
nothing ready anywhere, "Nothing is ready to turn in". Not while searching, nor in an empty log. A town with nothing to
show under it has no heading of its own when its zone has quests to list. Checked in game 23 Dec: Hillsbrad (no quests)
on both tabs, Ironforge (one unfinished) as a preview.

## The heading fills the card's top; room under every heading (23 Dec 2026)
The user, of the held card in game: "make the zone header bit here flush with the top whenever it's stickied", and "there
needs to be a bit of spacing between the first quest and the zone header", the party pill smaller if need be. Built first
as the whole card run up to the bar over the list; not that: "I didn't really want you to actually like remove the style
of the bubble ... I wanted it to be flush with the top border of it".

Built: the card round and 10 px clear of the list's top as in round 47, held or scrolling; its first heading's map goes up
to the card's own gold line and round its corners (`L.here.padT` is `L.headMap.over`; masks `Media/CardCorner*`,
`UI/List/HeadMap.lua`), with no thin line of its own there. Folded, the map fills the whole card. With "Thin line"
headings the name sits 13 px under the card's line (was 18). Every zone's first quest lies 8 px lower (`L.zone.below`),
5 clear of the heading's map. The party pill: `party.md`. The user, in game, 23 Dec: "Looks good".
