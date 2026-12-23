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

## Both off by default (21 Dec; on since 23 Dec, `settings.md`)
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
- **The card** (its line, shadow and ground: now round 53's, below): 9 px corners; 10 px clear of the pane's
  top and sides (this supersedes 41c's "flush"). The same held or scrolling. A row's light ends at its sides.
- **The room**, in 4K pixels from letter to edge: 18 over the name and under the last quest (were 32 and 17), the
  shadow from the card's very edge (was 9 px off it), 23 before the next zone's name (`list-left.md`). Folded, 18 under the name
  too: the picture had 15 at both, but there the name would jump as you fold it.
- The list's two fades now cover the pane's whole width, so the
  scrolling card fades with its rows; the scroll bar lies over them.
- Checked in game 22 Dec (two zones in one card, held and scrolling, folded, the button on, off and hovered). Found there
  and fixed: the held shadow was drawn at full strength and over the card's gold line (`docs/agents/quirks.md`).
- **The pin**: the game's `Waypoint-MapPin-Tracked` / `-Untracked`. **The button**: rounded as the tick boxes; lit, a
  gold line and glow; off, the untracked pin dimmed. **"You are here"**: pin and words.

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

## Darker, then the map down the card (23 Dec 2026; both replaced the same day by round 53, below)
- "Should this have the option to have like a darker background, against it to kind of help denote it being sticky": the card
  20% black in place of its faint light.
- "now it looks quite dark ... is there any other way that we can kind of like help do this background": of six ideas, "Go with
  number 4", the heading's map going on down behind the quests. Still so (`L.headMap`; mask `Media/HereFade`), part of Headings >
  "Zone's map" and its strength: one picture on from the heading's slice, as large, 300 px down at most, never as far as the map's
  torn edge; two headings in a card, each one's to the next; none under a folded one or with "Thin line".
- **What the slice shows lies under the tag** (round 51, `panel-texture.md`): "You are here" hid it, so the card's map starts 45 px
  higher (`L.headMap.mineUp`).

## Smooth brown stone, fewer borders (round 53, 23 Dec 2026)
The user, of the held card: "The border makes it look a bit busy because then it's, you know, the border then has spacing around
it with more borders and such ... from a glance that it is like a stickied or a elevated section, you know, pinned to the top."
Shown as pictures only, seven sets. Turned down: a gold wash, a dark curve behind the names ("disjointed from the header"),
lighter parchment. Liked: the thin line under the heading, crisp borders, "that wee light shimmer". Picked: "Go with 5B."

Built (`HereArt.lua`, `HereMap.lua`, `HeadMap.lua`; `L.here.card`, `L.headMap`, `L.headPlace`), held or scrolling:
- **The card** is a surface of its own: the Collections window's smooth stone, warmed a little, lighter to its foot, with a soft
  shadow under it. Another look's card is its own colour (`Logic.CardTint`).
- **Borders gone**: the gold line round it, the light in its top, the dark box round "You are here" (back since 23 Dec: `open-zone.md`), the line over its heading,
  the 20% black, the held panel's second shadow. In their place one light round its edge, a screen pixel wide (`CardRim`).
- **The heading** keeps its map's colours and the thin line under it, now from the card's left side. Folded, the same picture as
  open. A light zone's map is dimmed to the others' (`calm`; each map's light measured, the third figure in `L.headMap.at`).
- **Behind the quests** the map is a faint drawing in the card's brown, not its own colours, as on WoW Forever's Professions cards.
- **A dungeon or raid** with a big painting in the Adventure Guide (26 of them) shows that, one picture from its heading on down,
  brown behind the quests. Its blue or green stays in the heading, as the user asked. Onyxia's Lair, the battlegrounds and
  WoW Forever's own have none: the bare card.
- **Its icon** stays in the quests' column of chain icons, "You are here" on its left (the user's ask).
- **Dim quest names** are up to 15% brighter on the card (`C.hereBright`).
- In game 23 Dec: held, folded, scrolled; two dungeons as a preview. Found there: with "Stickied at top" off the card hid its quests
  (`docs/agents/quirks.md`); the scroll area lies a level higher (`ListPane.lua`): seen right in game.
- Weakest quest name, drawn from the add-on's code: 6.8:1 (Tanaris) to 8.7:1 over all 50 zones' maps; Tanaris was 2.9:1.
