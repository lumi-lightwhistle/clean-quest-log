# Decisions archive

Superseded text and build logs, word for word (split 16 Dec 2026); the current decisions are in `docs/decisions/`.

## The user's decisions in the build plan (PLAN.md §2, 9 Dec 2026)
3. The cog opens a compact Blizzard drop-down (MenuUtil) with the 20 idea switches in two groups plus "Turn all on".
   No settings window in v1.

## Themes (docs/history/THEMES-PLAN.md section 6, the user's answers, 10 Dec 2026)
1. **Classic stays.** Today's look is kept as a fifth theme, `classic`, and is the default setting until a painted
   theme is approved ("go with your recommendation").
2. **Two detail levels per theme.** The user: "is it possible to do the options with their default concepts and
   then do another set which drop the default concepts ... So it'd just be extra options if people wanted like
   different levels of visual fidelity." So each of default, alliance, horde and elune comes as **Full** (the
   concept as drawn, with its extras: lantern, candles, quill, coins, banners, long spikes, leaves) and **Trimmed**
   (extras off, the frame about 15% slimmer).
3. **The XP outline sits inside the bar in every theme, `classic` included.** The user: "I want you to do the dashed
   outline inside the bar for everything." This changes `classic`'s pixels on purpose.

4. **The Default set is approved** (11 Dec 2026). The user: "go off and build what you have right now, and we can
   always change that kind of stuff later if need be." T0 is closed; T1 wires Default (Full and Trimmed) in code.

**T1's build choices** (11 Dec 2026, docs/history/THEMES-PLAN.md section 8, Codex "Verdict: Go" round 5; the user's to overrule):
- The pick is in the cog menu after "Turn all on": a "Frame" title, Classic / Default, then Full detail / Trimmed
  (greyed in Classic). `ns.db.theme` / `themeDetail` fall back to `classic` / `full`; nothing is built in Classic.
