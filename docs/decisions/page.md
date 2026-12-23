# Decisions: the quest page

The quest page, word for word: its title and type, goals, the dividers and the button strip (the rewards are in
`page-rewards.md`, the turn-in in `page-links.md`, the chain's header in `chain-panel.md`).

## The user's decisions in the build plan (PLAN.md §2, 9 Dec 2026)
4. Share uses the real share call, enabled only in a group when the quest can be shared; grey otherwise.

## Open deviations (BUILD-NOTES: reported, not "fixed")
- **From M4:** the divider before "Turn all on" (PLAN lists none); the long-chain title knot sits 4.3 units left of
  the mock's (our fixed content width 380.53, the mock's longchain page has no scrollbar); the drop cap's height
  uses the game's Friz cap (27.0 against the mock's 27.3). Of the four M4 items unchecked in game, the shimmer and
  the shadow are now checked; Read aloud with the rules and switching in combat are not.

## The quest page review (14 Dec 2026; memory `cql-page-review-round`, notes `cql-page-review.md`)
The user asked for an "impeccable review" of Map mode's quest page and the list's zone header (no Codex). Playground
https://claude.ai/artifact/Fq2e6kihHBVXSoUhUEzC96, source `..\CQL-session-prompts\30-page-review\`. The codes are the
user's picks; what each means is from the notes.
- Round 1, picked T0 O1 M1 R3 S3 G1 B2 E1 W2 D2 Z3; built and checked in game:
  - T0: the title band as it was (with R3 its rule a hairline). O1: goals as "Name: 1/12", done ones "(Complete)" in
    `#5b4a30` (`C.goalDone`). M1: the turn-in line "Turn in to NPC, zone" with a map icon; the coordinates only in
    its tooltip.
  - R3 "Ledger caps": headings in Friz 9 capitals, `#57391a`, over 0.7 hairlines (alpha 0.55) across the page; the
    knot and diamond gone. S3 Compact: pads 10 / 12, blocks 6, heading 11 / 4. G1: margins 16 each side, the scroll
    bar inside the right one.
  - B2: the scroll bar 3 wide, shown only while the pointer is on the page. E1: the page's last 22 units fade (a copy
    of the pane's art), hidden at the end. W2: rewards in one column, cells up to 260 wide (a 3-slice name plate).
    D2: the drop cap's ink `#2a1606`.
  - Z3: the zone row in Morpheus 14 `#e9c46a`, with a line and `ZoneDiamond.tga` running to the count
    (`UI/List/ZoneRule.lua`).
- Round 2 (same day): the user found the built headings (Friz 9 caps) too small and took "Clear" (from notes):
  headings in Friz 13 capitals in ink, 14 above each, the chain link's gap folded into it; the page's top pad 13; the
  XP and money plates as wide as the item rows; "Choose one:" over choices and "Also:" after them, only when there
  are choices.
- Since changed: Z3's Morpheus and gold went the same day at the user's ask (the zone name Friz, off-white `e4dfd2`),
  its line and diamond on 15 Dec ("Quest focus from the list"); the headings' capitals and the title's font in
  "Swap's right-click Back and the page's type" (next section); M1's line there and in "The page's turn-in line and
  chain line clicks"; W2's cells, "Clear"'s plates and its "Choose one:" / "Also:" in "The rewards block"; R3's
  hairlines are soft rules ("The rewards pinned", 15 Dec).

## Swap's right-click Back and the page's type (14 Dec 2026)
The user on the page: "I don't want the Morpheus font for the quest title. It looks a little bit too weird. I'd rather
it just be a normal title where it's not all uppercase, and I don't want description to be all uppercase either, and I
don't want rewards to be all uppercase either", in "the font that is used in the ... body".
- The title is Friz at the scale's 14 (`heading`) in C.title; Description and Rewards are written as is (Friz 13, ink).
  This undoes the capitals of the page review's "Ledger caps" and the Morpheus title; the drop cap stays Morpheus.
- Later the same day, asked what font Blizzard's quest pane uses for its titles (QuestTitleFont, Morpheus 18) and whether
  to match it, the user picked "Morpheus 18, as Blizzard": the page title is Morpheus at the scale's `title` (18) again;
  Description and Rewards stay Friz as written.
- The turn-in line: "make it so as the map icon is actually on the left-hand side of that line ... consistent with what we
  have for the quest chain bit below. And then maybe make it a slightly different color, maybe like a tinge of blue". The
  icon sits as the chain link's (L.link), the whole line in C.turnin (blue), C.turninHot under the pointer.

## The rewards pinned, bigger medallions (14 Dec 2026)
- Softer dividers on the quest page (15 Dec 2026, relayed). The user: "is there any way for all of the dividers that we
  have on the quest page be a bit better? Maybe kind of like following the pattern that we have elsewhere, where it's
  kind of stronger in the middle and it kind of fades out towards the edges. I just want them to be softer, overall.
  As you can see here in the rewards section divider bit, it is cutting through the reputation badge." Every divider
  on the page is now a soft rule (`K.SoftRule`, `PageInk.lua`): two even halves, clear at both ends and full only at
  the middle, as the chain panel's rule. That covers the title's and the headings' ink rules, the pinned block's
  Rewards rule, the compact strip's divider (top to bottom) and both lines of the engraved groove (was full across its
  middle half, "long ends"). Colours and peaks as before (rule 0.55, groove 0.6). The pinned Rewards rule sits a
  heading's gap (3) under a reputation count's badge when the medallions share Rewards' line (the badge hangs 6 under
  them; only then is the block 6 taller).

