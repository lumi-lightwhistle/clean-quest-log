-- Clean Quest Log: the pane widths (the pane-size round, 13 Dec 2026; ..\CQL-session-prompts\23-pane-sizes\
-- BUILD-PLAN.md): L.SetWidths re-derives every Core/Layout.lua box that follows the list's, the page's or the chain
-- pane's width; the default widths, their limits and the check of a saved set. L.SetHeight (M4) does the same for
-- the window's height; L.PlateCoords crops the frame plate for any section.
local _, ns = ...
local L = ns.Layout

------------------------------------------------------------------------------------------------------------------------
-- Pane widths: L.SetWidths re-derives every box that follows the list's, the page's or the chain pane's width
------------------------------------------------------------------------------------------------------------------------
-- Core/Layout.lua's boxes are the mock's, at its widths (MOCK, the tests' geometry). The pane-size round (13 Dec
-- 2026, the user's pick) narrowed the window: list 290 / page 330 / chain 290 in the playground, window 926 wide (633
-- with the map shut). The playground drew today's panes 2.4 wider than these boxes (its frame's inner edge is the
-- mock's), so the same window here is DEFAULT: list 287.6, page 327.8 (its text 283.7), chain 290.2; 632.7 wide
-- shut, 926.3 open.
L.MOCK_WIDTHS = { list = 394.035, page = 424.665, chain = 254.6 }
L.MOCK_WIN = { w = 836, dx = 258 } -- the mock's window, shut, and how much wider open (Core/ThemeGeom.lua's two sets)
L.DEFAULT_WIDTHS = { list = 287.6, page = 327.8, chain = 290.2 }
-- The widths as the user knows them (the playground's numbers, 290 / 330 / 290 at DEFAULT): what the drag readout
-- shows, and the whole numbers a drag steps in.
L.SHOWN_WIDTHS = { list = 290, page = 330, chain = 290 }

function L.Shown(key, w)
	return math.floor(w + L.SHOWN_WIDTHS[key] - L.DEFAULT_WIDTHS[key] + 0.5)
end

function L.FromShown(key, n)
	return n - L.SHOWN_WIDTHS[key] + L.DEFAULT_WIDTHS[key]
end

-- Each pane's narrowest and widest (the playground's limits); the window is never wider than the mock's 1094.
L.WIDTH_LIMITS = { list = { 250, 470 }, page = { 300, 620 }, chain = { 230, 360 } }

-- A saved { list, page, chain }: kept when each is a number inside its limits and the open window is no wider than
-- the mock's (1094), else nil.
function L.ValidWidths(w)
	if type(w) ~= "table" then
		return nil
	end
	local sum = 0
	for key, lim in pairs(L.WIDTH_LIMITS) do
		local v = w[key]
		if type(v) ~= "number" or v < lim[1] or v > lim[2] then
			return nil
		end
		sum = sum + v
	end
	if sum > L.MOCK_WIDTHS.list + L.MOCK_WIDTHS.page + L.MOCK_WIDTHS.chain + 1e-6 then
		return nil
	end
	return { list = w.list, page = w.page, chain = w.chain }
end

-- Each box's mock value, kept the first time L.SetWidths runs, so every call starts from the mock's.
local base

-- The page's buttons (the playground's pageButtons): Abandon, Track and Share 124 wide, 6 apart, centred on the page,
-- narrower when the page has no room (2.6 in from each side, 16 spare).
local function placeButtons()
	local gap, P = 6, L.page
	local bw = math.min(124, (P.w - 2 * 2.6 - 2 * gap - 16) / 3)
	local x0 = P.x + P.w / 2 - (3 * bw + 2 * gap) / 2
	for i, key in ipairs({ "abandon", "track", "share" }) do
		local b = L.buttons[key]
		b.x, b.w = x0 + (i - 1) * (bw + gap), bw
	end
end

