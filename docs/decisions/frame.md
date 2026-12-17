# Decisions: the window

The window as a whole, word for word: its frame, seams and layering, the drop shadow, the lock, the list / page grip,
and Swap's right-click Back.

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
  ring, cog / lock / maximise and toast at L+26 (the ring's corner metal +27). The footer seam and the bar run
  `xpf.tuck` (3) under the border each side, as Blizzard sets its bars into frames (border over the fill); the bar's
  maths keeps the visible span. Fixes the seam's 3 px gap on the right (it ended at sec.xr, the bar at c2). Replaces
  F6 point 4 (the bar's top over the frame art), which only served the crest, now gone.

## The list / page grip's drag (14 Dec 2026)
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

## The list's rows, the breadcrumbs and the header's edges (14 Dec 2026)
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
  Chain tab back to Quest. Esc isn't Back: it closes the window and, reopened, the page and drawer are as left.
- Widens the bullet above: every child of ours on the quest's side that takes the mouse passes a right-click to Back
  (the turn-in and chain lines, rewards, Abandon / Track / Share, the page's scroll grip, the Quest | Chain tabs);
  none has a right-click of its own. Let go anywhere on the quest's side counts. Not: the docked map (Blizzard's zoom
  out), Spoken's play button (another add-on's), the chain panel (nothing, as before). A red button shows no press
  for the right button unless it clicks with it (Back).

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
