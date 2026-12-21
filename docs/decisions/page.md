# Decisions: the quest page

The quest page, word for word: its title and type, goals, the turn-in and chain lines, the dividers and the button
strip (the rewards are in `page-rewards.md`).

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

## The page's turn-in line and chain line clicks (14 Dec 2026)
The user: "Turn in to Calor, Duskwood" (Worgen in the Woods) and "Sven Yorgen" (Sven's Camp, complete) gave "no
highlight and no ping" when clicked; the "Quest chain" line should close the chain on a second click, a toggle that
shows open and shut as the map's chain button does.
- A click on the turn-in line turns the docked map to the NPC's zone (`D.Focus`: `C_Map.OpenWorldMap`, also after the
  user browsed away; a map the game shut opens again) and marks the NPC (`UI/Frame/MapPing.lua`): Blizzard's own map
  ping rebuilt in our frame on the canvas (its `MapPinPingTemplate`: `UI-Minimap-Ping-Expand` grown 0.5 to 1.2 over
  0.575 s while it blinks twice, two loops, at the ping pin's scale and level; what `PingQuestID` shows), and the game's
  POI glow (`UI-QuestPoi-OuterGlow`, added, warm) under it while the turn-in stays picked. The game's ping itself is
  not called (`PingQuestID` / `PingPin` acquire pins from our code: taint, as above). No sound.
- Where: Questie's finisher pins for the quest on that map (read only: `QuestieMap.questIdFrames`, a frame's data /
  x / y / UiMapID; one per spawn, at most 4), else the NPC's place from Questie's data with the game's turn-in POI
  drawn there (disc + "?", greyed while the quest isn't ready: Questie draws no finisher before then). The same with
  every "Show quest areas with" choice. Not built: calling Questie's own `MapIconFlash` (it hides every other Questie
  icon and sets its waypoints' solo mode). Look chosen without a mock: it is the game's own ping.
- Hover: C.turninHot, underlined as the chain link (one-line form), the icon lit (its copy added at 0.6), a tooltip:
  "Turn in to NPC", the zone and coordinates, "Click to show NPC on the map".
- The chain line: a toggle (`ns.HideChain`, the Quest tab in the tab place). Open reads as the map's button lit: the
  chain icon lit (added copy) and the underline kept; it follows the button, the row menu and Esc (`ns.SyncChainLink`
  on every drawer render); its tooltip says Show / Hide.
- The two lines moved to `UI/Page/PageLinks.lua` (PageBlocks.lua was over 400 lines).
- Then the user: "whenever they click that one, that it just makes it close the quest chain box" (the drawer hid the
  ping): a turn-in click shuts the chain's drawer (`want` off and saved); the tab place has no drawer to shut.
- The ring at Blizzard's size was too faint on the 4K screen: it is added (ADD), 64 grown 0.5 to 1.5, over two added
  warm glows (64, alpha 1). Then the user: "make it do the ping twice at max ... And then slow it down by about 1/5":
  one loop (two flashes) and `L.mm.ping.pace` 1.2 on the grow and the blinks (about 1.4 s in all). Game-checked.

## The chain line reads pressed while the chain shows (17 Dec 2026)
The user asked that the "Quest chain" line show the chain panel is open; of the playground (round `41-chain-open`,
https://claude.ai/artifact/EeGJEiUisPG5NLD8AdoUbR): "go with pressed, but you can remove the underline. I don't think
we need the underline really."
- Open: the line sits in a pocket (the rewards' hollow, `Media/RewardHollow` nine-sliced on its own frame under the
  line, `L.link.pocket`), its arrow pointing left (at the chain over the map), the icon lit as before.
- Then the user (17 Dec, a screenshot): "remove the underline, especially whenever we hover ... similar to ... the
  turn in line, where we ... lighten things"; the pressed spacing "on all sides is not equal"; "round the corners just
  a tad". So: never underlined; under the pointer the text brightens (`C.linkHot`) and the icon lights, as the turn-in
  line; the line no longer sinks (that made the gaps uneven), the pocket 3.6 clear of the ink on every side (measured
  in game); corners about 2.5 units round (were about 1.6).
- The click presses it: the pocket deeper while held open, a shallow one while held shut. Replaces "the underline
  kept" in the clicks entry above. Not taken: the lit bar, the gold rail, an arrow pointing down. Game-checked.
- Then the user: "drop the underline on the turn-in line too": under the pointer it only turns C.turninHot with its
  icon lit. Replaces "underlined as the chain link" in the clicks entry above.
- The click is one smooth change (17 Dec 2026). The user: on a click it "presses down, and then whenever you release, it
  goes to then a different shade"; "it smoothly presses that background bit, which is the end result"; no middle step.
  From the button's down the line takes the look the click leaves (arrow and lit icon), the pocket easing in or out
  over 0.15 s (smoothstep, `L.link.pocket.ease`); the release changes nothing; let go off the line, it eases back.
  Replaces "the click presses it" above. In game, recorded at 60 fps: each click one rise or fall over 9 frames, no
  step.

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