-- Sets the three pane widths (units). The list's change moves everything right of C1; the list's and the page's move
-- the page's right edge, C2, the chain pane, the close box and the cog, and widen the window, its stone, the footer,
-- the XP bar and the toast (the title knots and the popup by half: they are centred); the chain's widens the pane and
-- the wide window. Nothing is placed here: the UI reads these boxes when it builds or places.
function L.SetWidths(list, page, chain)
	local M = L.MOCK_WIDTHS
	local dl, dp, dc = list - M.list, page - M.page, chain - M.chain
	local ds = dl + dp
	local add = {
		win = { w = ds }, fbg = { w = ds }, foot = { w = ds }, toast = { w = ds }, pop = { x = ds / 2 },
		knots = { x1 = ds / 2, x2 = ds / 2 }, close = { x = ds }, cog = { x = ds }, lock = { x = ds }, top = { w = ds }, bot = { w = ds },
		sec = { c1 = dl, xr = ds, c2 = ds }, list = { w = dl }, ls = { w = dl }, row = { wScroll = dl },
		listHead = { w = dl }, pageHead = { x = dl, w = dp }, page = { x = dl, w = dp },
		ps = { x = dl, w = dp, contentW = dp }, strip = { x = dl, w = dp }, wide = { dx = dc, w = ds + dc },
		wing = { x = ds, w = dc }, tray = { x = ds, w = dc }, xpl = { w = ds }, xpb = { w = ds, tick = ds / 10 },
	}
	if not base then
		base = { xpf = { bw = L.xpf.fill.bw, crest = L.xpf.crest.x } }
		for key, fields in pairs(add) do
			base[key] = {}
			for k in pairs(fields) do
				base[key][k] = L[key][k]
			end
		end
	end
	for key, fields in pairs(add) do
		for k, d in pairs(fields) do
			L[key][k] = base[key][k] + d
		end
	end
	L.xpf.fill.bw = base.xpf.bw + ds
	L.xpf.crest.x = base.xpf.crest + ds
	placeButtons()
	L.widths = { list = list, page = page, chain = chain }
end

------------------------------------------------------------------------------------------------------------------------
-- The window's height: L.SetHeight grows the panes and moves everything under them (M4, the corner grip)
------------------------------------------------------------------------------------------------------------------------
-- M4 (13 Dec 2026; ..\CQL-session-prompts\23-pane-sizes\CORNER-PLAN.md): the corner grip sizes the window's height as
-- well as its width. The mock's window is 558 high, the default too; the user's limits 480 to 760 (13 Dec: "480 to
-- 760"). Text keeps its size: a taller window shows more rows. Height fields (y / h) never meet the width fields (x /
-- w), so the two calls stack in either order.
L.MOCK_HEIGHT = 558
L.DEFAULT_HEIGHT = 558
L.HEIGHT_LIMITS = { 480, 760 }

-- A saved height: a number inside the limits, else nil.
function L.ValidHeight(h)
	if type(h) ~= "number" or h ~= h or h < L.HEIGHT_LIMITS[1] or h > L.HEIGHT_LIMITS[2] then
		return nil
	end
	return h
end

-- Each box's mock value, kept the first time L.SetHeight runs.
local baseH

-- Sets the window's height (units). The window, its stone, both panes and their scroll areas and the chain pane grow;
-- the panes' foot, the footer seam and lip, the page's strip and buttons, the footer, the XP bar and the selection
-- panel's resting top move down. Everything hung from the top (the title row, the headers, the map) stays.
function L.SetHeight(h)
	local dh = h - L.MOCK_HEIGHT
	local add = {
		win = { h = dh }, fbg = { h = dh }, list = { h = dh }, ls = { h = dh }, page = { h = dh }, ps = { h = dh },
		wing = { h = dh }, sec = { bot = dh, foot = dh, b0 = dh }, bot = { y = dh }, strip = { y = dh },
		buttons = { y = dh }, foot = { y = dh }, xpl = { y = dh }, xpb = { y = dh }, tray = { y = dh },
	}
	local X = L.xpf
	if not baseH then
		baseH = { xpf = { well = X.well.y, fill = X.fill.y, crest = X.crest.y } }
		for key, fields in pairs(add) do
			baseH[key] = {}
			for k in pairs(fields) do
				baseH[key][k] = L[key][k]
			end
		end
	end
	for key, fields in pairs(add) do
		for k, d in pairs(fields) do
			L[key][k] = baseH[key][k] + d
		end
	end
	X.well.y, X.fill.y, X.crest.y = baseH.xpf.well + dh, baseH.xpf.fill + dh, baseH.xpf.crest + dh
	L.height = h
end

-- The frame plate cropped at its own scale from its top-left, for a section w x h units; a section taller (or wider)
-- than the texture's 1000 x 500 is drawn from the whole texture scaled up evenly, never past its edge.
function L.PlateCoords(w, h)
	local P = L.plate
	local s = math.min(1, P.w / w, P.h / h)
	return 0, w * s / P.w, 0, h * s / P.h
end
