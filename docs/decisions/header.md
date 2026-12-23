# Decisions: the headers

The title bar and the header bands, word for word: the list's header (search, All / Ready, the fold button), the band
over the docked map (breadcrumbs, filter button) and how the two line up.

## Open deviations (BUILD-NOTES: reported, not "fixed")
- **From M1:** the cog uses CQT's gear (Kerzo's can't ship; since build 1 a gold glyph on a red square); the search
  box border is Blizzard's art; the elite tag mapping is unchecked in game (161 untagged); the Dash pattern
  is unchecked.

## Build 1: headers (11 Dec 2026; the user's "Yes, build it" for the panes mock P, builds 1 to 3)
1. **The picked header** (header-ux round 2): one header strip on each pane, 22.22 fill + 2.22 gold foot line, the
   panes' tops at v 30.7. List: "All N/M" | "Ready N" tabs, search, the red − / + fold button. Page: "Zone  Level N",
   a "Map" tab at the right end. The cog moves beside the x (red square, gold cog, "Options").
3. **The three open questions** (answered in the brief): Esc closes the drawer first, then the window (as before);
   the − / + button stays; the page's red "Quest chain · step N of M" line stays a link.

Superseded parts: `docs/history/decisions-archive.md`, Build 1: headers (item 2, the toolbar's removal; item 4, until build 3).

5. **The book's ring over the header:** the book is lifted above the panes (level +13) and cut to each frame's ring
   hole; in Classic the portrait corner and its gild go with it (+14). Classic also gets a thin gold line above the
   headers, as the painted frame has its own at v 30.4.

## The test-and-fix pass (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\ingame-test-and-fixes.md`)
7. **Headers:** one centre line per frame (`L.head.mid`: Classic 11.11, Full 9.17, Trimmed 9.44 down from the
   header's top) for every item; text drops by `L.head.ink` x its size so capitals, not the em box, sit on it; the
   tabs hang from the header's top so their underline stays on the foot line; 6.67 in from both ends of every
   header (the fold button, the Map tab, World map were 0.6, 4.6, 9). The pane's header got its icon.

Superseded parts: `docs/history/decisions-archive.md`, The test-and-fix pass (item 8, the Map tab's tooltip: the Map tab went 14 Dec).

## Design round build C: the Map tab B1 and the pane's header (12 Dec 2026; `BUILD-PICKS.md` build C)
All superseded (both went 14 Dec): `docs/history/decisions-archive.md`, under the same heading.

## Pane sizes and long titles (13 Dec 2026; the user's picks in the pane-size round, `..\CQL-session-prompts\23-pane-sizes\BUILD-PLAN.md`)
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

## The list's rows, the breadcrumbs and the header's edges (14 Dec 2026)
- The header is not "flush with the top" nor "on the right hand side ... make sure that our inner contents are flush
  with the frame on all sides". Map mode now lifts the headers' row 2.6 (`L.mm.lift`) so it meets the frame's top bar,
  and the window ends 6.1 past the panes as it starts 6.1 before them (`L.SetWidths`' trim: the mock's 1.7 kept for
  C2's seam, which Map mode has none of): 1046.6 wide, the panel still 330.

## The header bar, round 2 (14 Dec 2026)
Relayed from the main session (the user's words, as given): "make the chevron buttons more compact if at all
possible ... Keep Blizzard's own art and keep it fully inside the band"; the collapse-all button "doesn't update its
text between 'Collapse all' and 'Expand all' ... right-align it so it is the same size as the window's close X above
it and shares its right edge"; the title bar's buttons "cog, lock, maximize, X. Keep the spacing even."
- Done: Blizzard's nav bar and the map's filter button drawn at 0.875 (their 12-point text at our small, 10.5): the
  bar 26.25 high, every crumb 12.5 % narrower, both still inside the band (restored to 1 when the map leaves).
- The fold button's tip says what a click does now, again when it changes under the mouse. In Map mode (map left) it
  is the close box's red face (19.66) with the same right edge, 2.4 past the header's end onto the rail; mirrored, it
  keeps its place at the header's end.
- The title bar runs cog, lock, maximise, close, 2.67 apart (L.SetMapLayout).

## Level headers across the seam (15 Dec 2026)
Relayed from the main session: the band over the map (crumbs, filter button) and the list's header (glass, All |
Ready, fold button) are different heights, their feet not level across C1. "Make the two bands exactly the same
height ... pixel for pixel"; shrinking the left, growing the right or meeting in the middle were all fine, "pick
whichever looks best", the contents centred in each.
- Measured in game: the band 39.77 high, the list's header 24.44, the same top. Three takes shown in game: middle
  32.22 (crumbs as they were), left down 24.44 (the crumbs would drop to 0.67, about 8 pt), right up 39.77 (the list
  loses 15.3). Picked the middle: both 32.22 (`L.mm.head`; `L.SetHeadHeight`, Core/Widths.lua), the crumbs still
  0.875 and just inside the fill, the window 546.85 high (7.55 shorter: the map keeps its size), the list's header 7.78
  taller with its items on the new middle. Level in game, map left and mirrored (foot line on the same pixel rows).
- Side effect: the panel is 15.3 shorter, so a pinned rewards block of three items stays the compact strip even with the
  grip at the top (the full block needs 178 of 344 at most half); Swap's page view still shows it in full.
- Round 2 (the user, same day): "just ... the inner bit ... We don't have this like outer bezel bit at all ... flush with
  the top frame and then flush with the bottom border, which means we can kind of shrink it a bit more without having
  to reduce font size". Now the nav bar's inset border (WorldMapNavBarTemplate's InsetBorder* textures) is hidden while
  docked and shown again on release; the bar (26.25 at 0.875) fills the band's fill, so both headers are 28.47 and the
  window 543.1. And over C1 in the headers' row: "a different divider here, which is kind of like a gray, kind of like
  embeveled, kind of like what we did for the quest rewards section ... the vertical border bit, as a separator
  between the two headers": the gold seam now starts under the headers' row; over it, the header's fill and foot line
  with a grey groove (dark 1.11 + pale lip 0.56, fading at both ends; `L.mm.join`, C.headGroove / headLip).
- Round 3 (the user, same day; the crumbs' part is in the archive): the Ready tab has no icon; the title bar's four buttons
  sit `L.mm.max.shift` (5.2) further left, so the fold button under the close box clears the frame's rail; All | Ready by
  the fold button, centred in the band (the user's pick: "Keep A + T1").
- Same day (the user): "the core button to be vertically centered aligned ... If we have the red X on that button ...
  Just allow that to overlay our the top": the map's filter button is centred in the band's fill (`crumb.filter.y`
  gone); its red reset badge falls where it falls.

## The search glass smaller; your zone's switch (21 Dec 2026, round 41)
The user: "can you make the search icon in that header a bit smaller?" The glass 15 (was 18). Between Ready and the fold
button, the map pin button for your zone first: `zone-first.md`.

## The search clears itself (22 Dec 2026)
The user: "clear the search bar whenever we close the quest log. Or whenever a user clicks into a quest or comes out of a
quest, etc." Before, a quest's page or a shut log kept it.
- `ns.DropSearch` (`UI/Header/Search.lua`) clears it and shuts the box at once, unseen: the log shut by any route, a
  quest's page in the list's place, Back. The quest is picked first and, with the motion on, the search goes as the
  motion ends: rows and header fade as they stood, no row changes under the click.
- Up / Down picks the next match, then the search shuts as by its X.
- Kept: All / Ready, folded zones, zone first, the two-step Esc; the search under a hidden UI (Alt+Z) and through a row
  menu's Track, Share and Abandon (no quest opened). OpenQuest always unfolds its quest's zone.

## The world path as smooth arrows (22 Dec 2026, round 44 part 4)
The approved playground (Iteration 8; link in `list.md`). `UI/Frame/MapPath.lua`, sizes `L.mm.path`, art `make_art.py`:
- World red from the frame's edge, under the book, whose ring shades it; the steps between in the panel's colour; the
  place shown gold; a gold line on each point; a soft arrow where a step has a menu, up while it is open.
- The docked map's nav bar lies clear (alpha 0) over it, so its clicks, menus and tips are the game's own; nothing hooked.
  Ours follows its buttons (`ns.SyncPath`). A bar too short shows "..." first, in red. From the review: the bar is clear only
  while our path shows (a map the fight holds after the window shut keeps its own), and World's button, which reaches 15
  over the next, takes clicks only to its red point (`ns.HoldNav`; `ns.FreeNav` gives both back).
- No map in the slot: the same path as a label.
- The user, same day: "the clickable area for the dropdown is extremely small. My intuition is that you're able to click on the
  entire box and it would open up that dropdown." So the place shown opens its list from all of its arrow, and lights with
  its name. On a step before it the name still goes to its map, the rest opens the list. The game's own button
  reaches further (`fitMenu`; given back by `ns.FreeNav`); its list hangs where it did.
My calls: names keep the bar's own places and the small size (10.5); the band behind keeps the header's own fill, so both
headers match. Fold all stays red.
