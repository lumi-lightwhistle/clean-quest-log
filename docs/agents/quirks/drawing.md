# Quirks: drawing (frames and levels, pictures, text, motion, menus)

What this client does that you wouldn't guess, seen in game or read in its code. Add facts here, each with its day; the other
topics are beside this file.

## Frames and levels
- `tests\wow.lua` does not render: look in game. `ns.ApplyLevels` gives every child frame its parent's level + 1
  (`ns.SetTreeLevel`), so **sibling frames tie** and an opaque texture on one can cover the other; a clipping frame draws
  whole at its own level. Put content frames *under* the frame that holds the art (as `F.listArea` sits under
  `F.listHolder`). The select suite has a draw-order test, `chainrows` the drawer rows'; add one for a new pane.
- A child frame never draws (or takes the mouse) above its window's strata, whatever its own strata says: what must go
  over Blizzard's map (HIGH) is parented to UIParent and laid over the window (`F.mmOver`, `UI/Drawer/Pane/MapChain.lua`).
- Toplevel frames of one strata draw in raise order (`GetRaisedFrameLevel`), not by frame level (14 Dec; `ns.Stack`
  in `Window.lua`).
- A frame 0 high has no rect, and nor has anything anchored to it: nothing under it draws. Use a sliver (0.01).
- `GetPoint` offsets come back as floats near the value set: `SetPoint(..., -4000, 0)` reads back -4000.0002, so
  compare with a tolerance.
- `DialogBorderDarkTemplate` uses its parent's level: `IsUsingParentLevel()` is true and `SetFrameLevel` does
  nothing on it. Use it only as the art child of a frame that takes the level.
- k = 1 (the mock's art fits the game's at scale 1.00); `topDrop = 3.9` (NineSlice top corners moved down).

## Showing and hiding
- **An OnShow or OnHide that another one sets off runs only when that one, and all it had set off, is over.** Read in the game's own
  code, 24 Dec ("OnShow can be deferred", `HelpTip.lua`; "because OnHide is not synchronous", `Blizzard_Tutorials_RPE.lua`), and seen
  16 Dec: the map, opened from our window's OnShow, had its own after our open was done. So after a `Show()` or `Hide()` never count on
  another frame's handler having run. What goes with a hide is done by the function that hides, harmless twice; the OnHide is for the
  other ways to be hidden. A handler reads what is so now (`IsShown`, `IsVisible`), not what its name says. Ours must be right in both
  orders: `tests\wow.lua` runs them late, with `WOW.nested = "at once"` inside the call.
- In its OnHide a frame that was hidden itself says `IsShown()` false; one that went with its parent, as all do with Alt+Z or a
  cinematic, says true (24 Dec; `App/Keys.lua`). The game then shuts every window (Alt+Z calls `CloseAllWindows` itself,
  `Blizzard_Game/Shared/Game.lua` does at "UI.TopLevelParentShown", 25 Dec): the log's OnHide shuts it for good too (`App/Lifecycle.lua`).
- A button disabled under the pointer hears no OnLeave: put its light out by hand (`b.Rest`, `Core/Press.lua`; 24 Dec).

## Pictures
- Blizzard's frame art is in CASC, not loose files: use its atlases (probe first); ship none (14 Dec). Ask for an atlas by its plain
  name: the game picks the size itself, and says no to the name with `-2x` (its `Constants.lua`; 24 Dec).
- Close button: `RedButton-Exit`, `-exit-pressed`, `-Highlight`, `-Exit-Disabled` atlases exist; the
  `UI-Panel-MinimizeButton-*` don't.
- `SearchBoxTemplate` art overhangs its frame (3.2 left, ends 2.1 short right); the template title was re-centred.
- `SetAtlas` keeps an earlier `SetTexCoord`: reset it first (23 Dec).
- `FontString:SetTextColor` undoes `SetAlpha`; a texture's `SetAlpha` replaces `SetVertexColor`'s alpha (22 Dec)
  and does nothing on a gradient (24 Dec).
- `Frame:SetAlphaGradient`: none inside another (not drawn at first); a clip inside it isn't faded
  (24 Dec). Never `SetIsFrameBuffer`: it left false colours all over.
- Short slanted `CreateLine` lines draw as specks or not at all: use Textures (`Logic.Stripe`, in git history).
- Non-power-of-two pictures draw (TGA, 13 Dec; BLP, packed ones too, 25 Dec); REPEAT-wrapped ones stay power of two.
- A BLP of 256 colours names format 8 in its header, see-through or not; with 0 it draws bright green, as a missing picture does (25 Dec).
- A clear `SetCursor` texture shows as a black box; `UI_RESIZE_CURSOR` has no left-right twin; Edit Mode never
  changes the cursor (13 Dec).

## Text
- **Font metrics** (fractions of the font size; measured 9 Dec 2026 at p = 1.8): Friz ink top 0.125, cap height
  0.68; Morpheus ink top 0.065, cap height 0.747 (a flat "B" at size 40.15: 54 px high, its top 4.7 px below the
  string's top).
- Text snaps to whole screen pixels, textures don't: move text and its icons by whole pixels (`ns.Pixel`) (15 Dec).
- No letter spacing in FontStrings, no italic Friz, no "→" in the fonts (a box) (12-13 Dec).
- `FontString:SetRotation` turns text about its **top-left corner**; rotation animations on font strings don't draw.

## Motion
- A Scale animation shrinks only the animated frame's own textures, never its child frames, clipped or not (Swap's
  page squeeze at 0.9, 15 Dec: the text, the pinned medallions and Blizzard's pinned rewards block all kept size and
  place). On a frame that clips, it hides the icons inside while it plays. Text scaled any other way steps and wobbles
  (it is redrawn at whole pixel sizes), so presses keep the text still: squeeze art, darken, sink 1 unit.
- A Translation animation on a frame that clips does nothing; a frame shown while its parent's Scale plays draws as a
  small square: show it first (15 Dec; `SwapPress.lua`).
- No `TextureCoordTranslation` animation.
- No reduce-motion CVar; Blizzard's log swaps list and quest at once and plays sound 856 on a row and on Back
  (15 Dec).

## Menus
- `MenuUtil.CreateContextMenu(owner, generator)` exists and opens at the cursor; `root:CreateTitle`,
  `CreateCheckbox(text, isSelected, setSelected)`, `CreateDivider`, `CreateButton` work; returning
  `MenuResponse.Refresh` from a handler keeps the menu open and redraws the ticks.
