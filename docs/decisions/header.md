# Decisions: the headers

The title bar and the header bands, word for word: the list's header (search, All / Ready, the fold button), the band
over the docked map (breadcrumbs, filter button) and how the two line up.

## Open deviations (BUILD-NOTES: reported, not "fixed")
- **From M1:** the cog uses CQT's gear (Kerzo's can't ship; its red button: "The title bar's four", below); the search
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
The search as a glass at the header's left that grows over the tabs (the user's words), its first looks: the archive, same
heading. What stands: the glass leads the header on its centre line; the box is `CleanQuestLogSearchBox`; filtering as you type,
"shown/total", Enter keeps the filter, the X clears and shuts, the first Esc clears and the second leaves, left empty it shuts.

## The list's rows, the breadcrumbs and the header's edges (14 Dec 2026)
- The header is not "flush with the top" nor "on the right hand side ... make sure that our inner contents are flush
  with the frame on all sides". The headers' row now sits 2.6 higher, on the frame's top bar,
  and the window ends 6.1 past the panes as it starts 6.1 before them: 1046.6 wide, the panel still 330.

## The header bar, round 2 (14 Dec 2026)
Relayed from the main session (the user's words, as given): "make the chevron buttons more compact if at all
possible ... Keep Blizzard's own art and keep it fully inside the band"; the collapse-all button "doesn't update its
text between 'Collapse all' and 'Expand all' ... right-align it so it is the same size as the window's close X above
it and shares its right edge"; the title bar's buttons "cog, lock, maximize, X. Keep the spacing even."
- Done: Blizzard's nav bar and the map's filter button drawn at 0.875 (their 12-point text at our small, 10.5): the
  bar 26.25 high, every crumb 12.5 % narrower, both still inside the band (restored to 1 when the map leaves).
- The fold button's tip says what a click does now, again when it changes under the mouse. In Map mode (map left) its
  right edge is the close box's, 2.4 past the header's end; mirrored, it keeps its place there.
- The title bar runs cog, lock, maximise, close, 2.67 apart.

## Level headers across the seam (15 Dec 2026)
Relayed from the main session: the band over the map (crumbs, filter button) and the list's header (glass, All |
Ready, fold button) are different heights, their feet not level across C1. "Make the two bands exactly the same
height ... pixel for pixel"; shrinking the left, growing the right or meeting in the middle were all fine, "pick
whichever looks best", the contents centred in each.
- Of three heights shown in game, the middle one (then round 2); the measures: the archive, same heading.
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
  sit 5.2 further left, so the fold button under the close box clears the frame's rail; All | Ready by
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
- Kept: All / Ready, folded zones, zone first, the two-step Esc; the search through a row
  menu's Track, Share and Abandon (no quest opened). OpenQuest always unfolds its quest's zone.

## The header in the hand of its two newest buttons (round 60, 23 Dec 2026)
The user: "bring some of this into the new style ... Namely the search bar button. The all tab, the ready tab ... brought in line
with like how the other icons here are on it ... show my current zone first and sort the list ... how they're on and off ... I want
the search to be like super smooth as well and be part of it whenever it's active"; "Also include this checkbox as well and bring it in
line with our other checkboxes"; "Make sure for anything that should be center vertically aligned, make it so." Shown as 13
pictures; picked: "Build 3, 8 and 12". Built (`UI/Header/HeadBox.lua`, `Toolbar.lua`, `Search.lua`; `L.head.tab`, `L.search`, `L.here.btn`):
- **All and Ready (3)**: one dark well in two parts, 6 px before the pin; the chosen part lit as the pin and the sort button are, its
  light weaker (0.12: at 0.3 it read as a gold wash). Two separate buttons looked like two switches. No wash, underline or rule.
- **The search button**: a square as the two others; its glass and the field's X drawn by us in the sort icon's hand.
- **Pressed**, new for all: dark, what is in it 1 px lower.
- **The field (8)** grows from the glass up to the pin; the pin, the sort and the fold button stay in use. Gold while typing;
  bronze once kept, the glass still gold; the count red when nothing matches. The header goes dark no more.
- **Motion**: open 0.24 s, shut 0.18 s, the page slide's curve; only the right end moves, on whole pixels. All and Ready fade where
  they stand, gone as the end reaches them. The words, count and X fade in 50 ms, the filter gone at once.
