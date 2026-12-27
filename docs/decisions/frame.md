# Decisions: the window

The window as a whole, word for word: its frame, seams and layering, the drop shadow, the lock, the list / page grip
(gone), and Swap's right-click Back.

## Later decisions (BUILD-NOTES)
**No drop shadow** (the user's decision, 10 Dec 2026): "can you actually just remove it from the add-on, the drop
shadow?" The window has no drop shadow and the cog menu no "Drop shadow" switch (19 switches; decision 3's "20" above
is as it was decided then). Gone with it: `ns.BuildShadow`, `F.shadow`, `F.shadowTex`, `Layout.shadow`,
`Media/Shadow.tga` and make_art's `shadow()`; level L+9 is left free. The mock's `.win::before` shadow (a hollow box
3 / 4 / 3 / 9 units outside the window) showed a light band between the frame and the shadow, and a review page for
fixing it didn't satisfy the user. Don't bring the mock's shadow back, or add another, unless the user asks. An old
`db.ideas.shadow` in saved variables is ignored. The repo before the change: `shadow-before\` in `..\..\WoW Forever Add-ons Archive\CQL-snapshots.zip`.

## Panes: "P · C0 on frame plate" (11 Dec 2026; `..\CQL-session-prompts\17-build-handoff\BUILD-BRIEF.md`)
1. **Picked.** Flush sections with one 3.4-unit gold seam between each pair; Abandon / Track / Share on a strip at
   the foot of the page; **Close dropped** (the header's x closes); the XP footer bar-only, 46 tall, on the frame
   plate; the level and ready labels moved into a tooltip on the ready (blue) segment; a map-over-chain drawer with a
   rewards tray (milestone 2).

Superseded parts: `docs/history/decisions-archive.md`, Panes: "P · C0 on frame plate" (item 2, built on today's frame first: since built over).

## Pane sizes and long titles (13 Dec 2026; the user's picks in the pane-size round, `..\CQL-session-prompts\23-pane-sizes\BUILD-PLAN.md`)
- The ask: draggable panes and a narrower window, "make it so as the inner text description bit is not as wide and is
  actually more about as wide as [Kerzo]'s quest log description area ... and then make everything kind of scale
  around that". Playground: https://claude.ai/artifact/NU8Nmn9TBSfs26cPdEsRdK.
- The pick, word for word: "Your own sizes: list 290 · page 330 (text 286) · chain 290 · window 926 (633 with the map
  shut) · H1 · snap on · titles: Keep (Complete) + full name on hover". No Codex review; M1, M2, M3 in this order.

Superseded parts: `docs/history/decisions-archive.md`, Pane sizes and long titles (M2, the widths; M3 polish; M4, the corner grip; the grip's look; the even borders: gone 14 Dec).

- M3, with the user's condition (13 Dec): "See up at the top right where you got the close icon and the cog icon.
  Can you do the same thing again, but with a lock icon, which will go from open lock to close lock. Whenever you
  open that up, only then can you move the window around and resize the frames ... That way we don't have random
  borders flashing as we are just navigating between the frames on a normal day." Built (`UI/Frame/Resize.lua`): a
  padlock on the cog's red face left of it (`GlyphLock` / `GlyphUnlock`, drawn by tools/make_art.py in the cog
  glyph's style), shut whenever the window opens (not saved). The title strip moves the window only while it is
  open (a change: it always moved before). Open: H1 handles on C1 (list | page trade), C2 (page | chain trade, wide
  only) and the right edge (the page, or the chain pane while wide; the window grows to the right, its left edge
  kept); snap within 8 to the mock's and the default widths and to list = chain; limits as M2; a double click puts
  290 / 330 / 290 back and saves nothing; saved account-wide in `db.widths`; no drag in combat; every pane re-placed
  and re-drawn each frame (`ns.Relayout`, tested equal to a fresh build at the same widths). This reverses the v1
  non-goal "No resizing" at the user's ask. Checked in game 13 Dec.

## The painted theme removed, the XP bar rebuilt (13 Dec 2026; the user, via the build-A session; screenshots of the bar and the list's left edge)
1. "Remove the Default Full and Trimmed theme variants ... I just don't like them anymore." The painted Default theme
   is gone: `UI/Frame/ThemeArt.lua` and `Core/ThemeGeom.lua` left the TOC and the repo (in git history), the cog's
   "Frame" group went, `ns.Theme` / `ThemeOn` / `SetTheme` / `SetThemeDetail` went, `L.ring` and `L.head.mid` hold
   Classic's values only, and a save's `theme` / `themeDetail` are dropped at load: Classic is the only frame. The
   TGAs, `tools/themes/` and the art sources stay until the user says. (16 Dec 2026: the user said; the dead TGAs,
   their sources and `tools/themes/` were deleted, lean-down AR2.)

## The XP bar in the game's look (14 Dec 2026)
- The window's border on top (14 Dec, the user: "the outer border … should be on top of all of the artwork"): the
  NineSlice at L+24, over the panes (+12), seams (+20) and the bar's top (+22); the title, close button, portrait
  ring, cog / lock / maximise at L+26 (the ring's corner metal +27). The footer seam and the bar run
  `xpf.tuck` (3) under the border each side, as Blizzard sets its bars into frames (border over the fill); the bar's
  maths keeps the visible span. Fixes the seam's 3 px gap on the right (it ended at sec.xr, the bar at c2). Replaces
  F6 point 4 (the bar's top over the frame art), which only served the crest, now gone.

## The list / page grip (14 Dec 2026; gone 17 Dec 2026)
The grip between the list and the page, its drag, its rod handle (`GripRod.tga`) and its wider grab went with "Under
the list" (`docs/decisions/settings.md`, "Under the list removed"): a quest always opens in the list's place, so
there is nothing to divide. The text is in `docs/history/decisions-archive.md` under its old titles.

## Swap's right-click Back and the page's type (14 Dec 2026)
The user: in the Swap view a right-click should do the same as Back, "a quick way to backtrack". Then, of the hint
options (CQL-session-prompts/34-swap-back): "use the mouse glyph ... vertically center aligned with the rest of that
row ... after the button, say the word or, and then we have that glyph", then "add the text ... and then after that,
it'll say the quest page".
- Right-click counts on our own frames on the quest's side only (page, strip, header row, Back); never the docked map,
  whose right-click is Blizzard's zoom out (UI/Frame/Swap.lua). The row reads "Back  or  [mouse]  the quest page".

## Swap's Back shuts the chain; right-click Back anywhere on the quest's side (17 Dec 2026)
The user: with the chain panel open, a right-click Back should close it "instead of staying open"; a right-click
"anywhere in that pane" should go Back (the turn-in and "Quest chain" lines swallowed it). Asked whether a right-click
on the chain panel itself should go Back: "Leave it as today". Round `41-chain-open`.
- Back (the button or a right-click) shuts the chain: the drawer's wish off and saved, as the turn-in click does; the
  Chain tab back to Quest. (Esc and reopening: see "Reopening the log goes back to the list", 21 Dec, which replaced
  "reopened, the page and drawer are as left".)
- Widens the bullet above: every child of ours on the quest's side that takes the mouse passes a right-click to Back
  (the turn-in and chain lines, rewards, Abandon / Track / Share, the page's scroll grip, the Quest | Chain tabs);
  none has a right-click of its own. Let go anywhere on the quest's side counts. Not: the docked map (Blizzard's zoom
  out), Spoken's play button (another add-on's), the chain panel (nothing, as before). A red button shows no press
  for the right button unless it clicks with it (Back).

## Reopening the log goes back to the list (21 Dec 2026)
The user: "if we click into a quest and we close the quest log and we reopen it, our log should just reset back to what
it was in the first open ... Blizzard ... clears whatever quest that you're in."
- However the window shuts (L, the book, Esc, X, the game taking its map), a page left open is put back as Back would:
  the list, the chain's drawer shut and saved, the Chain tab on Quest (`ns.ShutSwapWithWindow`, `UI/Frame/Swap.lua`);
  the docked map then opens at the player's zone (`map-view.md`). Kept: the selected quest, the list's scroll and folds.
- `CleanQuestLog.OpenQuest` and a tracker click still open straight onto the quest's page.
- A hidden UI (Alt+Z, a cinematic) shuts the window as every other: the game shuts them all as the UI comes back (in game, 25 Dec 2026).

## Hiding the quest list (21 Dec 2026; round 40, https://claude.ai/artifact/3TJF1CgKAfFvvEVMM8Xw58)
The user, of Blizzard's map corner button: "I don't like the design of theirs at all ... make it so the user can hide
the quest list right panel ... which is preserved whenever they open and close the quest log." The picks, word for
word: "Button: Map corner, dark arrow (Blizzard's page arrow) · Hidden list: Window shrinks · A quest opens while
hidden: shows the list again · Motion: instant · XP bar dividers: Same spacing · Remembered across close, reopen and
/reload", and "whenever the quest list is open, the arrow should be pointing left, and then whenever it's closed, the
arrow should be pointing right".
- Blizzard's spellbook page arrow (its own pressed art, MouseHilight on hover) over their map corner shadow, in the
  map's foot corner by the panel (`L.mm.hide`); with the list on the left it sits in the map's left corner, mirrored.
- Hidden: the panel and C1's seam go, the window is the map's width (709.2), the map stays put on screen; saved
  (`db.listHidden`, `Settings/MapChoice.lua`), kept by Reset to defaults. A tracker click, OpenQuest or a chain's page
  brings the list back with the page, saved. The XP bar: `xp-bar.md`.
- Under the chain (the user, 21 Dec 2026: "It should be underneath the quest chain frame"): the arrow sits just over
  the layer over the map (`ns.LevelMapOver`), the drawer, its panel and edge over it, so a drawer as tall as the map hides
  it and takes its clicks; the corner shadow is on the layer's own frame, under all of them.

## Map mode's window as one piece: Esc and layering (14 Dec 2026)
- Layering: the window, the docked map and the layer over it (`F.mmOver`) share the window's strata (MEDIUM); the
  map's filter button (HIGH by its template) goes to that strata while docked and back on release. In game, toplevel
  frames of one strata draw in raise order (`GetRaisedFrameLevel`), not by frame level: our face drew over the map at
  levels 11 vs 32 after a click on it. `ns.Stack` (`UI/Frame/Window.lua`) raises the three in order whenever one of
  ours was raised out of turn: after each click (GLOBAL_MOUSE_DOWN, the next OnUpdate), each dock tick, and on show,
  dock and new levels.
- The game's panel manager raises its open panels in order (left, the map; then center, right) when one opens: a
  panel it raised after the map (the character pane opened over the window) is raised again after ours, so it stays
  on top. New allowed calls on Blizzard frames: `Raise` and `SetFrameStrata` on `WorldMapFrame` and its filter button
  while docked, and `Raise` on an open UI panel (what a click on it does); a protected panel is left alone in combat.
- Game-checked: the character pane both ways round (it opened over us; a click on our title or map brings all of ours
  over; a click on it sends us under), Esc from the list and from a Swap page, X, L, `/cql`, M, no blocked action.
  Forever Leveling BiS is HIGH strata, so it always lies over our MEDIUM window (whole, map included). Combat and the
  abandon popup's Esc: offline only.

## The window first opens where the game's own quest log does (27 Dec 2026)
- The user: "Is it possible to make it anchored to the top left of where Blizzard's quest log is top left?", then, of the picture beside
  today's (the middle of the screen, over your character and the chat): "yes, go off and build a".
- Built: never moved, its top-left is 16 from the left and 116 under the top, in the game's units, as the game's panel manager puts its
  map; less far down on a low screen, by the game's own rule (`L.first`, `Logic.FirstTop`). A saved place stays as it is.
- In game 27 Dec: no saved place, the window opened at 16, 116; the game's own map, as its panel manager left it: 16, 116. Not seen: a low screen.