## The page's footer: one button bar (round 39, 21 Dec 2026)
Playground https://claude.ai/artifact/3BRb6eugJ2MUNLURCgvvei. The user: Abandon / Untrack / Share "makes no sense"
on the list, where no quest is open; "I don't think we need the height top and bottom ... increase the button widths
... so those buttons look like they're actually part of the UI". Picked "One bar": the three buttons one red bar in
thirds, the page's whole width (110 each), 19 high (art 16.7), no room around them, page 7 taller. Then: "I want the
buttons to be flush with the corner grips ... of the quest page": the strip's gold seam went too, so the bar's top
meets the page's foot (the page 446, was 435) and its foot the footer's seam.
- Built: `L.strip` h 19, `L.PlaceButtons` (thirds), `UI/Footer/Buttons.lua` (caps only at the bar's ends, the art
  drawn past its clear margins so the red fills the box, a dark / light line at each join).
- The bar shows with the page only (Swap.lua, SwapMotion.lua: it fades with the page); the list runs down to the
  footer (465, was 435: 26 rows, not 24).
- The popup's buttons keep 19.4 (`L.pop.btnH`).
- Then (the user's screenshots): gaps at the bar's ends and over it. The end caps now reach past their clear sides
  (`clear.s`), the top and foot margins measured on today's buttons, and the page has no foot line: the rewards' plate
  meets the bar.
- A greyed third keeps the lit art's gold top and bottom rims (the user: grey ones made Share look "lost a pixel in
  height"): strips of the enabled atlas's own edge rows over it (`L.buttons.rim`).

## The approved page: level line, goals, folds (round 44 part 3, 22 Dec 2026)
From Iteration 8 of https://claude.ai/artifact/BX3iZGp8kZVGyBGarE5iSR ("Quest log polish"), approved 22 Dec 2026. The
picks: a level and zone line under the title; "Objectives" as its own heading with its count; the map's icons in front
of the goals as the hint; 22 above them, 4 between, 24 below (picture pixels, 1.8 a unit); from six goals on the
finished ones fold away; an unfinished quest's mark grey with a note saying why, never as if ready. Kept: the font
sizes, "(Complete)", the drop cap, the parchment.
- **The line** (`K.AddLevelLine`, `PageBlocks.lua`): "Level 59 · Dungeon · Blackrock Depths", its kind's icon before
  it, "Ready" with the game's "?" or "Failed" at its right. It replaces the chips and the step page's own line.
  Since changed, with "(Complete)", "of N done" and the headings' rules: `page-head.md` (23 Dec).
- **The goals** (`PageGoals.lua`): the icon Questie marks each with (its own, as a speech bubble for someone to talk to,
  else its kind's: `Q.KindIcon`, the player's choice of it), a dot when no place is known, a tick when done. Under the
  pointer a goal with a known place lights edge to edge and a tooltip beside the page says where (at the pointer it hid
  the goal's count), or the map's own label where the map shows it; a click goes there (`map-light.md`).
- **The fold**: "5 finished" and an arrow under the goals still to do; a click opens it, a new page opens folded.
- **The note** (`Logic.TurninNote`): "Not finished: 7/12", "Not finished: 1 of 3 goals", "Failed. Abandon it and
  start again"; by the map's grey mark and in the turn-in link's tooltip.

My calls (not in the picture, or against it): where the line is too long for the zone, the kind's word goes first (its
icon stays): "Level 54 · Blackrock Depths"; a lone finished goal doesn't fold (a row for a row saves nothing); one
goal reads "Objective" with no count; goals wrap instead of being cut, so a count never hides; a goal without a known
place takes no pointer; the mark's rings are grey too, and it has no glow even where Questie already shows its "?";
the map's full label under the mark waits for part 5; the heading's gap is 24 px (13.3) everywhere, was 14.

In game 22 Dec 2026 (Game classic, Midnight, Slate): no goals, one, two, three done, the fold opened (test goals: no
quest in the log had six), the hover, the grey mark and its note.

## The paper's edges (23 Dec 2026)
The user: "On the left hand side of the parchment there's about like a pixel between it and the wall, and then on the right hand side
there's also a couple pixels between it and the frame. Is that intended, or should that not be the case?" It was not: our own dark line
down each side (from the first design; now only the one along the top), and two black columns at the right of Blizzard's picture, 4 px as
stretched. The picture is cut before them (`L.page.old`) and runs 2 px on under the gold lines (`tuck`). What stays is the gold lines' own
dark rim, 1 px left and 2 right (measured in game, 23 Dec).

## The paper (round 57, 23 Dec 2026)
The user: "see that parchment paper that we're using? If it's possible to get a higher quality version of it or upscale it". It was
Blizzard's quest log paper, 287 x 464 px stretched to 598 x 803. Shown as pictures of their own page: that paper enlarged, its torn edge
redrawn (2.4 MB); the game's Spellbook page; its two pages as one sheet; it golden; it pale. "I really like the spellbook page number 2
... It does look crisp ... slightly tone down the brightness that is in the middle"; of a little softer (2a) and even (2b): "Build 2b".
- **Built** (`PagePane.lua`): atlas `spellbook-page-right-c60`, the part `L.page.paper.cut`. The client picks its size: on the user's
  screen 1620 x 1364 (file 8116704), more pixels than the page needs; else half that. The `-2x` names in its data are not names to ask
  for (23 Dec: none such in game). In the old paper's colours: 14 % greyer, and added to itself, more to the right (`C.paperLift`); then
  `Media/PageShade`, a soft brown over its bright middle.
- The fade at the end of the text wears the same three pieces, cut to its strip, through a mask (`Media/PageFoot`); another step's
  page makes all of them paler. A client without that atlas keeps the old paper.
- In game 23 Dec: a quest from top to end of its text, and another step's page; within 3 of 255 of the picture the user picked. The user: "Keep it".
- 17 KB more in `Media`; about 16 MB of graphics memory while it shows (the atlas's whole file). The text reads as well as before.