- Full and Trimmed differ only by scale (no extras: decision 2's extras were cut in the 11 Dec consistency pass).
- The art sits over the panes at level +21 (the approved mock draws the left rail over the list's edge); the title
  chrome, the template's title, the close box, the toolbar and the toast go to +22. The NineSlice and the knots hide.
- The drawer skin is **deferred**: the drawer's height varies (about 80-422) and T0's chain border doesn't fit a
  short chain. Its `chain_*` TGAs, and `edge_*`, `xp_cap`, `xp_tube`, `xp_goal_tick`, stay in `Media/Themes/default/`
  unused; the user, 11 Dec: "Keep them for now" (ask again before deleting).
- The closed drawer's tab moves out to the painted edge: +18.7 (Full) / +15.3 (Trimmed); open, it is unchanged.
- The XP bar FINAL is Default's bar (round 5's rules: the blue leaves out a ready selected quest; levelUp lights the
  crest; the selected quest's dashes turn green when it would level you), on P1's footer (bar 771, crest 28 at
  807, 529.2). Classic keeps today's bar with the inset outline (decision 3). No shimmer on the painted bar.
- The ready tooltip's "it's the dashed part" is dropped when no dashes are drawn (the ready XP already levels you).

## Panes: "P · C0 on frame plate" (11 Dec 2026; `..\CQL-session-prompts\17-build-handoff\BUILD-BRIEF.md`)
2. **Built on today's frame first** (the user's pick of the milestone, 11 Dec): the sections, seams, plate, strip,
   footer and tooltip, with the panes' tops kept at v 66 under today's toolbar until header-ux round 2 is built, and
   today's XP bar art until the XP bar FINAL is built. The page's text keeps its place (padL 17 + 2.465).

## Build 1: headers (11 Dec 2026; the user's "Yes, build it" for the panes mock P, builds 1 to 3)
4. **Until build 3:** Map opens and closes today's drawer, and is greyed (with a tooltip) when the drawer can't open
   (no chain, or no Questie). The drawer's tab is hidden, so the wax seal is unseen until the map drawer replaces it.

## Build 2: chain and tray (12 Dec 2026; mock P open, builds 1 to 3)
1. **The wider window replaces the drawer.** Map (or the page's red chain line) opens the chain pane inside the
   frame: the window widens by 258 (836 -> 1094) to the right, at once (no tween), its left edge kept; the frame's
   right side (Classic and painted Default Full / Trimmed, baked by `tools/themes/bake.py`) moves out. Shutting puts
   the window back on the anchor it had, unless the player dragged the wide window (then its left / top is kept).
   The sliding drawer, its edge tab, the stone and the wax seal are gone (`tools/names-removed.txt`).
6. **The tray** (BUILD-BRIEF §5): chain rewards (XP, steps, reputation summed per faction over every step, the final
   step's items), a picked step, ready to turn in. Items come from the final step's details when the game has read
   them, else from Questie's item index (`Data/QuestieRewards.lua`, built in 2 ms slices); the index can't tell a
   choice from a fixed reward, so its items are labelled "Item" / "Items", never "Choose one". Not built: "an
   objective picked on the map" (build 3).

## Build 3: map (12 Dec 2026; mock P open and BUILD-BRIEF section 4, builds 1 to 3)
1. **The user's answers:** Default theme only; Esc shuts the pane first (as build 2); the map is open by default.
2. **The map spans the pane** (254.6 wide, 169.8 high at the art's 1024 x 683 aspect, its 2.22 rule under it). The
   mock's map is 7.2 narrower and leaves a dark strip at its right (a mock glitch), so the chain rows sit 4.8 lower
   than in the mock. Open deviation.
3. **The game's own art:** the map's art layer (`C_Map.GetMapArtLayers` / `GetMapArtLayerTextures`) and the explored
   overlays (`C_MapExplorationInfo.GetExploredMapTextures`, drawn as Blizzard's `MapExplorationDataProvider`), all
   checked in the Forever UI source; the mock's `art\zone-maps\*.jpg` stand-ins are not shipped.
5. **Map for any quest once Questie is ready** (`ns.PaneCan` drops "has a chain"): a quest with no chain shows the
   map and "Where to go" (its sub-header reads "Where to go"); Map's greyed tooltip now says "No quest selected." or
   "The map and chain need Questie."
6. **Dungeons** (replaced 12 Dec: entrance zone, see "The test-and-fix pass") show on their own map (`ZoneDB:GetUiMapIdByAreaId`) at zoom 1, not fitted to the art's bounds; their
   label ("X is inside", the dungeon, "Dungeon · entrance in Y") and chips "Inside X" / "Turn in Y". Open deviation.
7. **The fold button (− / +) on every quest**; folded is view state (`S.mapShut`), kept across quests, not saved
   (open after `/reload`).
8. **The page's turn-in icon only where it fits:** the line keeps build 1's one-line rule (key, 5, value); the
   10-unit icon follows 4 after the value only when the line has room, else it's left off and the line is unchanged
   (6184's line in the mock has no room; a wrapped line never has one). The value is the link either way (hover
   colour, "Show on the map"). Open deviation.
9. **Held on the edge:** only the picked step's and the turn-in's pins (the mock's `edge()`); an objective's pin
   outside the folded strip is cut off with the map (its lit area shows the way). The picked place's pin comes first,
   so no "+N" bead hides it; a held pin under a bead has no pointer.

## The test-and-fix pass (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\ingame-test-and-fixes.md`)
5. **Reward plates** (XP, money) are the game's `UI-QuestItemNameFrame` as three slices at the item cells' scale:
   joined to the icon, the cells' height, the text 8 in from the icon and centred; 5 between the plates. Replaced by
   medallions and ink rows (the rewards round, 14 Dec 2026, last section); Blizzard's block keeps its own.
8. **The Map tab's tooltip** follows a click ("Open the map" / "Close the map").

## Design round build C: the Map tab B1 and the pane's header (12 Dec 2026; `BUILD-PICKS.md` build C)
The user's picks: the Map button **B1 Tab** (playground `m=B1`), and **no** map icon before the zone in the chain
pane's header (`mapico=0`: it repeated the lit Map tab). Mock `dr.js` `MAPSEG.B1`, `dr.css` `.drB`, `.hovbg`,
`.hl.on.hov`; renders `design-round\renders\map\B1_*.png`. Codex review owed after 16 Dec.
1. **The Map tab** keeps build 1's tab (the map scroll icon 13, "Map" 12, lit 2 % to 15 % gold and underlined while
   the pane is open) with B1's changes: **no rule before it**, `pad` 7.2 each side (`L.pageHead.map.pad`), and a
   **hover state**: shut, a white fill 0 % to 6 % and the label #f0e6c8; open, the gold fill 5 % to 22 % and the label
   #ffe46b (`C.headOnHover`); the underline only while open. Greyed (no Questie, no quest), it takes no hover fill.
   No gold line bridges into the pane's header (that was B2).
2. **Not as the mock: the tab ends 6.67 from the header's right end**, the test pass's inset for every header's last
   item (item 7 of the test-and-fix pass), where the mock's B1 ran flush to C2 (the mock predates that inset).
   **Changed by the user, 12 Dec** (after the in-game check): the tab is flush to C2 as the mock's B1
   (`L.pageHead.endGap = 0`); the 6.67 inset stays for the headers' other end items (the fold button, World map).
3. **Greyed** stays the header's off colour #6f695e with the icon desaturated at 60 %, as before; the mock greyed the
   whole tab (grayscale, 62 %), a neutral grey about #767676.
4. **The pane's header**: the map icon and its 5.6 gap are gone (`L.wing.icon`, `iconGap` removed); the zone starts
   6.67 in, as every header's first item.
5. The cog's builder moved from `UI/Header/Toolbar.lua` to `UI/Header/TitleBar.lua` (`ns.BuildCog`, still called
   last by `ns.BuildToolbar`, so the build order and the frame tree are unchanged) to keep Toolbar.lua under 400 lines.

## Design round build D: the XP bar (12 Dec 2026; `BUILD-PICKS.md` build D)
1. **Painted themes only** (the XP bar FINAL, `UI/Footer/XPFinal.lua`): the design round drew that bar. Classic's
   bar, its "+N" line and its two tooltips are unchanged.
2. **X3 Ice**: the ready part is `xp_fill_i`, cut from the mock's `dr_b_ice.png` (hud_b's luminance recoloured) by
   `tools/themes/xp_final.py`. The selected quest's dashes are 1.7 wide, 3.6 on and 2.4 off, `#dff8ff`, over
   `rgba(98,211,239,.24)` (green when it would level you: `#b6ff9e` over `.42`). Their long edges march toward the
   crest, one period every 2.4 s, by scrolling the `xp_dash` tile's texture coordinates in one OnUpdate (`F.xpf.fx`)
   that is set only while something moves and, as every OnUpdate, runs only while the bar shows. A calm glint (a
   34-wide band, `rgba(220,235,255,.42)`, added) crosses the ready part in the first 11 % of every 9.6 s.
3. **The level moment** (ready XP enough to level): the ready part is plain green from the start (no fade or change
   from the ice); one soft band 46 wide (`rgba(230,255,210,.55)`) sweeps across it in 1.6 s of every 8 s, eased
   (cubic-bezier(.45,.05,.35,1)); the crest stays lit (halo and core, as before) and warms once as the sweep lands
   (`xp_pulse`, opacity .25 to .85 at 23 % and back by 36 %). No boundary glow, flare or flashing.

From item 8 (its first change, R4's plate gone, stays current in `xp-bar.md`):
   - The dashes are a little bigger (4.2 on, 2.6 off, 1.9 wide; `L.xpf.dash`, `.period`) and run along the top,
     round the right end and back along the bottom, one period every 2.3 s (was 2.4): none at the left end, where
     the fill before goes on. The right end's corners are arcs of radius 3 (`L.xpf.round`; at the crest the notch's V,
     its corners radius 1, under the crest's frame), and the fill's right end is rounded to match (`xp_ghost_cap`).
   - The jitter was the 64-texel tile shrunk into about 11 pixels and only the long edges moving. The tile is now 16
     texels (8 tall, the stroke the middle 4 rows), and the path (`Logic.RoundPath`, open) is laid in pieces, each an
     ordinary texture whose texture coordinates run the tile along it (`Logic.Stripe`, wrapped along, clamped
     across), all scrolled together, so the dashes flow unbroken round the corners. Line regions were tried first:
     this client draws short slanted lines as specks or not at all, so the corners vanished.
   - The user then saw the bottom row a pixel thinner than the top: each row's box met the pixel grid on its own.
     The stroke is now a whole number of screen pixels and the two rows a whole number apart, inset alike (under half
     a pixel) from the fill's edges (checked in game at 4K: both rows 3.0 px, same sub-pixel phase).
   - `xp_notch` is no longer used (deleted, item 7).
   - When the selected quest would level you (the crest not lit), the crest's diamond moves with the bar (the user's
     pick of the options, "flowing + breathing"): its dashes go round it clockwise on the bar's beat (a whole number
     of dashes round it, corners radius 1) and its green fill breathes from 0.6 to 1.4 times `C.xpfDiamond`'s opacity
     and back once a beat (`L.xpf.breath`). The path code lives in `UI/Footer/XPDash.lua` (`ns.XPStroke`,
     `ns.XPDashPath`, `ns.XPDashMarch`), shared by the bar and the diamond; `xp_diamond` is no longer used (deleted).

## The quest list matches Clean Quest Tracker (12 Dec 2026; the user's eight asks, via the panel/Map/XP session)
3. **Left slot = chain only**: the ready ("?") icon is gone; the slot shows `ChainLink` (13, centred in the 14.4
   slot) when Questie has a chain for the quest, whatever the Type icons idea; the right-hand chain icon is gone.

## Footer round F6: the XP bar inlaid in the lip (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\footer-round\`)
1. No rim and no footer band: the panes end at sec.bot 535.2 (list and page +32.4); the footer seam is the
   channel's top edge; the footer is the 13.6 band down to the lip (its plate stays under the channel).
2. The channel keeps today's 12, resting on the lip (538.6 to 550.6), from under the left claw (14.5), its left end
   rounded (a circle-masked cap); the crest keeps today's 28, centred (813.5, 544.6), flush with the right claw.
3. Classic too: asked what Classic should do, the user picked "Same as Default": every theme draws the XP bar FINAL
   (Default's art). Classic's old bar is built but never shown (ns.RenderXPClassic draws it for the tests); its
   ideas End caps and Shimmer now change nothing on screen (Spark still does, on the inlaid bar).
4. After the user's first look in game ("Some clipping"): the footer seam crossed the crest and the frame's bottom
   rail hid its lower point, so the bar's top layer (crest, glows, centre text, hit frame) sits at L+22, over the
   seams and the frame art, as in the mock.
5. With the Map pane open the user asked "It should go up to the seam no?", after "Shouldn't stretch, should remain
   the same width and not intersect into the quest chain panel": while wide, the notch's point and the crest sit
   L.xpf.open further right; first 1.8 (the point on C2's gold line), then, asked which gaps to close, "Crest into
   the seam": 4.1, so the point covers the seam up to the chain pane's edge (831.6) and stops there. The left end
   stays under its claw; shut is unchanged.
6. Then: "The expbar shift when opening map - it should not shift at all. Should remain the same - can you move it
   even MORE right": one place, open or shut, no L.xpf.open; the crest's point at 831.6 (the chain pane's edge, so
   no further), fill bw 789.1, crest x 817.6. Shut, the crest lies over the right claw's inner edge.

## The chain pane: the whole chain, the party, the step's objective, Esc (12 Dec 2026)
9. The XP bar no longer moves with the selection (the user: "whenever I select different quests ... the ready XP bar
   changes ... the only thing that should be changing is the dashed line area"). Build D's rule took a ready
   selected quest out of the blue and drew it as the dashes after it, so selecting a ready quest shortened the blue
   (and lowered the ready count) and selecting another lengthened it again. Now the blue and its count are every
   ready quest (`Logic.XPBar`'s `R`, `N`); a ready selected quest's dashes lie over its own share at the blue's end
   (`ol.over`: no ghost fill, `UI/Footer/XPFinal.lua`), nowhere when the rest of the ready XP levels you; one not
   yet done keeps its dashes after the blue. So the crest lights (`levelUp`) whenever all the ready XP levels you,
   whatever is selected; the diamond is for a quest not yet done that would. The tooltip lists every ready quest
   under "Ready to turn in" and its mini bar shows a ready selected quest inside the ready part. Pointing at nested
   parts picks the narrowest (`ns.XPHover`), so the dashes on the blue open the selected quest's row.
11. The XP bar's segments: 15, not 20 (the user, 13 Dec 2026: "too many ... a bit squished"). The game's own bar
   (wow-ui-source `forever`, Blizzard_StatusTrackingBar/Camelot: `STATUS_BAR_NUM_SEGMENTS = 20` over a 1,192 wide
   container) has segments about 60 wide and 14 high; 20 over this bar's 789 made them about 39. 15 gives about 53
   by 12, the game's shape. `Layout xpf.segs`; 14 dividers.

## Pane sizes and long titles (13 Dec 2026; the user's picks in the pane-size round, `..\CQL-session-prompts\23-pane-sizes\BUILD-PLAN.md`)
- M2 (built): `Core/Widths.lua` `L.SetWidths(list, page, chain)` re-derives every box from the three widths; the
  default `L.DEFAULT_WIDTHS` is list 287.6, page 327.8 (text 283.7), chain 290.2, window 632.7 / 926.3: the
  playground's window widths (its panes measured 2.4 wider than the add-on's boxes, so its "text 286" is 283.7
  here). `db.widths` (nil = the default) is checked against the limits (list 250-470, page 300-620, chain 230-360,
  never wider than 1094). The painted rails are two crops of the baked rail meeting under the plaque and boss (no new
  TGAs); the page's buttons narrow to fit (98 wide at the default). The suites keep the mock's widths (the harness
  sets them); `tests/test_widths.lua` checks the default.
- M3 polish (its gold and arrow replaced the same day: "The unlocked borders in Edit Mode's blue" below), the user (13 Dec): "whenever we enter unlock mode, that we somehow highlight ... or show like a
  grabbable wee thing on the borders"; "a horizontal to horizontal arrow instead of the diagonal one"; the cursor "a
  little bit off" from where the border lights; and "some sort of in-game representation about how many pixels each
  window is ... for the people that are very pedantic, which is like me." Built: while unlocked each border shows
  faint gold and a grab pill (`GripPill`) at its middle; under the pointer a gold left-right arrow (`ResizeArrow`)
  rides just above the game's own pointer, whose tip sits on the border (first the pointer was hidden with a clear
  cursor texture, `CursorBlank`; the user: "it looks like you're hiding it by using a black box", so the pointer
  stays); each border's gold and pill are centred on its handle (the edge's
  were 3 off). While a border is hovered or held, each pane's width is drawn across it with end ticks and a gold-
  edged tag, in the numbers the user picked (290 / 330 / 290, `L.Shown`, chosen over screen pixels); drags step in
  whole shown numbers and list = chain snaps as shown. Not chosen: the game's diagonal `UI_RESIZE_CURSOR`, which has
  no left-right twin in the client.
- M4, the corner grip (13 Dec; `..\CQL-session-prompts\23-pane-sizes\CORNER-PLAN.md`), the user: "a grapple bit on the
  very bottom right. Corner of the entire thing ... resize almost the whole thing, but within reason, you know, like
  with like some limits." Asked "scale the whole window, or width and height?", the user picked width and height;
  the height limits "480 to 760" (today 558); no Codex. Built (`UI/Frame/Corner.lua`, `Core/Widths.lua`
  `L.SetHeight`): while the lock is open a grip sits just inside the window's bottom-right corner (the chain pane's
  while wide); dragging it sizes the last pane as the right edge does and the height (whole units, snap to 558
  within 8, 480-760), the top-left kept; the panes grow (more rows; text keeps its size), the strip, buttons, footer,
  XP bar and the selection panel's foot move down; a double click puts the default widths and height back and
  saves nothing; no drag in combat; saved account-wide in `db.height` (nil at the default). Hovered or held, the
  readout adds the height (a line down the last pane's right side). The list's row pool now covers the tallest
  window (it was 26 rows, 4 units short of the list's foot even at 558); the frame plate scales up evenly past its
  500-unit texture instead of reading past its edge.
- The grip's look, after seeing it in game: Blizzard's chat size grabber (`UI-ChatIM-SizeGrabber-*`), but its Up art
  in Edit Mode's blue was lost on the gold corner, so it uses the bright Highlight art at rest, 24 units, inside the
  corner, drawn over the XP bar's crest (the crest covers the corner while the map is shut). The user then: "Very
  hard to see the bottom border bit whenever it's overlaid over the crest. Is there any way to kind of like really
  enhance its visibility?" So it sits on a badge like the readout's tags: dark ink on a thin blue rim.
- The same day, the user: "Please ensure that all the borders that you have there are the same thickness. I can see
  that the panels borders, whenever they're blue, they are thicker than the one on the very far right. I want them
  all to be even." The right edge's blue rail is now the seams' 3.4 (it was 2), its glow likewise.

## The painted theme removed, the XP bar rebuilt (13 Dec 2026; the user, via the build-A session; screenshots of the bar and the list's left edge)
2. The XP bar "fully fleshed out, fully taking up the scope", filling the footer's section on its own (F6's 12-high
   channel sat 1.6 above the lip and under the seam): the channel is the whole section, sec.foot to the lip (538.6 to
   552.2), from the frame's left edge (sec.xl; no rounded end, no gap under the claw) to the crest; the fill seated in
   it 1.11 (2 px) from the top and the bottom ("it goes under the border above it. Seat it properly").
3. "The centre of the glyph on the right should sit exactly in line with the vertical border where it breaks into the
   quest area": the crest's centre on C2's (829.9) and on the section's middle (545.4), open or shut (the bar still
   never moves with the Map pane). Shut, it sits on the frame's right edge and reaches about 8 units past the window.
4. "The interval dividers look inconsistent (different shades) and make the bar hard to read ... taking inspiration
   from WoW Forever's own XP bar": the old `xp_div` was half see-through, so it took each part's colour, and 1.5 units
   drew 2 or 3 px. Now the game's posts (from the user's 4K crop of the game's bar, `10-xp-bar\site\art\hud_ref.jpg`:
   a 2 px light post between 1 px dark edges, the same on full and empty segments) in the frame's gold: a 4 px dark
   post with a 2 px gold core lit from the left, whole screen pixels (`ns.XPPixel`), the well's full height from the
   seam to the lip, opaque over every part. 15 segments kept (the user's pick). Picked from four renders at 1:1 over
   the user's screenshot (metal posts in the fill, metal / bronze / gold posts the full height); Blizzard's source was
   not downloaded (the crop was enough).

## The XP bar's intervals and square ends (13 Dec 2026; `..\CQL-session-prompts\25-xp-intervals\`)
**Picked (round 3, 13 Dec), word for word:** "go with the smooth wedge. With 10 intervals, wedge size of medium, the
wedge shape is a triangle, the wedge metal is the border's own rows mirrored. The bar edges should be flush to the
border, and the last mark should be even." Built: each mark is two teeth grown out of the border, one from the
footer's gold seam (`xp_tooth_seam`), one from the frame's bronze rail (`xp_tooth_rail`): a triangle 14 px wide at its
base and 10 px deep (8.6 after its cut tip), coloured with the border's own rows mirrored (the seam's for the top,
the rail's for the bottom), lit from the left, the border's dark line running on round it as its outline; 16 px
images drawn at their size in screen pixels (`tools/themes/xp_final.py tooth()`, the mock's algorithm). The fill is
flush to the border (`xpf.well.pad` 0: no dark band above and below; the fill's own darker rows stay). The bar's length
runs to where the crest's side crosses the middle of a top tooth's part in the fill. The crest sits one pixel under the
section's middle (`xpf.crest.y` 545.96): asked "is it possible for the glyph, the left and right points, to be the same
kind of vertical alignment as the center of the exp bar", measured: its points' lit rim was a pixel above the bar's
centre. The user also asked to see the selected-quest-levels-you state on the mock (added). Rounds 1 and 2 (my faint
line and ticks, the independent agent's 12 designs) were rejected for theme fit: "None of them kind of seem to fit the
overall theme". The first build's history, kept below: built before the pick (the user was asleep).
**Round 1's brief.** The user, on the rebuilt bar's 14 full-height posts: too many, "too cramped", "too visually
overwhelming", "doesn't look correct"; fewer, sitting a little within the bar as a hint, not its full height; near the
right end "there should be one more"; "no rounded ends", the fill flush with the left edge so even a few XP shows
growing. The mock (https://claude.ai/artifact/YSwAuBjQxLfwcuA1rxLmgm, at 1:1 over the user's screenshot) offers
15 / 10 / 5 / 4 / 3 intervals; ticks from the top, the bottom, both edges, centred notches, faint lines, full posts;
short or half; gold 2 px / 1 px, the game's 4 px post, a dark cut; the last mark even or at the crest's point; square
or rounded ends. The user went to bed before picking, so the top session asked for the recommendation to be built so
it is ready in the morning; swap it for the user's pick when they choose (all of it sits in `Layout xpf.segs` /
`xpf.post` and `place()` in `UI/Footer/XPFinal.lua`).
1. Built first (the recommendation, replaced by the pick above): 10 intervals (tenths of a level, about 60 units apart: the game's own segments are about
   60 wide), short ticks rising from the fill's bottom edge, a third of its height in whole pixels (7 px at 1.8), drawn
   as the game's post (4 px dark, 2 px gold core). From the bottom they sit in the fill's shaded half and never cut its
   bright top band; the dark edges keep them readable on purple, ice, the dashes and the empty channel.
2. The "missing" interval: nothing was miscounted (`Core/Widths.lua` moves `fill.bw` and `crest.x` by the same amount).
   The 15th mark was the crest's left point, and the crest is a diamond: at the well's top and bottom its outline is
   6.8 units (12 px) further right, so the last segment looked 85 px against 73 and ended on a slanted gold edge, not
   a post. Fixed: the bar's length (`Y.bw`, what `Logic.XPBar` fills and the posts divide) runs to where the crest's
   side crosses the ticks' middle height (3.79 units past the point); the fill past the point stays under the crest.

## Quest requests from trackers open this window (13 Dec 2026; the user, via the top session)
- Left to the game, on purpose: combat (the game refuses an add-on's `HideUIPanel` then, so the map opens as before),
  the gamepad UI (no gamepad support here; Questie and CQT both warn of gamepad taint), a quest the list leaves out
  (`OpenQuest` false), a map or popup that was already open, "Show quest map" / "Show on map" from a Blizzard menu
  (a menu is open while its item runs: the map was asked for), the micro button and anything else that opens the
  log without a quest (`ToggleQuestLog`). The L key and `/cql` are unchanged (`App/Keys.lua`).

## Non-goals (v1) (PLAN.md §7)
- The unlocked borders in Edit Mode's blue, no arrow (13 Dec 2026), the user: "it sits on top of the Blizzard cursor
  and it kind of like lags behind ... Maybe we don't even need the icon" and "make them like Blizzard blue of sorts,
  you know, like almost like they're in edit mode ... whenever we click the unlock, that those railings become like
  this Blizzard blue". Done the way Blizzard's Edit Mode does it (its source, `Blizzard_EditMode`: every movable
  frame gets a blue highlight, brighter under the pointer; the cursor is never changed): the drawn arrow and its
  per-frame OnUpdate are gone (the game's pointer alone, so nothing trails it); each border while unlocked is
  `C.editBlue` (#3fb0ff) at 0.85 where it was gold at 0.4; under the pointer a brighter blue glow 1.5 wider each side;
  the grab pills redrawn blue (`GripPill.tga`); the widths readout's lines and edge blue, its numbers white. Plain
  colour textures, not Edit Mode's `editmode-actionbar-highlight` atlas: its art couldn't be seen offline (the atlas
  site refused), so it's a choice for the in-game look. `ResizeArrow.tga` stays in Media, unused.
- No hooks on Blizzard's quest log, world map, micro button or quest links: L, `/cql` and `OpenQuest` open the
  window; everything else opens the game's map as today. (Lifted for requests to show a quest, 13 Dec 2026: "Quest
  requests from trackers open this window" above.)

## The list's rows, the breadcrumbs and the header's edges (14 Dec 2026)
- The user: the quest title "should start flush with like the zone name. Left aligned, and then the chain icon should
  kind of then be moved to the left". Now the title starts where the zone's name does (26.4) and the chain icon sits
  centred under the zone's fold button (`L.quest`).

## The rewards pinned, bigger medallions (14 Dec 2026)
- The divider above the pinned rewards (round 2, 15 Dec 2026): the user picked "Engraved, weight 2, long ends" from
  the dividers line-up. A 2-unit line of dark brown (C.rwGroove, 0.6) with a 1.2-unit pale lip under it (C.rwLip, 0.75),
  6 in from each side of the page, full across the middle half and fading to nothing over a quarter at each end (three
  textures a line, horizontal gradients); the pin's top 7 -> 9.2 to make room, as the mock. Was a 0.7 hairline.
- Checked in game 15 Dec: the groove draws as built (the dark line 137,95,44 then the lip 245,219,170 over parchment
  220,170,100; a wide zoom blurs the two into the parchment, so check it at native size). 80 ms into Back the text and
  the pinned block had both moved 26.9 units. The right-button squeeze (a Scale animation on F.page) shrinks only the
  page's own art in this client, not its child frames: the text and the pinned block both stay full size (as before).
- The engraved divider's lip (15 Dec 2026, relayed). The user: "for the engraved divider that we have at the top of
  the rewards section, where it's kind of got that white sheen, is it possible to kind of maybe not make it so white?
  Is it possible to make it like a lighter shade of the top bevel bit?" C.rwLip is the groove's own brown made light:
  hue 30 and saturation 0.68 as C.rwGroove, lightness 0.77 (236,196,156; was 255,238,198), alpha 0.75 as before.
- Measured in game (15 Dec): right-click Back animates (the page fades 0.95 to 0 as the text and the pin slide 4.3 to
  30, the list fades in). The squeeze (SwapSqueeze, a Scale animation on F.page) shrinks the page's own art only: the
  text and the pin keep their size with or without the pin (hidden entirely: the same), and F.pageArea is placed on the
  window (ns.Place(area, f, ...)) as in HEAD, so this is how it has always drawn here.
- The "away" punch back (15 Dec 2026). The open/back session's smoothing (DECEL 0.05,0.7,0.1,1 to 0.33,1,0.68,1) also
  drove the outgoing content's move, so the page's text left at 4.3 of 30 units in Back's first frame instead of ~13:
  the "pressed in, then away" the user missed. The outgoing move has the first build's curve again (AWAY in
  SwapMotion.lua); the incoming content and the fades keep the gentler ones. In game, Back per frame: text 14.1 at
  page alpha 0.94, 23.1 at 0.53, 25.9 at 0.04, then 30.
- A quick right-click finishes its press (15 Dec 2026). The user: "Yes, this feels right" (the pushed look), then
  "Yes, finish the press": let go over the page before the press has fully shown (`swapMotion.press`, 0.09 s), it
  stays pressed for the time left, then comes up and goes Back (`ns.SwapPressTakesBack`, called by Swap.lua's
  right-click; C_Timer). Held longer, Back goes at once on release as before. Measured in game on a quick click: the
  squeeze reaches 1.00 at 89 ms with the page sunk, washed and fully shown, then Back fades it (0.95 at 97 ms).
- Both motions as one dissolve (15 Dec 2026). The user: still "a jitter in the middle ... like it's going in steps",
  the crossfade's overlay not holding on a quick click; "make this 100 times smoother ... gliding along butter".
  Recorded per frame: the slide faded one pane out before the other in, so the middle frames were near-empty (Back:
  page 0.34, 0.10, then list 0.18, 0.36); the strong ease-out jumped 41-45% in a frame; the pinned rewards' medallions
  and the press wash sit above the list's frame levels, so they floated over it. Now (SwapMotion.lua): the list lies
  over the page, so only its alpha moves (out as a page opens, in on Back) and the page under it stays whole; the
  rewards' clip and the wash show as much as the page does (1 - list alpha); everything moves on one curve that starts
  from rest (GLIDE, cubic-bezier 0.2, 0, 0, 1: 2% in the first frame, half way at 20%); the old staging's `out` and
  `turnOut` are gone. In game per frame: page 1.00 on every frame of both styles; slide open list 0.97, 0.82, 0.65,
  0.51 ... and text 29.4, 24.4, 19.4, 15.6 ...; quick-click Back's wash 0.97, 0.77, 0.59 ... with the list coming in.
  Frame pacing seen (not changed, the user's settings): vsync off, the frame rate capped at 120 (~115 fps).
- (Moved from `docs/decisions/frame.md` 17 Dec 2026, when the grip went with "Under the list".)
- The handle (14 Dec, the grip art round: `..\CQL-session-prompts\32-grip-art\`, a playground of 13 handles, 11 painted
  by Codex): the user picked "13 Scroll Rod - Large - Soft". The pill (which read olive: its blue art under the gold
  tint) gives way to `GripRod.tga`, a dark wood rod with bronze ferrules and finials and a leather-wrapped grip, drawn
  across the panel 10 units high on the seam; hovered and held an added-light copy of it brightens it (0.22 / 0.38).
  "Soft" glow: the seam's glow 0.3 hovered, 0.55 held (0.3 leaning on a limit). The grip's hit is 12 units high.
  `GripPill.tga` is no longer used (kept until the user says).
- A wider grab (14 Dec, the user via the main session: "more forgiving", the art no bigger): the grip takes the mouse
  8 units up into the list's foot and 10 down into the page, across the panel (21.4 high in all, was 12). The list's
  rows stop 4 above the seam, so its last row loses at most 4 of its 18; the page's text starts 13 below, so nothing
  on it is covered. Over the page's Quest | Chain strip it reaches 3 down only, clear of the tab labels.
- Performance and smoothness review of both motions (15 Dec 2026). The user: the crossfade "doesn't load in as snappy
  as before" and the rewards, divider and frame look "really jittery"; asked to make both far more performant and
  smooth. Measured in game first: no performance problem (8-12 ms frames, ~107 fps, one relayout on the first frame,
  3 placements a frame after). What was wrong: (1) the crossfade's list faded out evenly over the whole 0.2 s while
  drawn over the page, so its rows lay over the page's text for most of the fade (the muddle seen as jitter), and the
  page came in on the gentler curve; (2) the slide moved by fractions of a pixel: text snaps to pixels, textures don't,
  so the rewards' numbers and icons stepped apart; (3) every frame re-anchored the page's text frame, even with nothing
  moving. Now (SwapMotion.lua): the crossfade's page comes in on the first build's snappy curve (SNAP) and the outgoing
  pane is gone in the first 30% (`swapMotion.out`); the slide stands on whole screen pixels (ns.XPPixel); a layer is
  re-anchored only when its pixel changes. In game: crossfade open, list 0.28/0.10/0.04 and page 0.41/0.64/0.74 over
  the first 3 frames, 0 placements a frame after the first (was 3); slide positions all multiples of the 0.556-unit
  pixel. test_swapmotion checks both, and that a crossfade frame re-anchors nothing.

## The list / page grip's drag (14 Dec 2026)
Moved from `docs/decisions/frame.md` 17 Dec 2026: the grip went with "Under the list".
- The user: "If I drag and I drag it below a certain point on the quest log, it jumps back up to the default position.
  And then if I do the same where I kind of go up, it does the same", and asked for the drag to be "very tactile ...
  to the highest degree of polish possible". The cause: a drag past a 0.1 / 0.9 share was read as "no split" and laid
  out at 0.4. Now `L.SplitHeight` holds any number at the limits (the list's 90, the page's 150) and only a missing
  or NaN split means 0.4.
- The feel (`UI/Frame/MapGrip.lua`): the grab's offset kept (the seam moves exactly as far as the cursor); past a limit
  the seam leans at most `give` (6) further under growing resistance, its glow dimming, and settles onto the limit in
  0.14 s once let go (the limit is what is saved); back inside, it follows again. Glow 0.55 hovered, full held. A
  double-click glides to 0.4 in 0.2 s; a drag's click never counts toward a double-click. A drag ends and saves when
  the button is let go off the grip (`IsMouseButtonDown`) or the grip hides (Swap, the window shut). The cursor is
  never changed (the Edit Mode decision above). Only the user's own click or release starts a glide.
- The tooltip was "Drag" / "to trade the list's height for the quest's" / "Double-click for the default"; now "Drag to
  resize" / "Double-click to reset", hidden for the drag.

## Swap's open and back (15 Dec 2026)
- Game-checked 15 Dec: all three choices, the row press and let-go off the row, the right-click hold (held, Back
  pressed), a turn mid-Back, Esc mid-motion (ends at once; reopens on the page, still), /reload loads the new files.

## Design round build B: XP in the chain rows and the quest list (12 Dec 2026; `BUILD-PICKS.md` build B)
Moved from `docs/decisions/list.md` 17 Dec 2026: the list's XP went (list.md, "The list's XP gone").
2. **Quest list**: a ready quest's right text is the number (11.5, white, no "+") after the same 12 icon and 2.5 gap;
   the row's right-hand width counts the icon, so the type icons and the title's room move left by 14.5 less the
   "+" (8.75 in the test stub). `Logic.RightText` returns a third value, `isXP`. A ready quest with no XP keeps its
   tag word in ice blue, as before (no icon).

## The quest list matches Clean Quest Tracker (12 Dec 2026): item 6
Moved from `docs/decisions/list.md` 17 Dec 2026: the list's XP went (list.md, "The list's XP gone").
6. **Quest XP in the list is a setting**, "Show quest XP in the list" under "Quest list" in the cog's menu
   (`db.listXP`, **off by default**, not an idea, so Turn all on leaves it); on, build B's look (XP icon + white number).

## Map mode: the map is Blizzard's own (14 Dec 2026)
- 16 Dec, the user's picks (`..\CQL-session-prompts\40-tracker-ping`): a tracker click (`ns.OpenQuest`), where the
  map shows no quest pin of the game's for the quest (so its ping found nothing): in progress, a soft pulse on every
  Questie icon (strength 40%, size 55% of the turn-in ping); ready, the full ping on its finisher pins. No new icons;
  the turn-in line unchanged. The pick's glow: full during the pulse, then 70%, kept. Voice "Yes": no glow of ours
  while Questie's alwaysGlowMap is on (it glows every quest, not only its focus). In game: Duskwood showed no
  game quest pins at all, though `GetQuestsOnMap` lists classic quests, so the test is the pin (`M.GamePin`).
  Then ("Yes"): Back clears our glow, turn-in mark; a not-ready turn-in POI is solid grey, unglowed, 32.
  Then: Swap list click opening page pings; 2.1 s; rings: gap.
- MM4 (14 Dec): Probed in game: the game draws a quest area (QuestPOIFrame
  DrawBlob) only for quests with a shape (Forever's newer ones; classic quests such as 128 have none) and an empty
  draw can't be told, so the default is "Our areas" (the mock's T3 had the Blizzard-style area).
- 14 Dec ("I think we do need to have the glow in there"): A Questie section in the cog (only with Questie): the glow,
  the skip.

- 17 Dec, the user's picks (https://claude.ai/artifact/FvtudHKgA3cx3f2ytnFzui): "Size 140%, Brightness 200%, Flashes
  4, Each flash 0.86 s, Style Ring, In crowds Always full, Length 3.4 s": ring 64 to 90, a pulse's strength 0.4 to
  0.8, 2 loops at pace 1.5, no gap sizing (the turn-in line's ping too). Fixes 1-3: where the game shows its pin for
  the quest, one full ring on it alone (never two sets), else Questie's icons; icons within 12 canvas units ring once;
  Questie's escort end and extra objectives choose the map (not a chain step's place). Pings work whatever Blizzard's
  filter.

## The quest chain before round 44 (moved 22 Dec 2026)
Replaced by the chain header, the panel by place and the step on the page (`docs/decisions/chain-panel.md`), word for word.

From `docs/decisions/chain-panel.md` (the selection panel):

### Design round build A: the selection panel P3 (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\design-round\BUILD-PICKS.md`)
The user's picks: **P3 Card**, the XP as the game's XP icon with a white number, **no** level/difficulty chip, the
dungeon tag as a chip. Built 1:1 from `site/dr.js` `model()`, `P3()` and `panel()`; Codex review owed after 16 Dec.
1. It **replaces build 2's rewards tray and build 3's "Where to go"**, at the foot of the chain pane: 150 high on the
   footer's foot (sec.b0), a gold seam above it across the pane; the chain's scroll area ends at that seam
   (`F.trayLift`, 104). The footer's seam stops at C2 while the pane is open (the panel runs down beside it).
2. **Grows only when its lines need it**, as the mock's `Math.max(H0, r.H)`: a dungeon chain with items and "Leads
   to" is 152, a dungeon objective with items 164; everything else stays 150, so the chain doesn't jump.
3. **States**, in this order (Logic.Tray): a picked step, a picked objective (map pin), the turn-in ("end"), the quest
   with no chain, the chain's rewards. Picking a place stays on the map's pins; the "Where to go" rows are gone.
4. **No chain**: the panel runs up to the map's foot; "Objectives" (N of M done), each goal with its count and a
   4-high bar, then the card. A quest with no goals and no objective text gets the card alone.
5. **Items**: 30-unit buttons, the game's `WhiteIconFrame` tinted by quality, `ButtonHilight-Square` on hover, the
   stack count, the game's tooltip (`SetQuestLogItem` for a logged quest's items, else `SetItemByID`). "or" only
   between choose-one items (the mock put it between every item; it never had fixed items beside choices).
6. **Chips**: "Dungeon · <instance>" (also "Raid · <instance>") with `DungeonIcon`; "Group" with `EliteIcon` for an
   elite quest with no type tag (as the list's icons).
7. **Money and reputation**: money as the game writes it (`ns.MoneyText`, coin icons); reputation from Questie, on
   the chain and on the quest's own states (the mock showed it on the chain only; the brief asks for both).
8. **Not as the mock** (the client can't): the badge's letter spacing (no tracking in FontStrings) and the italic
   "or" (no italic Friz). Bars: `UI-StatusBar` tinted `C.barFill` (Blizzard art first) for the mock's gold texture.
9. **After the in-game check** (the user's "Yes, fix both", 12 Dec): with no chain, a goal's row picks its place as
   the old "Where to go" rows did (`ns.PickPlace`; again lets go; the picked row keeps the hover light), so a dungeon
   quest's objectives can be picked without a pin. Each reputation gets its own line (right of the items under the
   money, or after money and the first one), never cut off; past two lines right of the items the card grows 14.5 a line.

### The chain pane: the whole chain, the party, the step's objective, Esc (12 Dec 2026)
3. A picked step's objective: "Objective" (label colour) and Questie's words (`objectivesText[1]`, Logic.Chain's
   `r.obj`) under "who · where", wrapped to at most 3 lines (cut with "..." past that), the rule moving down.
4. "Leads to" went everywhere (the chain's rewards, a step, the turn-in, "Last step of the chain"); an objective's
   "Then turn in to ..." stays (it isn't in the rows), now `t.after`. Its 17 went back to the rows: the panel's
   floor is 133 (was 150); a step's objective of up to 3 lines still fits in it.
8. The panel for a picked step: From | To (the user, from the playground
   https://claude.ai/artifact/2cykt7AtxDkBREZqk8de1q, 12 Dec 2026). The badge "Step N of M" with no status word
   (the old "Done" / "In your log" / "Next" / "Later" went with it); the title without "[lvl]"; "Level N" at the
   badge line's right in the difficulty colour (nothing else: "just say level 54"; first its own line, then the
   user: "the level actually appears on the right hand side of ... step 2 of 7"); two columns, "From" and "Hand in to",
   each a caps label, the NPC and the zone (no coordinates; a hand-in to the giver is "The same person"); "Do" and
   the objective cut short (`Logic.ShortObjective`, the whole text when that cuts to nothing); on a step in your log
   your progress, the first goal not met and its count with its bar, or "Ready to turn in" in green; then "This
   step gives", XP and the last step's items. No party line: the user asked for compact options first (a mock). The
   panel is about 145 high for a step (was 133), so the chain's list is shorter while a step is picked.
   `Logic.StepWho` went; the chips and item buttons moved to `UI/Drawer/Panel/TrayItems.lua` (Tray.lua passed 400 lines).
10. The party on a picked step: the user's pick A, "Count on the badge line", from the mock
   https://claude.ai/artifact/QK1bykdPxdcArz3LFPZVwh (13 Dec 2026): the chain rows' party icon and count (CQT's badge
   colour, the lighter shade for the whole party) left of "Level N", nothing when no one else is on the step. Its
   hover box (`F.trayPartyHit`) shows "On this step", each member in their class colour with their class, then
   "N of M in your party" or "The whole party". `ns.Party.Who` (Data/Party.lua) gives the names; `OnStep` counts
   them. Drawn by `K.TrayParty` (UI/Drawer/Panel/TrayItems.lua). The lighter shade went 17 Dec 2026 (the user: "One
   colour there too"): one colour for every count, `party.md`.
12. The selection panel's polish and motion: the user's picks "All + glide-fade" (13 Dec 2026) from the review
   https://claude.ai/artifact/Jc84eBXRjEGDKCDWn6Enr5 (every state the panel has, today beside the proposal). Spacing:
   10 in from both sides (was 9 and 12), a 6 foot (was 9: the last line carries about 4 of its own), 6 between
   blocks (title, columns, objective, goal: was 3.5 to 7.5), the no-chain objectives 23 apart. Sizes: four, not
   eight: 9 capital labels, 10.5 everything read (the level, the party count, "... gives", the dungeon/group chip
   on a 14-high chip: the user's "yes" to 10.5 there), 11.5 numbers and heads (the XP, a count), 13.5 the title.
   Motion (UI/Drawer/Panel/TrayMotion.lua): on a chain, when what the panel shows changes (a pick, a place, another
   quest), its top eases to the new height over 0.2 s (1 - (1 - t)^3) with the chain's scroll area ending at its
   seam all the way; the old words fade out over 0.07 s, then the new ones are drawn (measured first on
   `F.trayMeasure`) and fade in over 0.25 s (3p^2 - 2p^3), in place, running on past the box (the user, later on
   13 Dec: "lengthen the fade in", "remove any of the layout shift off the text"; was a 0.13 s fade rising 2). A
   second click mid-way runs on from where the panel is. The pane opening, a first draw and a quest with no chain
   draw at once. Layout tray.motion. A new pick is kept in view (the user, 13 Dec: a step near the bottom went under
   the growing panel): its row glides up with the seam, 10 clear of it, over the same 0.2 s (ChainRender keepPick);
   other draws leave the scroll alone. Later the same day (the user, from in-game screenshots): no progress bar
   under a picked step's goal or an objective's count (the count says it; the panel 12 shorter there); a step
   Questie knows no NPC or object giver for shows From "An item" (dim, the quest's zone) when it starts from an
   item, and with no giver at all "Hand in to" takes the left column (an empty From read as a glitch).

From `docs/decisions/chain-tabs.md` (the four tabs and the drawer's rounds):

### The chain panel's tabs (13 Dec 2026; the user's picks in the chain overview round, `..\CQL-session-prompts\24-chain-overview\BUILD-PLAN.md`)
- Picked: with a chain shown and no step or map place picked, the selection panel shows no chain name and is four
  tabs: **Overview O8** (the lead reward big with its line, a "Before it" row always shown, "None" when empty, and
  the number strip pinned at the foot: XP and Rep with their icons, 9 caps labels, 10.5 white numbers, 12 gutters),
  **Route R2** (legs on a rail, a new leg where the place changes, built from where each step really sends you:
  objectives' spawn zones and trigger areas, then the giver's and ender's zones; the filed zone only as a fallback),
  **Rewards W1** (a row per step with items) and **XP & rep G1** (your XP bar with the chain's XP to come, your
  standing rows). The picked tab is saved (`db.chainTab`, `ns.ChainTab` / `ns.SetChainTab`).
  **Superseded in part (14 Dec 2026; "The chain panel, rounds 1 to 2e", below):** the "Before it" row is hidden when
  empty (no "None") and is captioned "Along the way"; the tab counts ("Numbers" and deviation 2 below) are gone too.
- The rep icon is `Interface\Icons\Achievement_Reputation_01`. The game's "Dungeon" atlas (green "Raid" for raids)
  replaces `Media/DungeonIcon.tga` wherever a dungeon is marked (panel chips, the page's tag, the Route's beads);
  its art fills 75% of the tile, so it is drawn 1.4x its box, centred (Layout `swirl`). The TGA stays in the repo.
- Numbers: Layout `tray.tabs` (strip at y 6, 10.5 labels, gold line 1.11 under the label and its count, rule at
  21, body 27 down and 100 high, 25 per wheel notch); its `over`, `route`, `rewards` and `gain` blocks.
- Open deviations (built as the mock's code, not its plan text, or where the game differs):
  1. Route opens with the leg before yours at the top (the mock's code); the plan text says yours first in view.
  2. The gold tab line spans the label and its count (the mock).
  3. No -0.5 letter spacing on the caps labels: the game has none.
  4. The XP box's tooltip uses the mock's lines, not `ns.XPTooltip`.
  5. A step that gives more than one item counts as a choice (the mock's rule; the database can't tell choose
     from get).
  6. Route beads reuse the chain rows' Bead textures (no new TGAs).
  7. XP & rep shows "Nothing more to gain from this chain." when there is neither; a faction the client doesn't
     know yet shows as Neutral.
  8. Levels shows one number when the chain's steps are all one level.
  9. Raids are a fixed list of area IDs (`Logic.RAIDS`).
  10. The page's Raid tag still has no icon (unchanged; only Dungeon had one).
- Later the same day, from the user's in-game screenshots (the Drakefire Amulet chain, 16 steps), checked in game:
  - Before it: "show each ... quest reward as one item ... up to 4, and then just do a plus and then how many other
    rewards there are, because we have a rewards tab". An icon per item, side by side, nothing overlapping (Layout
    over.before, 16 square, 4 apart, `max` 4), then "+N" in the label colour; its hover lists the rest by step. A
    choice no longer fans anywhere: the lead shows its first item, its hover lists the choice.
  - "The reputation isn't being shown": Forever has no `GetFactionInfoByID` (it errored, so every standing read
    Neutral) and the tab showed only reputation still to come (none on the last step). Standings now come from
    `C_Reputation.GetFactionDataByID`; the tab lists every faction the chain gives reputation, its whole-chain amount
    on the right (as the Overview's strip; dim when all of it is earned), the part still to come as the bar's ghost;
    the hover gives the whole chain, earned so far, you now, and still to come / after the chain when any is left.
    Header factions with no standing of their own (the database gives "Alliance" a share of every capital's) are
    left out of the strip and the tab.
  - The box before the percentage was the arrow, which the game's fonts lack: "55% to 59%", "+110 to Honored".
  - The tabs: "we have the divider, but whenever we click on one of the tabs, it highlights that particular section
    of the divider". One rule; the picked tab's part of it gold, as thick as the rule.
  - Found in the review: Route showed the descenders of the leg above under the strip (legs now 26 apart, the line
    12 down, opening 2 above the leg before yours); Rewards' "Pick 1 of 3" was cut off ("Pick one"); XP & rep ran 0.5
    over its body and showed a thumb (4 after the XP bar, was 5); item names that load after the draw stayed "?" in
    the hovers (the tabs draw again when such an item loads, and hovers read the name the client has then).
  - "Show each step's own items when clicked" (the user, after asking whether Abandoned Hope's three pieces belong
    to the chain: they do, step 9's choice, Wowhead agrees): a picked step's panel lists that step's items (it
    listed only the last step's). One rule for a choice everywhere (`Q.PanelItems`): a quest in your log, the
    game's choices; otherwise more than one item from the database is a choice. Still wrong for a quest with a
    choice and a fixed item (Jail Break!: one of two blades, plus Ward of the Elements): the database can't tell.
  - No "or" between a reward's items (the user, same day: "not even aligned correctly ... take away the or"); the
    words say it, the user's labels: "... gives" (all given, or one), "... gives one of" (a choice), "... gives one
    of 2, plus 1" (a choice and more besides: the choices, then a faint line centred in a wider gap, then the rest;
    take B, "make sure it's even on each side") and "... gives one or more of" (several from the database, which
    can't tell). The tabs say the same: Rewards "One of" / "One of 2, plus 1" / "One or more" right of the icons
    (the label column cut "One or more"; it keeps "The end" / "Yours"), the Overview's lead
    "One of N" ..., the hovers "Choose one:" ("And:" before the rest) or "One or more of:". A logged quest's panel
    now shows what it gives besides its choices (it showed the choices only).
  - The picked tab's gold part of the rule runs 4 past its label each side (the user: "a wee bit extra ..."); the
    tabs start 4 in, so the first tab's gold starts with the rule.
  - The Overview's lead (the user, same day: the group's list in its hover "makes it look like it's a broken
    tooltip"): the first item's icon with its own game tooltip and its name, then "+N more" in the label colour
    (the Rewards tab has them all, and keeps "One of" / "One or more"). Before it was already an icon per item.
  - A type and size review of the four tabs against the chain work (chain rows 12 / 10.5, the panel 9 caps / 10.5 /
    11.5 / 13.5, item buttons 30): Rewards icons 26 (the Overview's lead), 4 apart, rows 32, "Yours" / "The end"
    10.5 (were 18, 1.2, 22 and 9: "looks very small ... the icons are small"); Route's steps line and "Done" /
    "You're here" 10.5 (were 9, the only plain 9 text in the chain work), legs 28.5 apart; Before it icons 20
    (were 16). XP & rep and the Overview's strip already matched the panel (10.5 values, 9 caps keys, 11.5 XP).
  - Later still (the user, after the in-game look): the tab reads "XP & Rep" (a capital R). The chain list's band
    shows only on the step you picked, not on your step by default ("difficult ... to discern that we've actually
    selected that quest"); your step keeps its bead and title colour. A picked step or place has a close X at the
    badge line's right (the window's red exit art, 15 square, centred on the line, 6 after "Level N"): "another
    avenue ... to indicate to the user that this is a view that they can kind of back out from"; a click on the
    row still lets it go too. The beads and rail went to their own round (https://claude.ai/artifact/7jWy5m4FSfR4WtwyndU4g1).

### The chain panel, rounds 1 to 2e (14 Dec 2026; memory `cql-chain-panel-round`, notes `chain-panel-picks.md`)
Built and checked in game the same day, without Codex (the user's choice). Playground "Chain panel round 2"
(https://claude.ai/artifact/4peNnfijUd2htMyZVkwQ4o, source `..\CQL-session-prompts\31-chain-panel\`; round 1 on its
superseded page).
- The ask (from notes): fix the map's chain button (square, gold lines top and bottom only, a soft fused-link glyph),
  make the chain panel over the map less flat, drop the tab counts (done first: Overview · Route · Rewards ·
  XP & Rep), and rethink "BEFORE IT · None" and the panel's text.
- Round 1, picked (from notes): the button a full thin rim (b2: bronze `#8a6d3b`, gold when open or hovered, 0.8
  thick, on a dark gradient); the glyph an interlocking gold pair at 15 (`chain_pair` in `tools/make_art.py` makes
  `Media/ChainLink.tga`, which the list's and the page's chain icons share); depth d4, `SoftShadow.tga` (12, alpha
  0.6) on the map side and below and a 0.8 bronze line on the drawer's open sides (`F.mmEdge`); "Before it" hidden
  when empty, else "Along the way" with its icons from x 92; the step line drops "<Giver> wants / needs / would like
  / wishes you to" (capitalised, no pronoun) and cuts "in the ..."; the reward line "Reward for step N"; "+N", its
  hover listing them all ("One or more of these"); the strip and the tabs otherwise unchanged.
- Round 2, asked (relayed by the parent session, from notes): split the tabs or the step view from the steps (the
  user suggested the window's gold border); the top always flush under the header (no double line), the foot flush on
  the footer when the panel reaches it, the foot line kept when a short chain stops above it; a strict type review
  ("Quest chain / Step 2 of 3" and the step titles felt big).
- Round 2, picked: "B, B and A", then the shelf "half as harsh" (the notes read "A" as h1 + r1): a gold seam between
  the steps and the tabs (`GoldSeam`) over a darker shelf, "Fade down + lighter steps" (k7: steps 22-32 %, shelf
  32-58 %); flush, tucked under (e2: no top line, tuck shades under the header and on the footer, the foot line only
  on a short chain); the header "Small, one size" (h1: 16 high, 10.5); "All small" titles (r1: rows 27 / 17).
- Round 2c (20:03; the user, from notes: the header's text one size, at or above the rows' 10.5): the tabs spread
  evenly along a square-ended rule, the first and last 4 in from its ends; the header 22 high, shade 0.5, "Quest
  chain" and "Step N of M" both body (12).
- Round 2d (20:16) is in "Swap's right-click Back and the page's type" (the chain panel, same day): the header's
  hairline, "Step N of M" small, the step titles body (12) again (rows 31 / 19, from notes), replacing round 2's
  titles.
- Round 2e (20:32; from notes, which don't say who asked): the chain tabs fit the Overview when there is no "Along
  the way" (`Logic.TabsH`; with it, still 133), and the number strip is centred between its rule and the foot you see
  (a short drawer's foot line, else the footer's seam).

### Swap's right-click Back and the page's type (14 Dec 2026)
- The chain panel (same day): the sub-header gets a grey hairline under it, "stronger in the middle and then kind of fades
  out as it kind of goes towards the edges"; "Step N of M" a size down (small) under "Quest chain" (body); the step titles
  "a slither bigger" with the second line kept: on the scale that is body (12), the user's pick over an off-scale 11.25.

### The Overview's middle (17 Dec 2026): `chain-overview.md` (round 42, Showcase; supersedes O8's lead and "Along the way")

### The whole tab clickable, Rep as one total, the maximum level's XP bar (21 Dec 2026): `chain-overview.md`

From `docs/decisions/chain-overview.md` (the Overview tab):

### The Overview's middle: Showcase (round 42, 17 Dec 2026)
Playground "Overview middle" (https://claude.ai/artifact/HPZmn8TRhDeSpwKTh8Q6z7, v3), built and checked in game the
same day. Supersedes O8's lead (the first item, "+N", "Reward for step N") and the name "Along the way".
- The ask: rethink the Overview between the tabs and the strip (which stays) from what the data really gives: the
  inventory found choose-one known only for a quest in your log (Questie can't tell, and has no money or story).
- Picked: **Showcase** (the user: "I like Showcase"): the reward shown whole. Caps "Final reward" (the user: "final
  reward and earlier rewards are better"; a lead before the end reads "Step N reward"), every item's icon under it
  (26, 4 apart; at most 6, then "+N"; a choice and what comes besides split by the faint line), beside them
  **"Just the choice"**: "Choose 1 of 3", "Choose 1 of 2, plus 1", "One or more of 3" (label colour; its hover says
  why), "All 2"; no item's name, as naming the first felt presumptuous. One item: its name and type ("Leather
  legs", `Logic.ItemKind`). Then **"Earlier rewards"**, 7 under, as Along the way was. No items: "N steps · you're on
  X" as before. Layout `tray.tabs.over`; `UI/Drawer/Panel/TrayOverview.lua`.
- The panel fits its content always (`Logic.TabsH`): with Earlier rewards about 149 high, not 133; the steps list
  above gives the room (the playground showed it).
- The reward icons behave as items do in the game: the game's tooltip; `HandleModifiedItemClick` on click (Shift
  links in an open chat box, Ctrl tries it on); an item not loaded yet is asked for and the click finished when it
  arrives, a modifier still held (`K.ItemClick`).
- Defaults for the playground's other controls (the user didn't speak to them): choose-one stays "In your log only"
  (a built-in list from the open classic database needs its licence and Forever's quests checked: its own round);
  no "Best for you" ring; no Progress, Up next, Who & what or Travel blocks.
- 17 Dec, the user ("Add them"): the quest page's reward items (rows and pinned icons) and the Rewards tab's icons take
  the same clicks (`ns.ItemClick`, Core/Widgets.lua); a plain click does nothing, right-click still goes Back; money,
  XP and reputation medallions have no item and no click.

### The tabs' click areas, the strip's totals and the maximum level's XP (21 Dec 2026)
Built and checked in game the same day (Drakefire Amulet at level 60), no design round; the user's three asks. Not in
game: a chain with a Loss box, or one full enough to drop the icons (tests only).
- **The whole tab** (the user: "it's not just the text that I have to click on ... the clickable area is kind of like
  the entire box of that tab ... overview, but plus the spacing that it has to the left, which is part of its
  padding"): a tab's button and hover are its whole cell, from the panel's top to the rule's foot; neighbours meet in
  the middle of their gap, the first and last reach the panel's edges. Words, underline and spacing unmoved.
- **Rep is one total** (the user: "get rid of the +3 bit here on the rep and just do that rep as a complete total of how
  much you would get from everything in one go. And then whenever they hover over it, it gives the breakdown"): the sum
  of every faction's gain, no "+N"; the hover lists every faction with its amount, as it did. The red Loss box the
  same: the sum of the losses, never netted off the gains (ours, following the ask).
- **The strip fits**: too little room for the 12 gutters and they share what is left, each rule in the middle; under 7
  between boxes (`strip.least`) the row drops its small icons, as its labels say the same (ours). Sized against the
  widest chains in QuestieDB: 323,310 XP, +13,375, -33,750. With four boxes a loss still cuts Levels (as before).
- **The maximum level** (the user: "whenever you're level 60, it's showing like what your percentage to the next level
  would be ... make it like it's completely filled up, or grayed out ... to kind of help indicate that you're not going
  to get anything for that regardless of the XP"): the XP & Rep tab's bar is the window's bar's grey stone, full, with
  "Maximum level", no percentage and no part to come; the chain's XP total stays at the right, dim (ours). The
  XP hover (that tab's and the Overview's) gives the chain's total and "Maximum level", no "Still to come". One test for
  both bars: `ns.M.player.atMax`; one stone: `ns.XPStone`.

From `docs/decisions/page-links.md` (the chain line under the turn-in):

- The chain line: a toggle (`ns.HideChain`, the Quest tab in the tab place). Open reads as the map's button lit: the
  chain icon lit (added copy) and the underline kept; it follows the button, the row menu and Esc (`ns.SyncChainLink`
  on every drawer render); its tooltip says Show / Hide.

### The chain line reads pressed while the chain shows (17 Dec 2026)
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

- The chain line on a raised plate (Media/LinkRaised), corners 5 round, 6 clear at the sides and 3 over and under
  (the whole plate is the click's target); the playground's raised look toned down (fill .40 to .12, highlight .6,
  shadow .32), drawn at 0.8 and 1 under the pointer. Open, a pocket (Media/LinkPressed, the playground's "deep") eases
  in over it as the 17 Dec press did (`L.link.pocket`).

From `docs/decisions/chain.md` (the rows):

5. **Chain rows (option C round 4):** beads, "[lvl] Title", "+XP" (not on done steps), "NPC · Zone"; a click picks a
   step (`S.pick`), a second click lets it go; a new quest resets the pick and the scroll. More than 3 done steps
   fold the done ones (the mock's rule).

3. **The title's room** stays the mock's 52 (`L.chainRow.title.room`) and grows only when a long number and its icon
   would come within 4 (`L.chainRow.xp.clear`) of the title: the mock's room was set for "+N", not the icon.

## The rewards before the soft slots (moved 22 Dec 2026)
From `docs/decisions/page-rewards.md`: the ink rows, the hollow, the well and round 39's icon size, replaced by round 44
part 3's slots.

- Choices: two columns of ink rows (a 28 icon with its quality ring, red when unusable; the name in quality ink, two
  lines at most) under "CHOOSE ONE · 1 of N" in small caps, in the soft hollow (`Media/RewardHollow`, nine-sliced, the
  playground's "hollow2" made in `tools/make_art.py`): its edge on the page's edges, 9.6 / 10.6 of room inside.
- Fixed items: ink rows under the hollow ("ALSO" when there are choices); a lone one takes the full width.

- The old plates and cells (`K.MakeReward`, `K.MakePlate`, pools labels / cells / plates) are gone; Blizzard's block
  (`PageRewardsBz.lua`) kept its own slots until it went (One style, always pinned, 17 Dec 2026).

- Codex's reviews (the rewards round's six, this build's two): with the medallions alone pinned, "Rewards" stays with
  the items in the flow (one heading); header-only factions left out of the rep medallion; an empty item tooltip falls
  back to the item, then its name; a pooled part's open tooltip follows a re-render or shuts when it hides; the rep
  medallion's hit area takes in its figure and badge; "CHOOSE ONE" drawn on the hollow, above its shading.

- The choose-one well on the plate: its corners rounded 4 units (7.2 px at 4K; the mock rounded 3). Its fill, shades
  and gold edge are baked into `Media/RewardWell` (`tools/make_art.py` `reward_well`), drawn nine-sliced (12 px
  corners) in `PagePlate.lua`, as the soft hollow is; a stretched mask would bend the curve.

## Bigger item icons (round 39, 21 Dec 2026)
The user: "The icons are a bit small ... increase them somewhat?" From 28 / 32 / 35 / 42 shown on a choose-one and a
plain quest (https://claude.ai/artifact/3BRb6eugJ2MUNLURCgvvei), picked 32: `rw.icon` 32 (was 28), the compact
strip's `rw.pin.icon` 27.4 (was 24), both 15 % up.

## The list and the breadcrumbs before round 44 part 4 (moved 22 Dec 2026)
From the test-and-fix pass; every pane now glides by units, `S.listPos` in the list:

2. **Smooth wheel** in the list, page and chain: a pixel offset (`S.frac` in the list, whose rows stay pooled and
   are moved, not refilled, until a whole row passes) and an exponential ease of about 0.1 s (`ns.Glide` in
   `App/Lifecycle.lua`). Any other move (search, filter, reveal, the scroll buttons) ends the glide at once.

From Quest focus from the list; the indent and the count's place:

Then (with a drawing): indent the quest rows so the icon's centre sits "exactly halfway between aligned where it is
right now and where it would be if it was to be aligned directly with the zone header": `L.quest.padL` 8 to 17.1 (the
centre from the fold button's 15.2 to 24.3, half way to a ring left-aligned with the zone's name; the title follows to
35.5). And "get rid of that divider completely ... have the number of quests ... just sit beside the zone name
comfortably on the right": the Z3 rule (line + diamond) is gone, the count 6 after the name.

From The painted theme removed; the rings went 17 Dec with Panel trim:

5. "The bar on the left-hand side of the quest list overlaps the outer window border": the Panel trim idea's three
   1-unit rings (black, #9a7a44, black) drawn outside the list; on its left they lay on the frame's rail. The list's
   rings leave out their left side, the page's their right (the frame's right edge, C2's seam when open); the top and
   bottom stop at that side.

From header.md, the breadcrumbs of 14 Dec; the bar is clear since round 44:

- The breadcrumbs' Blizzard texture "doesn't fit inside of our area. It's kind of breaking out". Now Blizzard's nav
  bar is its buttons' 30 high with its inset border (3 below and at the sides) centred in the band, and the map's
  filter button with its red reset badge sits whole at the band's end, the badge level with the bar's top
  (`L.mm.crumb`; the filter button is moved and put back like the nav bar, `UI/Frame/MapDock.lua`).

From header.md, Level headers across the seam, round 3:

- Round 3 (the user, same day): "Is it possible to remove that and just have the inner accordions as flush as possible
  without the extra stuff around it?" Built: the nav bar's tiled background and bevelled overlay are hidden too while
  docked (back on release), so the crumbs sit on the header's own fill (take A of three shown in game; B also trims
  each crumb's soft top/bottom bevel, C keeps Blizzard's dark bar with its edge strips cut). "the icon there for ready
  is gone": the Ready tab has no icon. "shift them all to the left a wee bit ... so as our button can fully show": the
  title bar's four buttons sit `L.mm.max.shift` (5.2) further left, so the fold button under the close box clears the
  frame's rail. "make sure that's center aligned properly": All | Ready measured centred in the band already (ink rows
  214-228 in a 199-244 fill, 14 px either side in its tab); a take with the pair centred between the glass and the
  fold button was shown. The user's pick: "Keep A + T1" (crumbs on the header fill, the pair by the fold button).

From header.md, Build 1: headers (11 Dec), done long ago:

2. **Removed with the toolbar:** the count pill, the "4" ready badge on the book, the toolbar's All button and its
   link button, and the ideas "Tidy toolbar" and "Ready badge" (17 switches now; old saved switches are ignored).
   `ns.BuildBadge` / `ns.RenderBadge` are in `tools/names-removed.txt`.

## The turn-in's ping (14 to 22 Dec 2026; replaced by the map highlight, `docs/decisions/map-light.md`)
From `page-links.md`, "The page's turn-in line and chain line clicks" and "A turn-in that isn't ready says why":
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
- The ring at Blizzard's size was too faint on the 4K screen: it is added (ADD), 64 grown 0.5 to 1.5, over two added
  warm glows (64, alpha 1). Then the user: "make it do the ping twice at max ... And then slow it down by about 1/5":
  one loop (two flashes) and `L.mm.ping.pace` 1.2 on the grow and the blinks (about 1.4 s in all). Game-checked.
- The map's mark (`MapPing.lua`, `MapPingParts.lua`): the "?" grey, its rings grey, no glow, and under it a dark pill with
  `Logic.TurninNote`'s words ("Not finished: 7/12"); the link's tooltip has the same line. Ready: as before, no note.

## Quest chain, round 44's review: of parts since gone (moved 23 Dec 2026)

- **Font sizes and spacing.** The first try was roomier: "I don't think it needs to be that comfortable and spacious".
  The second, "It's looking well, yes": all but the steps at the scale's small, 10.5 (round 49 has other sizes).
- **Yours**: "the green line intersects the yellow bead's outer circle": the rail ends at each bead's edge now. "An extra
  line … across the top below the border": a light inside the band's top, gone; the border is its one line.
- **The header's icon**: "the same amount of spacing that's on the left-hand side … where it says level 52 to 60": the
  link icon and its words 12 px left; 23 px from the border on both sides now (it was 23 and 35).
- A look changed with the panel open showed the hidden text its lines are measured in: it takes no colour now.

## Pane sizes and long titles: the search's first looks (13 Dec 2026; replaced by round 60, `docs/decisions/header.md`)
- The search box at the narrow list (seen in game 13 Dec: "..." for a hint): the user's pick "Icon, opens on click",
  then "Similar to the kind of methodology we've been doing with the clean quest tracker version of the search ... I'm
  not saying exactly, but I'm saying to reference it." Built (`UI/Header/Search.lua`): a glass before the fold button;
  clicking or focusing grows a well over the tabs in 0.2 s (the tabs fade), a lit gold line on the header's foot line
  (bronze, the text too, while a filter rests after Enter or a click away), "Search quests" hint, "shown/total" and the
  game's clear X. Leaving it empty or the X shuts it. Kept from before (unlike CQT): the first Esc clears the text, the
  second leaves. The X now clears and shuts (it kept focus before). The box is still `CleanQuestLogSearchBox`.
- The search moved to the header's left (13 Dec 2026), the user: "I think we should have the search icon on the
  left-hand side. It should be bigger. It should be more high-quality search icon, kind of like what we have today in
  the Clean Quest tracker. It should be vertically center aligned in there, and the tabs should then be on the
  right-hand side. Whenever we search, then obviously the search then takes precedence, by doing a lovely smooth
  animation over everything and becomes the de facto there, very much like how we do today in the Clean Quest
  tracker." Mock https://claude.ai/artifact/45ZQqrwQiZQt4Nazenzqcw (`..\CQL-session-prompts\27-list-search\site`);
  built from its recommended take without waiting for a pick (the user asked for the change): the glass is Clean
  Quest Tracker's own `Search.tga` (copied byte for byte via `tools/art-src/`, as the cog), 18 in the 20 button, at the
  tabs' old start (62.11, past the book's ring), on the header's centre line, the labels' colour; All | Ready end 3.3
  before the fold button. Open: the well grows rightwards from the glass to the tabs' end over 0.25 s (the tracker's
  smooth; was 0.2), ease-out; the tabs fade out by 87.5 % of the way and slip 14 right; the header behind goes dark
  (the tracker's band, its panel colour at 0.93); the glass in the well stays put, gold while typing, bronze at rest.
  The fold button stays outside the well (as the tracker's box stops short of its cog). Unchanged: filtering as you
  type, the count, Enter, the X, the two-step Esc, the bronze rest. With the search box off, the tabs stay right.

## Quest chain, round 59: what was passed over (23 Dec 2026)
- **First pictures** (picked 2, "Full colour"): the old light (1), a dimmer map (3), the list's faint brown (4), a soft name only at
  other places (5). Your step then had a light 27 levels over what is round it; the user had it taken away the same day.
- **Zone names against quest names**: steps 16 px further in, alone or with bigger names; every zone name gold ("I'm not really happy
  with them at the moment").
- **Your step's colour**: 2, only the step gold, every zone name white; 3, the step gold, its zone orange.
- **The top of the line**: B, up to the strip; C, one line a zone; D, Blizzard's "!" (`crosshair_quest`); E, from the first step, as before.
- **Area names**: 2, the map a quarter bigger than the list's. **The groove**: B, A's black with a brighter rim.
- **The shade**: 3 to 7 (4: "in the center of the darkness, it is quite dark"), 9, darker than 8. **Titles to come**: C, whiter than D; E, greyer.

## Quest chain: what to do, under the step's name (23 to 24 Dec 2026; replaced by round 73)
- 23 Dec, on two lines from the level on: "do we indent it to be in the same alignment as the title?" Of four pictures, all under the name:
  "Go for number 3". One line since round 59.
- 24 Dec, seen in the game: "Should that be left aligned really instead of aligned with the actual title start? Should it actually be left
  aligned with the level bit?" Shown today beside A, under the level (recommended); picked: "Under the level", then "Build it".
- Why A: two left edges in the panel where there were three; it starts in one place whatever the level; 51 px more of a long objective.
  What went: the levels alone in their column; the measuring of each level (`F.chainMeasureLevel`, `K.BuildMeasure`).

## Quest chain: found in the game, fixed (22 Dec 2026; moved 23 Dec 2026)
- A step's rewards had icons but no names until it was clicked again: the page redraws when a name arrives.
- Its heading said "One or more · 1 of 3": now "One or more of 3", the words the panel uses.
- Seen as it is now: Game classic, Midnight, Quiet gold; Ember before the last sizes. Not seen: the panel as a tab, the log on the
  left, opening in combat, the party's count on a row.
- A look at Rewards cut the steps' scroll short (its area is taller); each view keeps its own now.

## Level headers across the seam (15 Dec 2026): the first measures
- Measured in game: the band 39.77 high, the list's header 24.44, the same top. Three takes shown in game: middle
  32.22 (crumbs as they were), left down 24.44 (the crumbs would drop to 0.67, about 8 pt), right up 39.77 (the list
  loses 15.3). Picked the middle: both 32.22 (`L.mm.head`; `L.SetHeadHeight`, Core/Widths.lua), the crumbs still
  0.875 and just inside the fill, the window 546.85 high (7.55 shorter: the map keeps its size), the list's header 7.78
  taller with its items on the new middle. Level in game, map left and mirrored (foot line on the same pixel rows).

# The settings before round 66 (moved 23 Dec 2026; now `docs/decisions/settings.md`)

## The cog menu: step XP switch, idea groups gone (13 Dec 2026; the user, via the top session)
- "Make an option in the option dropdown for showing and hiding the quest XP against each item in the quest chain
  list." Built as "Show quest XP on each step" under Quest chain (`db.chainXP`, `ns.ChainXP` / `ns.SetChainXP`), on
  by default; off, a row draws no XP icon or number and its title takes their room, as a completed step's does.
- "Remove all of those options [Inside the window, Frame and headers]. The only ones I want to keep are quest list,
  quest chain, and frame." The two idea groups and "Turn all on" left the menu. The 16 ideas and `db.ideas` stay:
  each keeps its saved switch (all on by default and in the user's save of 13 Dec), still settable with
  `ns.SetIdea` / `ns.SetAllIdeas` from `/run`.

## The settings window (15 Dec 2026)
Supersedes "No settings window in v1" (decisions 3 and the v1 limits above): the cog opens a settings window.
Mock: `CQL-session-prompts/37-settings-window/` (artifact "Clean Quest Log settings"). The user, on four takes A-D:
"No, that's not what I was wanting", asking for CQT's settings style with "a window section where it's got general,
animation, and Sounds" and parts "map, quest list, quest page, XP bar, and then maybe a separate section entirely
for the quest chain", toggles "as we do in the clean quest tracker one", the XP bar "turn offable. And then it
disappears, and the rest of the quest log fills the space", and quest spacing "within reason and it starts off at
the default". On the one mock in CQT's style: "Build it".
Built (`UI/Options/`, sizes `Core/Layout/Settings.lua`, colours `C.opt` / `C.optA`): docked 6 right of the log (left
when there is no room), as tall as it, made on first use; side nav WINDOW (General, Animation, Sounds) and PARTS (Map,
Quest list, Quest page, XP bar, Quest chain), section links under the open page ("Show sections"); every cog setting
carried over in plain words; pointing at a row lights the part of the log it changes, with its name. New settings,
each defaulting to today's behaviour (nothing moves until picked): Scale 80-120 % (`db.scale`), Glides smooth / quick / off
(`db.glide`), the log's open/close sounds and the focus clicks (`db.soundWindow`, `db.soundFocus`), Show the XP bar
(`db.xpShow`; off: the footer band goes and the window is 13.4 shorter, the panes unchanged), Quest spacing 0-6
units over the row's 18 (`db.listGap`). Reset to defaults asks once ("Click again to reset"). One Esc still shuts
the log and the settings together (`ns.Stack`). The old cog menu (`ns.OpenIdeaMenu`) stays in the code and its tests.
My calls: the window's opacity 0.98 as CQT's (the tracker shows faintly through); the Quest chain page's rows greyed
with a notice when Questie isn't loaded; With chain greyed in Rewards style without Questie.
Then, the same day (relayed): "can you just remove that? Can you remove that option in its entirety? The only
animation we want to have in there is opening and going back for the quest. So the selections are none, fade, and
slide." Glides (`db.glide`) is gone, dropped at load; every glide is today's smooth one. The Animation page holds only
Opening and going back: None / Fade / Slide.
- The settings window's round (from notes): the user turned down the four takes ("I didn't ask for any other
  variants."): one design only, with Clean Quest Tracker's own settings window as the baseline ("100 times better",
  as the notes quote it); one Codex code review, at the very end of the build.
- The settings window's build limits, which later changes keep (from notes): the window is made on first use, so the
  goldens don't change; files under 16 KB, new sizes in `Core/Layout/Settings.lua`; Esc through `ns.Stack`;
  `ns.OpenIdeaMenu` and `ns.BuildIdeaMenu` stay (the tests use them); new saved keys validated in
  `Settings/Settings.lua`; the picks recorded here.

## Under the list removed (17 Dec 2026)
The user, via the top session: General > "Opening a quest" had two choices, "Under the list" (the list over the page,
a grip between; the default) and "In its place" (Swap: the page takes the list's place, Back returns). "Remove
everything to do with Under the list ... In its place becomes the only behaviour."
Built: the row is gone from the settings window; a quest always opens in the list's place (`UI/Frame/Swap.lua`), so
the list and the page share the whole panel. Gone with it: `db.mapSel` and the list's share `db.mapSplit` (both
dropped at load, `Settings/Settings.lua` migrate), `ns.MapSel` / `ns.SetMapSel`, `ns.MapSplit` / `ns.SaveMapSplit`,
the grip (`UI/Frame/MapGrip.lua`, `F.mmGrip`, `L.mm.grip`, `L.SplitHeight` / `SplitLimits` / `SplitRoom` /
`SetSplit` / `ValidSplit`, `Media/GripRod.tga` and its source art) and their tests. Opening and going back (Animation)
is never greyed now; Page turn (Sounds) is greyed only while that is None. The window opens on the list; the saved
quest stays picked and opens with a click.

## The settings review: 12 settings removed (17 Dec 2026)
The user asked for every setting to be proved in game (on and off, zoomed) and judged: keep, remove (fixing the
default) or merge. The review, one card per setting with its in-game crops:
https://claude.ai/artifact/KZbnquCcfWhtYTyZL71b7j. The user's pick: "Use your calls", my 12 removals; the other 22 stay.
- **Changed nothing on screen** (not one pixel in game: the panes and the border cover the stone): Warm stone, Light
  from above (idea "Top light"), Dark edges. Gone with their code: the stone's tint and gradient, `Media/StoneEdges.tga`
  and its source in `tools/make_art.py`, `C.warm`.
- **Always on, the switch gone**: Gilded frame (the user: Gilded "should simply be the default and only frame"), Search,
  Light the picked quest (Row light), Quest type icons, Ink rules, Burnt edges, Path line (Chain path).
- **Pane edges** (Panel trim): only the page's four corner guards showed; they always show. Its gold rings round the
  list and the page, hidden under the seams and the border, are gone (`ns.TrimRings`, `C.trim`).
- **Page style** (`db.mapPage`): its "Blizzard" only turned the drop cap and the ink rules off. Gone; a save with
  "Blizzard" keeps its plain first letter (Drop cap off) at load (`Settings/Settings.lua` migrate). Drop cap is never
  greyed now.
- `ns.IDEAS` keeps only Drop cap; old saved switches of the others are dropped at load. `ns.ApplyIdeas` and the frame,
  list and page appliers went with them (`tools/names-removed.txt`).
- Seen in the review, not changed: Mark the quest you point at showed nothing for three quests with Questie's areas
  (Questie already marks them) and with Both; Both looked the same as Blizzard on the quest tried. That setting went on
  23 Dec 2026, with what it switched (`map-light.md`, "The list lights nothing").

## Rewards style and Keep in view removed (17 Dec 2026)
The user, relayed: remove Blizzard's reward style, "With chain" and the pin option; "no reward-style setting of any kind
should remain". Quest page > Rewards keeps only Reputation medallion. Details and the picks: `page-rewards.md`, "One
style, always pinned".

## List style removed (21 Dec 2026)
The user, relayed: "Kindly remove from the quest list part of the settings in the look part where it says the list
style, it says clean or blizzard. Can you remove blizzards option here? I don't want blizzards at all. It should be just
ours as default." Replaces MM3's choice (`list.md`, "Map mode: the map is Blizzard's own"): the row and its "Look"
group are gone; `db.mapList` is cleared at load (`Settings/Settings.lua` migrate).

## Your zone first (21 Dec 2026, round 41)
Quest list page, a new Order group: "Show my current zone first" and "Stickied at top" (off, the panel scrolls away
with the list; greyed while the first is off); the first off and the second on by default since 23 Dec (below). The list header's map pin flips the first. The
user's words and the rest: `zone-first.md`.

# The settings window before 24 Dec 2026's redesign (rounds 66 and 67; `settings.md`)

## Fewer settings, shown on the log (round 66, 23 Dec 2026)
The user asked for mocks "regarding settings": some removed, the others polished; of the colours page, "This doesn't really
sell the theme very much". Textures only where they matter (zone headings, the quest list, the opened zone, the foot of the
list, the reward choice box): "Everything else can go". Page: https://claude.ai/artifact/CgtK4w2drEkSdmsY7RpqWt. Their word on
the recommended versions: "Build recommended". 69 settings on ten pages became 35 on six; 33 since the list footer and its strength
went (24 Dec, `panel-texture.md`).

| Page | Settings |
|---|---|
| General | Quest list side, Window scale, Show XP bar, Quest page animation (None, Fade, Slide), two sounds |
| Theme | ten themes; the one in use: Quest names, Completed, Buttons |
| Quest list | Background, Zone headings, Inside a zone; Size and spacing (seven sizes); Current zone (Normal order, At the top, Pinned to the top) |
| Quest page | Reward choice box, Show reputation medallion |
| Quest chain | Auto-open chains, Chain position, Step details, Steps with details |
| Map | Quest icons and areas, Dim other quests |

- **The window** opens exactly over the map, so the list or the page beside it shows each change. Quest chain and Map are about
  what the map's room holds, which the settings would cover, so there it drops to a low strip at the map's foot. One Esc shuts
  it with the log.
- **Pointing at a choice tries it on the log**, nothing saved; leaving puts it back; a click keeps it. Not tried: what would move
  the window or needs a click (Quest list side, Window scale, switches, Quest page animation, the map's icons).
- **The log shows what a page is about**: Quest list the list, Quest page an example quest with everything a quest can give,
  Quest chain an example chain (below), Map the map with no chain over it. The player's own view comes back after. At a setting of the list's ground, zones fold so it
  can be seen; at one of its sizes, a zone opens.
- **Theme**: each is a real corner of the window ("I like your recommended at the moment with the real corners"). Made calmer 24 Dec
  ("not seem as cluttered? ... It's very condensed ... very visually overwhelming"; of small tiles, two tabs or a list: "go with your
  recommended"): five small tiles to a line, names under them, the one in use lit; three plain rows change it. Save colours and
  Back to defaults show only once something is changed; a changed theme not in use has a dot. What is changed in a theme ("80% of iron") is kept with that theme;
  "Back to defaults" clears it (`colours.md`, "Save colours"). My mix and a colour of your own are gone: an old mix loads as the theme it began as, with what
  of it can still be changed.
- **Quest list**: two darknesses, the list's ground and the opened zone's, so few quests on bare stone look right (Background 25,
  Opened zone 50; a soft shadow under a short list). Headings and quests have their own words and spacing ("And include its own
  series of spacing and capabilities"); Compact, Standard and Roomy set all seven at once.
- **Gone, as they were by default:** the textures of the chain, the title bar and the paths (fixed: `Logic.TEX_FIXED`), the foot's
  finishes and colours, XP on each step, the XP bar's bronze dividers, the drop cap's switch, the sound switches but two, "Show
  sections".
- An older save is carried over once (`db.schema` 3, `simplify` in `Settings/Settings.lua`).
- Built: `Settings/Picks.lua` (tried, kept), `ListSize.lua`; `UI/Options/`: `OptionsWindow`, `OptionsPages`, `PageTheme`
  (`ThemeCorner`), `PageList` (`ListTiles`), `OptionsShow` (what the log shows), `OptionsKit`, `OptionsControls`;
  `UI/Page/PageExample.lua`; `Core/Layout/ListSize.lua`. Suites options, optionsview, cover.

## Quest list in two tabs (round 67, 24 Dec 2026)
With nine backgrounds the page got tight; two layouts in one row or two were shown and turned down: "I don't know if it have to be so
compact ... we could probably just move the slider to be like kind of grouped below each section ... make better use of the space while
still showing the user exactly what it is they can choose". Then, of full-width sections (C) or two columns (D): "just go with C".
- **Appearance** and **Size and order**, a tab each in the page's head; it always opens on Appearance.
- Appearance: Background, Zone headings, Inside a zone, one under the other over the full width, **each slider under its own pictures**.
- **Every picture has its name under it**, the picked one's lit. The backgrounds stand in threes under Neutral, Alliance and Horde, so
  their names are short there (Lion, Side lion, Banner, Crest); each background picture is the whole list, small.
- Since round 74 the mark's two choices and two picture switches: `simple-headings.md`.
- Edit mode's Background box shows the same nine in three named rows; More settings on quest and zone names opens Size and order.

## An example chain; no chain in a tab (24 Dec 2026)
The user: "I didn't realize that there was an option for the chain position to be in a tab. Remove that ... That shouldn't be a thing."
And of the player's own chain, shown beside Quest chain till then: "if you're actually on a certain step, you're not actually able to
see the changes ... is there not like something where you're meant to have an example quest, like the way we do for the quest page?"
- **In a tab is gone**, its Quest | Chain tabs too; who had it saved gets the side by the list.
- **Quest chain shows a made-up chain** (`Data/ExampleChain.lua`): you on step 4 of 7, two zones and a dungeon, so every choice changes
  something. The page beside it is that step's. Its steps can be clicked; its buttons, chat links and party are off; nothing is saved.
- **The player's own come back however it is left**: page, step, view, scroll, fold and the map as they had turned it.
- Without Questie: greyed, on their own quest, as before. Edit mode's Quest chain: their own chain, else the example.
- With it goes "None of your quests are part of a chain".

## The words (round 66, 23 Dec 2026)
The user: "some settings aren't very intuitive ... on the quest chain bit ... where it opens under each step and show it on ...
do a review of copy throughout the settings pages ... using proper terminology ... making them like consistent". Shown today over new for every page, and
two ways for Quest chain (A, clear names with a grey note under each; B, questions). "Yes, those copy changes are good. Please go with those": A.
Rules, for any new setting too:
- A label names its thing, never "it" or "its". A switch that shows something starts with Show. One name for one thing, the log's own.
- A grey note under a setting says where it is seen or what it does. Pointing at one of the choices of a low strip (Quest chain, Map) or of Current
  zone changes the note to what that choice does; it comes back as the pointer leaves.
- Every slider is named (Darkness, Strength, Map strength); a size shows its real number (Bar height 20, 24 in Roomy).
- Bottom or footer, not foot; Blizzard, not "the game's"; Completed, not done or finished, for the setting.
- Chain position says Left side and Right side; saved is still near or far from the list, so with the list on the left the two swap.
- "Point at a choice to try it. Click to keep it." stands at the bottom of Theme and Quest list, the pages with pictures.
- Three readers who saw only the words: worst had been "Show it on", the Ready and done choices, "First, stays put", "Its map" and bare
  percentages. "Clicks and page turns" read better than its rewrite and stays.
- In game 23 Dec: all six pages, the notes while pointing on Quest chain, Map and Current zone, back as the pointer left. Not there: the list on the left.

# Your zone first: from `zone-first.md` (24 Dec 2026)

## Both off by default (21 Dec; on since 23 Dec, `settings.md`)
The user: "Make the default for show my current zone first off." "And make the sticky default off as well." Built:
`zoneFirst` and `zoneHold` default off (`Settings.lua`): a fresh install lists the log's own order with no panel. The
switches save true or false, so a player who set either by hand keeps it. Supersedes "starts On" above.

## The index by area (docs/decisions.md until 24 Dec 2026)
Now the cards in `docs/areas.md` name the files; `python tools/repomap.py NAME` lists their sections.
- `frame.md`: the window: frame, seams, layering, drop shadow, the lock, the list / page grip (gone), Swap's
  right-click Back.
- `header.md`: the title bar and the header bands: search, All / Ready, the fold button, filter button; `path.md`: path, book.
- `map.md`: Map mode and Blizzard's docked map: the dock, looks, marks, quest areas, places, Show on map;
  `map-view.md`: no fade, its zone.
- `list.md`: the quest list: rows, tags, colours, focus, the Ready filter, the row menu; every scroll;
  `list-left.md`, `list-sort.md`, `list-hover.md`, `open-zone.md`.
- `zone-first.md`: your zone first (rounds 41, 47, 53): order, card, button, settings.
- `party.md`: the party pill on quest rows and the chain's steps.
- `page.md`: the quest page: title, type, goals, dividers, the button strip; `page-head.md`.
- `page-links.md`: the page's turn-in: in the words, or its own line.
- `page-rewards.md`: the page's rewards: medallions, slots, the pinned block; `medallions.md`.
- `xp-bar.md`: the XP bar, its tooltip.
- `readme.md`: the add-on's page (README, CurseForge): the wipes; its icon.
- `map-dim.md`: other quests' Questie icons dimmed while a quest is open; Questie's alpha, the one exception to
  read-only.
- `map-light.md`: the map highlight: a place pointed at or clicked.
- `chain.md`: the chain pane: rows, XP, the step line, the party, the chain over the map.
- `chain-panel.md`: the chain's header on the page, its panel (steps by place, the fold, Rewards) and a step on the page.
- `chain-tabs.md`: how the chain's panel sits over the map, its places.
- `chain-overview.md`: the chain's rewards: words, clicks, reputation, the maximum level; `quest-gold.md`.
- `chat-links.md`: a quest linked in chat.
- `settings.md`: the settings; `settings-feel.md`; `edit-mode.md`.
- `colours.md`: the looks, Settings > Theme, a region's colours; `panel-texture.md`: textures, `zone-headings.md`,
  `carved-lines.md`, `simple-headings.md`.
- `app.md`: keys, Esc, the abandon popup, the first open, tracker redirects.
- `swap-motion.md`: Swap's open and back: motion, presses, sounds.
- `process.md`: process and everywhere: build plan, Questie bridge, working rules, cleanup, type scale, non-goals,
  open rounds.
- `docs/history/decisions-archive.md`: what a later decision replaced, and build logs, under the same titles.

## Where each old section went, in the old order (docs/decisions.md until 24 Dec 2026)
- The user's decisions in the build plan (9 Dec 2026): `process.md` (item 1); `app.md` (items 2, 5); `page.md` (item
  4); parts in the archive.
- Later decisions (BUILD-NOTES): `map.md` (Show on map); `process.md` (the Questie bridge, working rules, the
  restructure); `app.md` (the abandon popup); `frame.md` (no drop shadow).
- The cleanup (13 Dec 2026): `process.md`.
- Open deviations (BUILD-NOTES): `header.md` (From M1); `page.md` (From M4); `app.md` (M5); `settings.md` (the
  untested risk).
- Themes (10 Dec 2026): `process.md` (GitHub); parts in the archive.
- Releasing (17 Dec 2026): `process.md`.
- Panes: "P · C0 on frame plate" (11 Dec 2026): `frame.md`; parts in the archive.
- Build 1: headers (11 Dec 2026): `header.md`; `list.md` (item 6); parts in the archive.
- Build 2: chain and tray (12 Dec 2026): `chain.md`; parts in the archive.
- Build 3: map (12 Dec 2026): `map.md`; parts in the archive.
- The test-and-fix pass (12 Dec 2026): `list.md` (items 2-4); `map.md` (item 1); `xp-bar.md` (item 6); `header.md`
  (item 7); parts in the archive.
- Design round build A: the selection panel P3 (12 Dec 2026): the archive.
- Design round build B: XP in the chain rows and the quest list (12 Dec 2026): `chain.md`; `list.md` (item 2).
- Design round build C: the Map tab B1 and the pane's header (12 Dec 2026): the archive.
- Design round build D: the XP bar (12 Dec 2026): `xp-bar.md`; parts in the archive.
- The quest list matches Clean Quest Tracker (12 Dec 2026): `list.md`; parts in the archive.
- Footer round F6: the XP bar inlaid in the lip (12 Dec 2026): `xp-bar.md`; parts in the archive.
- The chain pane: the whole chain, the party, the step's objective, Esc (12 Dec 2026): `chain.md` (items 1, 2, 6, 7);
  `app.md` (item 5, Esc); parts in the archive (items 3, 4, 8, 10, 12: the panel).
- The cog menu: step XP switch, idea groups gone (13 Dec 2026): the archive.
- Scrolling and the first open (13 Dec 2026): `list.md` (scrolling); `app.md` (the first open).
- The chain panel's tabs (13 Dec 2026): the archive; what still holds: `chain-tabs.md`, `chain-overview.md`.
- The chain panel, rounds 1 to 2e (14 Dec 2026): the archive; the drawer's depth: `chain-tabs.md`.
- The Overview's middle, Showcase (round 42, 17 Dec 2026): the archive; its words: `chain-overview.md`.
- The whole tab clickable, Rep as one total, the maximum level's XP (21 Dec 2026): the archive; `chain-overview.md`.
- The chain's beads and rail (13 Dec 2026): `chain.md`.
- Pane sizes and long titles (13 Dec 2026): `frame.md` (the ask, the pick, M3); `list.md` (M1); `header.md` (the
  search); parts in the archive.
- The painted theme removed, the XP bar rebuilt (13 Dec 2026): `frame.md` (item 1); `list.md` (item 5); parts in the
  archive.
- The XP bar's intervals and square ends (13 Dec 2026): `xp-bar.md`; parts in the archive.
- The type scale "Six" (13 Dec 2026): `process.md`.
- Quest requests from trackers open this window (13 Dec 2026): `app.md`; parts in the archive.
- All roads lead here: every way into the game's quest log (15 Dec 2026): `app.md`.
- Non-goals (v1) (PLAN.md §7): `process.md`; parts in the archive.
- Map mode MM1: the user's words (14 Dec 2026): `map.md`.
- Map mode: the map is Blizzard's own (14 Dec 2026): `map.md`; `chain.md` (MM2); `list.md` (MM3).
- Map clicks: a quest's icon opens its page (21 Dec 2026): `map-view.md` (`map.md` is at its size cap).
- Opened in combat: no map open till it ends, a dimmed placeholder map (21 Dec 2026): `map-view.md`.
- The page's footer as one button bar, bigger item icons (round 39, 21 Dec 2026): `page.md`; the archive.
- The XP bar in the game's look (14 Dec 2026): `xp-bar.md`; `frame.md` (the window's border on top); `map.md` (quest
  areas).
- The XP bar: earned + ready only (14 Dec 2026): `xp-bar.md`.
- The list / page grip's drag (14 Dec 2026): the archive (the grip went 17 Dec 2026).
- The list's rows, the breadcrumbs and the header's edges (14 Dec 2026): `header.md` (the breadcrumbs, the edges);
  the grip's handle in the archive (gone 17 Dec 2026); parts in the archive.
- The header bar, round 2 (14 Dec 2026): `header.md`.
- Level headers across the seam (15 Dec 2026): `header.md`.
- The quest page review (14 Dec 2026): `page.md`; `list.md` (the scroll bars).
- Swap's right-click Back and the page's type (14 Dec 2026): `frame.md` (right-click Back); `page.md` (the page's
  type, the turn-in line); the archive (the chain panel).
- The rewards block (14 Dec 2026): `page-rewards.md`.
- The page's turn-in line and chain line clicks (14 Dec 2026): `page-links.md`.
- The rewards pinned, bigger medallions (14 Dec 2026): `page-rewards.md`; `page.md` (softer dividers);
  `swap-motion.md` (the presses and the motion); parts in the archive.
- Map mode's window as one piece: Esc and layering (14 Dec 2026): `app.md` (Esc); `frame.md` (layering).
- Swap's open and back (15 Dec 2026): `swap-motion.md`; parts in the archive.
- Quest focus from the list (15 Dec 2026): `list.md`.
- The settings window (15 Dec 2026): the archive; `swap-motion.md` (a quick right-click).
- Under the list removed (17 Dec 2026): the archive; `frame.md` (the grip, gone).
- The settings review: 12 settings removed (17 Dec 2026): the archive.
- The scroll bars' gutters (17 Dec 2026): `list.md`.
- Swap's Back shuts the chain; right-click Back anywhere (17 Dec 2026): `frame.md`.
- The chain line reads pressed while the chain shows (17 Dec 2026): the archive.
- The turn-in in the words, the chain line raised (round 42, 21 Dec 2026): `page-links.md`; the line in the archive.
- The list's XP gone (17 Dec 2026): `list.md`.
- The party pill on quest rows (17 Dec 2026): `party.md`.
- Auto-open chains, the map's chain button gone, the Back bar's first-time tip (17 Dec 2026): `chain.md`.
- Map icons: the first-open question (17 Dec 2026): `app.md`.
- Other quests dimmed (17 Dec 2026): `map-dim.md`.
- No fade; the zone (17 Dec 2026): `map-view.md`.
- Design rounds rejected or still open (12-15 Dec 2026): `process.md`.
- Reopening the log goes back to the list (21 Dec 2026): `frame.md`; `map-view.md`.
- The tooltip's full-width bar and darker back (21 Dec 2026): `xp-bar.md`.
- Hiding the quest list (21 Dec 2026): `frame.md`; `xp-bar.md` (the bar then).
- Round 44, the polish (22 Dec 2026): 1, colours: `colours.md`, `page-rewards.md`; 2, the chain:
  `chain-panel.md`; 3, the page: `page.md`, `page-rewards.md`, `page-links.md`; 4, list and path: `list.md`, `path.md`;
  5, the map highlight: `map-light.md`, the archive.
- Round 71 (24 Dec 2026): `path.md`.

## Replaced by round 82, the settings designed again (25 Dec 2026; `docs/decisions/settings.md`), word for word

### Edit mode (`edit-mode.md`, rounds 68 and 80; removed whole)
Round 68 (23-24 Dec 2026): a mode in which a click on any part of the log opens that part's settings. Pictures (private):
https://claude.ai/artifact/9D948UqsmbAsmJEn2KwW8k (the first set only; the later sets were stills in the chat).

#### What was asked
- "like Ellesmere UI did recently, where like it allows them to enter a mode and click on anything, and that would open up the
  setting bit for that exact setting ... be able to tweak something that they wanted very easily ... and this would go across all."
- Built on "Yes, build it. But I want you to take inspiration ... a bit of copy review" (`settings.md`, "The words").

#### What the user picked
1. **The way in:** the words "Edit mode" and a small switch in the title bar: "this is like a mode really you go into". Not a
   lit button like the sort's, not a click that Settings or the cog starts, not a menu row.
2. **The title bar's four buttons** (settings, lock, maximise, close) are squares, 30 px, 6 apart (dark boxes then, red
   since round 76: below); the switch stands left of them after a gap and a thin line. While the map is docked ours are drawn
   over Blizzard's own two, the clicks theirs (`ns.TitleCover`).
3. **The settings open beside the part**; a **thin line** goes round it, and its name shows as the pointer is on it; a **card over
   the map** says the mode is on: "Click any part", then Quest list | Quest page | Quest chain, then All colours.
4. **Ten colours, each for one kind of thing** ("granularity and detachment"; "it changes quest list titles. Like throughout ... it
   would affect the chain as well"): quest names, completed, zone names, titles and labels, the quest page, highlight and icons,
   the map path, buttons (and their words), frame and lines, backgrounds. Each is the theme's until it is changed, kept with its
   theme, and changes nothing else. **This brings back colours of your own**, which round 66 took out of the settings pages: they
   live in Edit mode only.
5. **All colours**: the ten in one list on the card, picked where they stand: "I think that's pretty neat".
6. **No box for what is a button already:** "I don't think we need to be able to click on pin and sort ... those are already
   buttons". So search, All / Ready, the plus, the title bar's four, Auto-open chains and the chain's two tabs work as usual.
7. **Every box has one shape:** its name; one grey line saying where it is seen; its colour; one or two settings; Undo and "More
   settings", which opens the settings window on that page. Nothing on "what else changes": the log shows it, outlined.
   Undo puts back all the box holds as it opened; in the settings window, a pick made in a box is the last change like any other.

#### After the user tried it (24 Dec 2026; every control then clicked in the game)
- **All colours stays open** when the card's Quest list | Quest page | Quest chain is clicked: "kind of hard to fluidly be able to
  see what settings are changing what". A part's own box still goes with its part.
- **Save colours** and **Back to defaults** in the boxes and on the Theme page, and a question before another theme takes colours
  that aren't saved: "There should be a save button"; "I'm lost as to how to get back to my starting point"; "we kind of say, oh,
  this will override ... your custom changes". How it works: `colours.md`, "Save colours".
- Frame and lines, and Backgrounds, changed nothing: a theme has parts of those names too, and they went there. Fixed.
- Found besides: near-black swatches taken for the same colour (three of seven backgrounds shown); a swatch's tooltip over its
  row (the name is said in the row now); quests faded at the list's ends outlined and clicked (Background opens there now, which a
  long list showed nowhere); a background picked with the zones over it (they fold while the pointer is on its box, as in
  Settings); names cut at a window scale other than 100%; a hidden list back for good once the log was closed in Edit mode or
  Settings.

#### A quest's own kind, in two clicks (round 80, 24 Dec 2026)
The user, of the way in through Settings: "It's quite a lot of clicks ... maybe like if there is any improvement to be done". Shown as a picture, then "build it".
- **A quest clicked opens the colours of its kind** (`colours.md`, "Six kinds of quest"): "Hard quest", "3 or 4 levels above you", Number and Name with ten
  swatches and the wheel each. Only quests of that kind are outlined with it, and the tag over a quest names its kind. A step the same: Finished steps, Your
  step, Later steps. So "Quest names" and "Completed" are no longer boxes; "List text size" left the box: it is under Quest list.
- More settings opens the part of the page that has it, at that kind or step.
- My call, not drawn: All colours has nine rows, the first "Quest colours", which opens Settings > Theme > Quest names: six kinds of two won't fit a row.
- Seen in game, 24 Dec: a quest's box, Undo, All colours. Not: a step's box, Save colours.

#### My calls
- Off with the switch, with the log (Esc shuts both at once, as before), as a fight starts and as Settings opens. The log is then
  as the player left it: the view, the quest, the chain.
- What lies on the parchment is outlined in dark: the light line is lost there.
- A colour that couldn't be read is made lighter or darker by itself (`low`, `high` in `Core/OwnColors.lua`): no black names on
  the dark list, no white ink on the page.
- "Highlight current zone" (`zoneHigh`, on) is new and only here: off, your zone's name is as the others' in the list and chain.
- The wheel goes through to the list, the page and the map; a box takes it, so nothing moves under it.
- The buttons' face has the theme's eight colours only: Blizzard's red art is kept while it is red.

#### Where it is
- What can be clicked in an area, it says itself, beside what draws it: `UI/List/ListParts.lua`, `UI/Page/PageParts.lua`,
  `ns.ChainParts` (`ChainSteps.lua`), `ns.PathParts` (`MapPath.lua`). A row or a block built another way: its line there too.
- `UI/Edit/`: `EditMode.lua` (on and off, places, clicks), `EditParts.lua` (all of them, asked afresh each frame),
  `EditBoxes.lua` (what is in each box: a new part starts here), `EditBox.lua`, `EditColors.lua` (swatches, the game's colour
  wheel), `EditAll.lua`, `EditCard.lua`, `EditMarks.lua` (the lines), `EditSwitch.lua`. Sizes: `Core/Layout/Edit.lua`.
- The colours: `Core/OwnColors.lua` (which of `ns.C` is whose: a new colour of `ns.C` goes into one of them), saved in
  `db.lookTweaks[theme].own`, until then in `db.lookDraft` (`Settings/Looks.lua`).
- The controls and the pictures are the settings window's own (`ns.Opt`), so a new heading or background shows here too.
- Tests: `tests/test_edit.lua`; `colours` holds that no colour is two kinds' and that all of them repaint the whole log at once.

### Six kinds of quest, three kinds of step (`colours.md`)
The user: "Why is level only color different from by difficulty?"; "we need more customizability around the quest colors in themselves, all the while
helping ensure the user knows exactly what he's changing"; of picking them one kind at a time: "I very much like the direction". How it looks: `settings.md`.
- **Six kinds** (`Core/QuestKinds.lua`): Very hard (5 or more levels above you), Hard (3 or 4), At your level (within 2), Easy (3 or more below), Very easy
  (far below), Ready to hand in. **Each has two colours, its number's and its name's.** Three steps: Finished, Yours, Later, a colour each: the name, its
  number a little darker, its piece of the bar.
- **Four looks** set all six at once: Full colour, Soft colour (number and name), White names, Gold names (only the number coloured). Another look
  picked drops the player's own kinds, not their other colours; Undo brings them back.
- Kept with the theme like any own colour (`db.lookTweaks[theme].own`: `hardNo`, `hardName`, `stepNow` ...). `ns.QuestInk(q)`, `ns.KindRGB`.
- A number of its name's colour is a little fainter beside it, as it was; of another colour it is at full strength.
- An older save (`Settings/Looks.lua`): Edit mode's one "Quest names" colour is every unfinished kind's name and your step's; "Completed", a ready quest's
  and a finished step's. The Theme page's "Completed" choice is gone; what was picked of it is kept as those two colours.
- **My call:** your step has its own colour now, whatever look the list's names have; before, it followed them.

### Save colours (`colours.md`)
- A change is worn at once and waits (`db.lookDraft`): it outlives a close and a /reload, but isn't the theme's yet. **Save colours**
  keeps it with the theme (`db.lookTweaks`); lit while there is something to save. **Back to defaults** is the theme as it comes; it
  asks first ("Click again to reset"), and is saved so at once. It takes the place of "Reset this theme" and "Reset all colours".
- Another theme picked while something waits asks: Save and switch, Switch without saving, Cancel. With nothing waiting it just
  switches. What is saved is back whenever its theme is picked again.
- The question's box (`UI/Options/ThemeKeep.lua`) shows the new theme on the log behind it. As it closes nothing is tried until the
  pointer moves (`K.Still`): Cancel had put on the log the theme that lay under the button.

### Every page drawn again as one window (`settings.md`, rounds 78 and 80)
The user: "it looks like you're trying to cram a lot of stuff into a small space ... I don't want you to be limited by the size"; then, of
the first tries, "too chunky ... today is too compact and too crammed ... try and find a middle ground"; of side arms from a control to the
list: "too much garbage". Quest list: "go with A" (tabs along the top), "we'll lock that in". The rest: "I very much like the direction";
"Yes, build it with the parent sessions one above as well." Pictures: stills in the chat.

| Page | Its parts | Settings |
|---|---|---|
| General | | Quest list side, Window size, XP bar; two sounds |
| Theme | Theme | ten themes, each its own corner of the window; Buttons |
| | Quest names | four looks; then each of six kinds of quest: its number, its name |
| | Chain steps | Finished steps, Your step, Later steps: a colour each |
| Quest list | Background | five pictures, Emblem, Darkness; Open zones: Zone maps, Dungeon paintings, Darkness, Picture strength |
| | Zone headings | four looks, Strength, the mark (four, an icon or a word, by the name or at the right) |
| | Size and spacing | Compact, Standard, Roomy; the seven sizes |
| Quest page | | Page animation, Reputation, Reward choice box |
| Quest chain | | Chain position, Text under a step, Steps with text |
| Map | | Quest icons, Dim other quests |

- **One grid**: the pages' names along the top, a foot saying what the page does, Undo and Done, Reset; a setting is a row 76 high, its name
  over a grey note, the control at the right end, the light edge to edge. A page's parts are names along its top. A control with nothing to
  do is faint, its note saying what it needs.
- **Settings move aside, never the thing shown**: "I'd much rather it appear actually where it does appear". For Quest chain, Map and Chain
  steps the window is only as high as its rows, its foot staying put; the example chain has four steps, so all of it fits above.
- **Nothing here that the log has a control for**: "remove anything that we have an option for already in the UI ... sorting and pinning to
  the top ... and also auto open chains". Auto-open chains (the tick over a quest's page) and Current zone (the pin) are gone from here;
  your zone, once pinned, always stays at the top (`zone-first.md`).
- **Quest names in steps**: "what does level only mean?"; then "It's a lot just in your face ... have you ever heard of ... partitioning?"
  First one question, a look of four; "Choose colours" leads to one kind of quest at a time. How it works: `colours.md`, "Six kinds of
  quest".
- **Fewer clicks to a colour of one's own** ("It's quite a lot of clicks"): a click on a quest in the list picks its kind, from both of
  Quest names' pages; in Edit mode the quest, then the colour (`edit-mode.md`). Settings open on the part last used.
- **An example list** beside Background and Zone headings (`UI/List/ListSample.lua`), so each choice shows whatever is in the log. Not a
  click, fold, search or place in the player's own list is touched. Size and spacing is on their own, the size pointed at lit as tall as it
  is.
- **Every picture is a piece of the real list or window** at its real size, the backgrounds' excepted: all of the list, small.
- My calls: a side's emblem as one picture and three ways to stand it (the same nine saved values); a gap of 0 is lit 4 px high; the
  examples' levels follow the player's.
- Passed over for Quest list: six ready-made lists to pick from, a low shelf under the log, the list in the middle with its parts round it.
- Built 24 Dec; seen in game that day, two faults mended: the example quests' colours, Undo after the wheel's Cancel. Not seen there: another
  theme or own colours kept, a slider dragged, without Questie, a fight. `UI/Options/`: `OptionsWindow`, `OptionsTurn` (`K.Stack`:
  one of several things in one place), `OptionsRows`, `OptionsPages`, `PageTheme`, `PageNames`, `PageSteps`, `PageList`, `Swatches`,
  `ColorWheel`, `OptionsLight`, `OptionsShow`. Suites options, optionsview, pagetheme, pagelist, kinds.

### An example chain; no chain in a tab (`settings.md`)
"I didn't realize that there was an option for the chain position to be in a tab. Remove that"; and of the player's own chain beside the
page: "you're not actually able to see the changes ... is there not ... an example quest". The first build (seven steps): the archive.
- **Quest chain shows a made-up chain** (`Data/ExampleChain.lua`): you on step 2 of 4, two zones and a dungeon, so every choice changes
  something. The page beside it is that step's. Its steps can be clicked; its buttons, chat links and party are off; nothing is saved.
- **The player's own come back however it is left**: page, step, view, scroll, fold and the map as they had turned it.
- Without Questie: greyed, on their own quest. Edit mode's Quest chain: their own chain, else the example.

### Fewer settings, shown on the log (`settings.md`, round 66)
69 settings on ten pages became 35 on six: "Build recommended". Page: https://claude.ai/artifact/CgtK4w2drEkSdmsY7RpqWt. As it was built
then, and Quest list's two tabs (round 67): the archive. What of it stands:
- The window opens exactly over the map; one Esc shuts it with the log.
- **Pointing at a choice tries it on the log**, nothing saved; leaving puts it back; a click keeps it. Not tried: what would move the window
  or needs a click (Quest list side, Window size, switches, Page animation, the map's icons).
- **The log shows what a page is about**; the player's own view comes back after. Theirs too once they go on from it (a quest picked, Back);
  a quest that leaves the log meanwhile isn't that: their page comes back, on the next one.
- Save colours and Back to defaults show only once something is changed; a changed theme not in use has a dot (`colours.md`).
- Textures only where they matter: the list, its headings, an open zone, the reward choice box. The rest is fixed (`Logic.TEX_FIXED`).

## Replaced on 25 Dec 2026, hours after round 82 (`docs/decisions/colours.md`, "A chain's steps have colours of their own")
- **The same in a chain**: a step wears its quest's colour; steps behind you are dimmer (0.74), later ones a little (0.86). The three step colours of
  round 80 are gone. The bar beside the steps keeps its green, gold and empty.

## Replaced on 25 Dec 2026 (`docs/decisions/readme.md`, "The page, again")
### The page (17 Dec 2026; round 44-readme, the user's picks)
Playground: https://claude.ai/artifact/C682UFb7hWZ15oE3TsmkuW (its source, the drawing of every panel and the copy
review, is in the artifact). Asked for: a page built from pictures that carry the words (Clean Quest Tracker's
labelled close-ups: real in-game rows on a dark panel, thin gold lines to short labels), not an HTML page; every
headline, label and blurb checked from a brand-new player's view (no builder's words: docked, Swap, Overview,
medallion, pill, tick); short and concrete.
- The user's rule (first review): "show what CQL does differently or adds, never re-teach Blizzard's default
  behaviour". So no labels for zone folding, difficulty colours, done / to-do marks, the story, item clicks, XP or
  money, Abandon / Track / Share; no "opens from anywhere" section; no "and lots more" grid. "Show it on screen while
  you play" became "Track this quest". The chain panel: "perfect, keep as is".
- The order: the hero, Before and after (the list wipe first, then the page wipe), the list, the quest page (labels: Back or
  right-click; Auto-open chains; the hand-in line, click to see them on the map; the chain line, click to see every
  step), the quest chain, the map (Winterspring, not Un'Goro: no quest open, then one open), the XP bar; then text:
  Works with (Questie, Clean Quest Tracker only: no Spoken, no Kerzo), Install and get started, Found a problem?.
- The wipes (asked for: "Make the wipe"; then the list first, both views, the same quest): the game's own map and
  quest log (Clean Quest Log off for one /reload) against ours, The Apes of Un'Goro, one scene, shot in one game
  turn. "The top border of both windows the shared baseline", both windows whole, the shorter ending earlier. The
  user picked **WebP** over GIF. Made by `python tools/wipe.py` from `tools/readme-src/` (the windows cut out of
  the 4K shots; the shots themselves are not kept).
- The hero (asked for after the first README, 17 Dec; "Swap it in"): one looping animation recorded in the game,
  in place of two stills (a quest's page with its chain shut, then open). The list, a click on Linken's Memory (not
  Pawn Captures Queen: it needs the list scrolled, and the loop needs the list still), its page (the hand-in pinged
  on the map), a click on its chain line, the chain (step 9 of 13), a right-click on the page, the list: 6.4 s,
  about 2 s on each view, the end the same frame as the start. The real mouse clicked and moved straight off the
  window, so nothing hovers and no tooltip shows; the game's own pointer is drawn in after, gliding eased between
  the real click spots, a little press on each click, no ripples. Caption: "Pick a quest, open its chain,
  right-click to go back"; the title, pitch and small line are text above it. Made by `python tools/hero.py` from
  `tools/readme-src/hero_*` (the frames it uses, cut from the recording; the recording itself is not kept).
- My call (asked to judge it): the list's "Search your quests" and "34 quests of the 40 you can hold" labels left
  out, and "with search" from its blurb: the game's own window has both a search box and "Quests: 34/40" (the list
  wipe shows them), so they re-teach a default.
- Pictures: the panels drawn by the playground at 2x (1720 wide, Friz Quadrata), saved as JPEG (quality 90, no
  chroma subsampling) in `docs/readme/`; the wipes and the hero WebP, 1536 wide. The party counts and names in the list, chain and
  tooltip shots are test members (`Party.Who` overridden for the shot).
- CurseForge: its copy of the page needs the pictures uploaded to CurseForge, or linked from the repo, which is public
  (untried). Before that,
  check that its description editor takes an animated WebP and plays it: CurseForge's moderation policy (modified
  22 Oct 2026) says, of project avatars, "There is a known bug currently with webp formats, avoid using those", and
  nothing of description images. If WebP fails there, tell the user (`python tools/wipe.py --gif` and
  `python tools/hero.py --gif` add 1024-wide GIFs: the wipes about 1 MB each, the hero about 4 MB); don't switch
  quietly. Bug reports go to the CurseForge comments for now.

## The scroll bars, shown only under the pointer (14 to 31 Dec 2026; now `docs/decisions/scroll-bar.md`)
- The page's (the page review's B2, "Only when needed"), then the list's and the chain pane's like it: a flat bar 3 wide, no track, shown
  only while the pointer is on the pane or the bar is dragged; it faded in softly over 0.4 s and was gone at once when the pointer left.
