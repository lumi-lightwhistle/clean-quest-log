-- Clean Quest Log: Map mode's boxes in layout units, and L.SetMode, which turns the window's boxes between Lumi's mode
-- (today's three panes) and Map mode (Blizzard's map beside a 330 panel: the list over the page, a grip between).
-- Part of ns.Layout (Core/Layout.lua). The playground: CQL-session-prompts/29-map-mode/site/mm.js (geo, panelHTML).
local _, ns = ...

local L = ns.Layout

----------------------------------------
-- Map mode: the boxes
----------------------------------------
-- The map is Blizzard's (701 x 467.33, its art's 3:2) flush with the window's frame on one side, the panel 330 on the
-- other, C1's seam between them. The window keeps Lumi's default height (558): the map's foot is the panes' foot
-- (sec.bot), and the band over it, from sec.top, holds the breadcrumbs (World, continent, zone). `crumb`: the
-- crumbs' left inset (`ring`: past the book's ring when the map is on the left), Blizzard's nav bar `bar` high and at
-- most `maxW` wide, `padR` free at the right. `grip`: the gold seam between the list and the page (`h`, its hit `hit`
-- high, pill `pill`); the list keeps at least `minList`, the page `minPage`; `split`: the list's share of the room
-- (the mock's 0.4). `fit`: zooming to a quest's place (the mock's viewFor): `margin` kept round its spawns, at most
-- `max`, a single point `one`. `max`: the maximise button (Blizzard's 21-unit red button, as the close box), `gap` left of the mode button
-- (Layout `modeBtn`).
L.mm = {
	map = { w = 701, h = 467.33 },
	panel = 330,
	height = 558,
	crumb = { ring = 56, pad = 6.67, padR = 8, bar = 34, font = 12, sep = 8 },
	grip = { h = 3.4, hit = 10, pill = { w = 30, h = 8 }, minList = 90, minPage = 150, split = 0.4 },
	fit = { margin = 46, max = 2.1, one = 1.6 },
	max = { w = 21, h = 21, gap = 2.67 },
}

-- A saved split: a number from 0.1 to 0.9, else nil.
function L.ValidSplit(v)
	if type(v) ~= "number" or v ~= v or v < 0.1 or v > 0.9 then
		return nil
	end
	return v
end

----------------------------------------
-- Map mode: where things go
----------------------------------------
-- The boxes Map mode rewrites: kept from Lumi's mode the first time, put back when it returns.
local OWN = { "list", "ls", "row", "listHead", "page", "ps", "pageHead", "strip" }
local lumi

local function copy(t)
	local c = {}
	for k, v in pairs(t) do
		c[k] = type(v) == "table" and copy(v) or v
	end
	return c
end

-- The list's height for a split: its share of the room under the panel's header, kept inside the limits.
function L.SplitHeight(split, room)
	local G = L.mm.grip
	local h = math.floor(room * (L.ValidSplit(split) or G.split) + 0.5)
	return math.max(G.minList, math.min(room - G.minPage, h))
end

-- The panel's room for the list and the page: under the header to the strip's seam, less the grip.
function L.SplitRoom()
	local H = L.head
	local top = H.y + H.cap + H.line
	return (L.strip.y - L.sec.seam) - top - L.mm.grip.h
end

-- Map mode's own places on the boxes SetWidths and SetHeight have made: the map, its band, the panel's list and page.
local function placePanel(side, split)
	local S, H, M = L.sec, L.head, L.mm
	local left = side == "left"
	local panelX = left and S.xl or (S.c1 + S.seam / 2)
	local mapX = left and (S.c1 + S.seam / 2) or S.xl
	local top = H.y + H.cap + H.line
	local lh = L.SplitHeight(split, L.SplitRoom())
	local gripY = top + lh
	local pageY = gripY + M.grip.h
	local pageH = (L.strip.y - S.seam) - pageY
	local pw = M.panel
	L.list.x, L.list.y, L.list.w, L.list.h = panelX, top, pw, lh
	L.ls.x, L.ls.y, L.ls.w, L.ls.h = panelX, top + 4, pw - 2, lh - 8 -- Lumi's inset 4 / 2 / 4 / 0
	L.row.wScroll = L.ls.w - L.thumb.w
	L.listHead.x, L.listHead.w = panelX, pw
	-- the glass: after the ring when the panel is under it, else a pad in (Lumi: tabX - x = 56)
	L.listHead.tabX = panelX + (left and (lumi.listHead.tabX - lumi.listHead.x) or H.pad)
	L.page.x, L.page.y, L.page.w, L.page.h = panelX, pageY, pw, pageH
	L.ps.x, L.ps.y, L.ps.w, L.ps.h = panelX, pageY, pw - 2, pageH - 8
	L.ps.contentW = L.ps.w - L.ps.padL - L.ps.padR - L.thumb.w
	L.pageHead.x, L.pageHead.w = panelX, pw
	L.strip.x, L.strip.w = panelX, pw
	L.PlaceButtons()
	local mapY = S.bot - M.map.h
	L.mmBox = {
		side = left and "left" or "right",
		map = { x = mapX, y = mapY, w = M.map.w, h = M.map.h },
		band = { x = mapX, y = S.top, w = M.map.w, h = mapY - S.top },
		grip = { x = panelX, y = gripY, w = pw, h = M.grip.h },
		panelX = panelX, room = L.SplitRoom(), list = lh,
	}
end

-- Turns the boxes to a mode. "map": the map in the list's slot and the panel in the page's (L.SetWidths), Lumi's
-- default height, then the panel stacked (side "right": the map on the left, Blizzard's; "left": mirrored). "lumi":
-- the boxes Map mode rewrote put back, then the saved widths { list, page, chain } and height.
function L.SetMode(mode, opts)
	opts = opts or {}
	if mode == "map" then
		if not lumi then
			lumi = {}
			for _, key in ipairs(OWN) do
				lumi[key] = copy(L[key])
			end
		end
		local left = opts.side == "left"
		local chain = (L.widths and L.widths.chain) or L.DEFAULT_WIDTHS.chain
		L.SetWidths(left and L.mm.panel or L.mm.map.w, left and L.mm.map.w or L.mm.panel, chain)
		L.SetHeight(L.mm.height)
		placePanel(opts.side, opts.split)
		L.mode = "map"
		return
	end
	if lumi then
		for _, key in ipairs(OWN) do
			L[key] = copy(lumi[key])
		end
	end
	local w = opts.widths or L.DEFAULT_WIDTHS
	L.SetWidths(w.list, w.page, w.chain)
	L.SetHeight(opts.height or L.DEFAULT_HEIGHT)
	L.mmBox = nil
	L.mode = "lumi"
end

-- Re-places the panel for a new split in Map mode (the grip's drag); returns the list's height.
function L.SetSplit(split)
	if L.mode ~= "map" then
		return nil
	end
	placePanel(L.mmBox.side, split)
	return L.mmBox.list
end
