-- Clean Quest Log: the map's side of the window, in layout units: Blizzard's map beside the panel (the list, or the picked quest's page
-- in its place), and what lies over it. Part of ns.Layout (Core/Layout.lua); where each lies: Core/Layout/Arrange.lua.
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- The map, what lies over it, and the parts of the panel that are not the list's nor the page's
----------------------------------------
L.mm = {
	-- Blizzard's windowed canvas, 697 x 465 (its minimizedWidth 702 and minimizedHeight 534 less the insets and title band,
	-- UI/Map/MapDock.lua: the game's own view fits the slot, so docking makes no new zoom levels; the user, 16 Dec 2026), flush with
	-- the window's frame on one side; on the other, across C1's seam, the `panel`. The headers' row runs over both.
	map = { w = 697, h = 465 },
	panel = 330,
	-- Over C1 between the two headers: a groove `gw` wide, a pale `lip` beside it, both fading over `gf` of its height at each end
	join = { gw = 1.11, lip = 0.56, gf = 0.25 },
	-- The breadcrumbs (World, continent, zone) in the band over the map: the left inset of Blizzard's nav bar (`ring`: past the book's
	-- ring, when the map is on the left), `bar` high (its buttons'), clear over our path (L.mm.path); it and the map's filter button at
	-- `scale` (their 12-point text at our small, 10.5: the user's "more compact"): their sizes here are Blizzard's own. filter: `size`
	-- square, `gap` after the bar, its right `r` in from the band's end, its middle on the fill's; its red reset badge (23 square,
	-- centred 5 in and 7 down from its corner) lies over the top wherever it falls (the user, 15 Dec 2026).
	crumb = { ring = 56, pad = 6.67, bar = 30, scale = TY.small / TY.body, filter = { size = 32, gap = 10, r = 5.5 } },
	-- The maximise button, beside the close box and as big; the title bar's buttons stand `gap` apart (14 Dec 2026).
	max = { w = px(30), h = px(30), glyph = px(18), gap = px(6) },
	-- Before the cog, past a thin `line`: the red button for the map buttons of other add-ons, and the tray under it that holds them (UI/Map/
	-- MapTray.lua; the user's picks "D", then "A", 29 Dec 2026): each in a `slot` (a bigger
	-- one: `gap` more than it), at most `row` in a row, `pad` round them all, `down` from the button, its shade `shade` out; before an add-on's own
	-- its name (`text`, `side` clear on both sides, at most `name` wide), a `line` between two add-ons (`lineA`). tip: Blizzard's help tip
	-- under the button, once: its text `x` in and `y` from top and foot, `room` after it for the x, its side `right` of the button's middle.
	guests = { w = px(30), h = px(30), glyph = px(20), line = { w = px(1), h = px(18), gap = px(10) },
		tray = { slot = px(44), gap = px(6), row = 5, pad = px(6), down = px(8), over = 10, shade = px(8), shadeA = 0.6,
			text = 9.5, side = px(10), name = px(220), line = px(1), lineA = 0.5 },
		tip = { x = px(20), y = px(18), room = px(56), right = px(61), close = 18, closeIn = px(10), arrowW = 53, arrowH = 21, overlap = 3,
			drop = 1 } },
	-- The quest chain's panel over the map (UI/Drawer/Pane/MapChain.lua): `edge` a bronze line on the map side and, short of the map's
	-- foot, below; `shadow` (SoftShadow) on the map side and below; flush under the header and on the footer, a `tuck` shade `h` high
	-- fading from `a` (round 2) (the chain panel round, 14 Dec 2026).
	chain = { w = 236, edge = 1.33, shadow = { size = 12, a = 0.6 }, tuck = { h = 6, a = 0.55 } },
	-- The quest's page in place of the list (Blizzard's way, UI/Frame/Swap.lua): the header's row gives way to a red `back` button
	-- where the search glass starts, its words `drop` lower; then the hint (the user, 14 Dec 2026): "or" `gap` after it, Blizzard's
	-- right-button mouse `glyph` square `word` after that. auto: the Auto-open chains tick box (UI/Frame/SwapBar.lua), its label `gap`
	-- after, the pair's right edge on the fold button's. tip: the first-time help under the mouse, Blizzard's HelpTip sizes (`w` wide,
	-- text `text` wide from `textX`, `pad` added to the text's height; its arrow `arrowW` x `arrowH`, `overlap` into the box, `drop`
	-- below the mouse; `inset` from the panel's sides at least; its yellow x `close` square, `closeIn` in).
	swap = { back = { w = 84, h = 17 }, hint = { gap = 6, word = 3, glyph = 16 }, auto = { gap = px(7.4) }, drop = px(2),
		tip = { w = 226, text = 190, textX = 15, pad = 31, arrowW = 53, arrowH = 21, overlap = 3, drop = 1, inset = 3,
		close = 18, closeIn = 2 } },
	-- The quest list's hide arrow (round 40, the user's picks 21 Dec 2026; UI/Frame/Mode.lua) in the map's foot corner by the panel:
	-- Blizzard's spellbook page arrow `size` square (its art fills 70 % of that in game: as big as the red buttons), its middle `x` in
	-- from the map's side and `y` up from its foot; under it, in the corner, Blizzard's map corner shadow (`shadow`: its size where the
	-- client gives none), as their own side-panel toggle has it.
	hide = { size = 30, x = 12.5, y = 12.06, shadow = { w = 43.9, h = 40.6 } },
	-- The map's place while the game's map isn't in it (a fight, shut; UI/Map/MapPlace.lua, the user 21 Dec 2026): the zone's art greyed
	-- to `dim`, the note on a plate of the map's ground at `a`, `padX` / `padY` round its text.
	rest = { dim = 0.4, a = 0.8, padX = 16, padY = 9 },
}

-- The party pill (round 43-party-count, 17 Dec 2026; UI/Frame/PartyPill.lua): Clean Quest Tracker's, as high as the tick box
-- beside it (the user, 23 Dec 2026: "smaller ... to fit the row") and as narrow as it reads (round 49, the user's pick "68"): the
-- air at its `left`, the person (`icon` its art's square, `ink` of it drawn), `gap`, the number's room (`num` of its size, the
-- widest digit's ink), the air at its `right`. off: how far each digit's ink lies off its letter box's middle, of its size (Friz
-- Quadrata): put right, so 1 to 5 stand on one middle; `drop` of its size lower, as letters sit high in their line. Its finish is the
-- tracker's Teal rim (28 Dec 2026): an outline `line` thick, round ends `cap` wide, their outline a disc (Media/PillDisc) with a hole
-- in it, `hole` of its picture (Media/PillHole) wide; the outline's gold at its top `lit` of C.party.
L.party = { h = L.quest.box.w, left = px(7), gap = px(5), right = px(6.4), icon = 10.5, ink = 0.75, font = TY.small, num = 0.6025,
	off = { 0.022, -0.005, 0.008, 0.006, 0 }, drop = 0.035, line = px(1), cap = px(13), hole = 0.75, lit = 0.6 }