- **Auto-open chains (12)**: the list's soft tick box, alight with the pointer anywhere on the row; words gold while on.
- **Middles**: "Back", "or" and "Auto-open chains" stood 1.5 to 2 px high: 2 px lower (`L.mm.swap.drop`).
- **Seen in game 23 Dec**: middles within 0.5 px; open 0.23 s, shut 0.18 s, a step every frame. Not seen: other looks, the list on the left.

## The fold button as the rest of its row (23 Dec 2026)
The user: "for the expand all collapse all button ... making that in line with everything else on that row"; of four signs in the pin's dark
square: "the plus and minus, which I think is number 1". As big as the sort button, its right edge still the close box's, never lit; its signs
ours (`GlyphPlus`, `GlyphMinus`). Undoes "Fold all stays red" and its size of 14 Dec. Released, not seen in game yet.

## The cog and the padlock light up while in use (24 Dec 2026)
The user: "whenever we have like our icons there where we have it unlocked, or whenever options has been clicked and we are in
options, we should do the same kind of glow styling or the active styling as we do with the sort, the list icon, things like that".
- The cog is lit while the settings window is open, however it opened or shut; the padlock while the window is unlocked, so it is dim
  after a reload and each time the log opens. The sort button's own lit look then; a gold rim since round 76 (below).
- The maximise button and the close box stay as they were: a click on either shuts the log, so neither is ever in use while it can be seen.
- `b.Light(on)` (`UI/Header/HeadBox.lua`), called from `Lock.lua` and `OptionsWindow.lua`.

## The title bar's four in Blizzard's red again (round 76, 24 Dec 2026)
The user: "it's possible to do the same style of Blizzard buttons that we have today ... where they're the red version ... the
golden bit, the same as ... the back button and the abandoned text and untrack, but bring back the style that we had before. But
just make them fit as good as we do right now ... but also make sure that the cog and the lock do the golden light up". Picked from
four, each with two ways to light: "B, gold rim". Pictures: stills in the chat.
- **The button is Back's and Abandon's**, cut to a square from its own two ends, 30 px: one picture up, one pressed (`Media/RedUp`,
  `RedDown`: `tools/make_art.py`). All four from it, so all as big and as centred; before, the arrow and the X were Blizzard's whole
  picture, whose rim is smaller than its square, and the cog and the padlock had no pressed look. Our own icons on all four.
- Pointed at: Blizzard's own light. Pressed: pushed in, the icon 2 px right and down, dimmer.
- **In use** (the cog, the padlock): the rim turns gold, red inside, a soft glow round it. Today's glow alone got lost on red.
  (Shines since 31 Dec 2026: below.)
- A theme with its own button colour (Midnight, Pine ...) has them in that colour, as its Back and Abandon.
- 1 px lower: they stood 1 px high between the bar's two gold lines.
- Squares, 6 apart, at the bar's right end (round 68). While the map is docked ours are drawn over Blizzard's own two, the clicks theirs
  (`ns.TitleCover`).
- The row below keeps its dark wells: the window's own buttons red, the list's dark.
- Replaces the raised look of the same day (the bar's stone, a shade lighter; "go with B"), which was never committed.
- Not picked: as it was before round 68 (A); red with today's thin gold line (C); a darker red until pointed at (D); a dark ground
  under the lit icon (B2); Blizzard's own arrow and X.

## The cog and the padlock shine in use, a bigger X (31 Dec 2026)
The user: "I think the ring border around it and the cog or the lock itself need to be like more glowy ... more luminescent, rather than doing this
kind of bleed of a luminescence across the entire button ... more noticeable in terms of that it's actually clicked"; "whether our X needs
to be like a bigger size". Of three, from pictures: "A but reduce the luminousity by like 15%", then "Build it".
- **A2:** a bright gold ring with a glow, the icon brighter with a soft halo, the red left red (`L.redSquare.lit`; `Media/LitRing`, `LitGlow`,
  `*Halo`). The arrow for other add-ons' map buttons the same, as it had the old light too.
- Pressed, the shine goes with the icon and dims. In a soft gold (Midnight) it is nearer cream.
- **The X 22** (was 16): as big to the eye as the cog and the padlock.
- Not picked: almost white (B); a thick ring (C); the X at 19 or 25.
- Turned down the same day: bigger buttons in the top two rows ("not the buttons work").
- In game 31 Dec 2026: the cog and the padlock in use and not, the X. Not: the arrow lit, another theme.

## The book in the ring and the path over the map
Rounds 44 and 71: `path.md`.
