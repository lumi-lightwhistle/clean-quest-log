-- Clean Quest Log: pane widths and window height: L.SetWidths / L.SetHeight re-derive every Core/Layout.lua box that
-- follows them (Map mode's lay-out, Core/Layout/MapMode.lua, uses both); L.PlateCoords.
local _, ns = ...
local L = ns.Layout

----------------------------------------
-- Pane widths: L.SetWidths re-derives every box that follows the list's, the page's or the chain pane's width
----------------------------------------
-- Core/Layout.lua's boxes are the mock's, at its widths (MOCK, the tests' geometry). DEFAULT: list 287.6, page 327.8
-- (text 283.7), chain 290.2; 632.7 wide shut, 926.3 open.
L.MOCK_WIDTHS = { list = 394.035, page = 424.665, chain = 254.6 }
L.DEFAULT_WIDTHS = { list = 287.6, page = 327.8, chain = 290.2 }
-- add = { [box key] = { [field] = delta } }: each field's current value, { [box key] = { [field] = value } }.
local function takeBase(add)
	local b = {}
	for key, fields in pairs(add) do
		b[key] = {}
		for k in pairs(fields) do
			b[key][k] = L[key][k]
		end
	end
	return b
end

-- L[key][field] = base value + delta for every field in add.
local function applyDeltas(b, add)
	for key, fields in pairs(add) do
		for k, d in pairs(fields) do
			L[key][k] = b[key][k] + d
		end
	end
end

-- Each box's mock value, kept the first time L.SetWidths runs, so every call starts from the mock's.
local base

-- The page's buttons: 124 wide, 6 apart, centred; narrower when the page has no room (2.6 in each side, 16 spare).
function L.PlaceButtons()
	local gap, P = 6, L.page
	local bw = math.min(124, (P.w - 2 * 2.6 - 2 * gap - 16) / 3)
	local x0 = P.x + P.w / 2 - (3 * bw + 2 * gap) / 2
	for i, key in ipairs({ "abandon", "track", "share" }) do
		local b = L.buttons[key]
		b.x, b.w = x0 + (i - 1) * (bw + gap), bw
	end
end

-- Sets the three pane widths (units). The list's change moves everything right of C1; the list's and page's also move
-- the page's edge, C2, the chain pane, close box and cog and widen the window, stone, footer, XP bar and toast (title
-- knots and popup by half: centred); the chain's widens the pane and window. trim (units, default 0): the window, C2
-- and all that follows the window's right edge come that much further in than the page's edge does (Map mode: the
-- mock's 1.7 kept for C2's seam, which Map mode has none of). Nothing is placed here.
function L.SetWidths(list, page, chain, trim)
	local M = L.MOCK_WIDTHS
	local dl, dp, dc = list - M.list, page - M.page, chain - M.chain
	local ds = dl + dp
	local dw = ds - (trim or 0)
	local add = {
		win = { w = dw }, fbg = { w = dw }, foot = { w = dw }, toast = { w = dw }, pop = { x = dw / 2 },
		knots = { x1 = dw / 2, x2 = dw / 2 }, close = { x = dw }, cog = { x = dw }, lock = { x = dw }, top = { w = dw }, bot = { w = dw },
		sec = { c1 = dl, xr = ds, c2 = dw }, list = { w = dl }, ls = { w = dl }, row = { wScroll = dl },
		listHead = { w = dl }, pageHead = { x = dl, w = dp }, page = { x = dl, w = dp },
		ps = { x = dl, w = dp, contentW = dp }, strip = { x = dl, w = dp },
		wing = { x = dw, w = dc }, tray = { x = dw, w = dc },
	}
	if not base then
		base = takeBase(add)
		base.xpf = { bw = L.xpf.fill.bw, crest = L.xpf.crest.x }
	end
	applyDeltas(base, add)
	L.xpf.fill.bw = base.xpf.bw + dw
	L.xpf.crest.x = base.xpf.crest + dw
	L.PlaceButtons()
	L.widths = { list = list, page = page, chain = chain }
end

----------------------------------------
-- The window's height: L.SetHeight grows the panes and moves everything under them
----------------------------------------
-- Text keeps its size. Height fields (y / h) never
-- meet width fields (x / w), so the two calls stack in either order.
L.MOCK_HEIGHT = 554.4
L.DEFAULT_HEIGHT = 554.4

-- Each box's mock value, kept the first time L.SetHeight runs.
local baseH

-- Sets the window's height (units): the window, stone, panes, scroll areas and chain pane grow; the panes' foot,
-- footer, strip, buttons, XP bar and the panel's resting top move down; what hangs from the top stays.
function L.SetHeight(h)
	local dh = h - L.MOCK_HEIGHT
	local add = {
		win = { h = dh }, fbg = { h = dh }, list = { h = dh }, ls = { h = dh }, page = { h = dh }, ps = { h = dh },
		wing = { h = dh }, sec = { bot = dh, foot = dh, b0 = dh }, bot = { y = dh }, strip = { y = dh },
		buttons = { y = dh }, foot = { y = dh }, tray = { y = dh },
	}
	local X = L.xpf
	if not baseH then
		baseH = takeBase(add)
		baseH.xpf = { well = X.well.y, fill = X.fill.y, crest = X.crest.y }
	end
	applyDeltas(baseH, add)
	X.well.y, X.fill.y, X.crest.y = baseH.xpf.well + dh, baseH.xpf.fill + dh, baseH.xpf.crest + dh
	L.height = h
end

-- Sets both headers' height (units: fill and foot line), the list's header and Map mode's band over the map alike
-- (L.mm.head, level across C1): the fill under the line, items on its middle, the chosen tab's underline as far under
-- the fill as before; the crumbs (L.mm.crumb) no larger than the fill; and Map mode's window (L.mm.height) as high as
-- the lifted headers, the map and the footer under the panes. Core/Layout/MapMode.lua calls it once, as it loads.
function L.SetHeadHeight(h)
	local H, M = L.head, L.mm
	local under = H.under.y - H.cap
	H.cap = h - H.line
	H.mid = H.cap / 2
	H.under.y = H.cap + under
	local R = M.crumb
	R.scale = math.min(R.scale, H.cap / R.bar)
	M.height = (L.sec.top - M.lift) + h + M.map.h + (L.MOCK_HEIGHT - L.sec.bot)
end

-- The frame plate cropped at its own scale from its top-left for a w x h section; a larger section scales the whole
-- texture up evenly.
function L.PlateCoords(w, h)
	local P = L.plate
	local s = math.min(1, P.w / w, P.h / h)
	return 0, w * s / P.w, 0, h * s / P.h
end
