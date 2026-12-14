-- Clean Quest Log: Map mode's boxes in layout units, and L.SetMapLayout, which lays the window's boxes out as Map mode
-- (Blizzard's map beside a 330 panel: the list over the page, a grip between), the window's one layout.
-- Part of ns.Layout (Core/Layout.lua). The playground: CQL-session-prompts/29-map-mode/site/mm.js (geo, panelHTML).
local _, ns = ...

local L = ns.Layout

----------------------------------------
-- Map mode: the boxes
----------------------------------------
-- The map is Blizzard's (701 x 467.33, its art's 3:2) flush with the window's frame on one side, the panel 330 on the
-- other, C1's seam between them. The window is 558 high: the map's foot is the panes' foot (sec.bot), and the band
-- over it, from sec.top, holds the breadcrumbs (World, continent, zone). `crumb`: the crumbs' left inset (`ring`: past
-- the book's ring when the map is on the left), Blizzard's nav bar `bar` high and at most `maxW` wide, `padR` free at
-- the right. `grip`: the gold seam between the list and the page (`h`, its hit `hit` high, pill `pill`, at `rest`
-- alpha until hovered; a second click within `double` s resets it); the list keeps at least `minList`, the page
-- `minPage`; `split`: the list's share of the room (the mock's 0.4). `fit`: zooming to a quest's place (the mock's viewFor): `margin` kept round its spawns, at most
-- `max`, a single point `one`. `max`: the maximise button (Blizzard's 21-unit red button, as the close box), `gap` left
-- of the lock. `chain`: the quest chain over the map (UI/Frame/MapChain.lua): its drawer `w` wide; `tabs`: the page's
-- Quest | Chain strip, `h` high, labels from `x`, `gap` apart, the picked one's rule `rule` thick, `pad` past each
-- label; the map's chain button `btn` square, `in` from the map's corner (`noW`: the "No chain" one's width, its icon
-- `iconX` in, the words `gap` after). `swap`: Swap (Blizzard's way, UI/Frame/Swap.lua): the quest's page in place of the
-- list, the header's row giving way to a red `back` button (the mock's 84 x 17) where the search glass starts.
L.mm = {
	map = { w = 701, h = 467.33 },
	panel = 330,
	height = 558,
	crumb = { ring = 56, pad = 6.67, padR = 8, bar = 34, font = 12, sep = 8 },
	grip = { h = 3.4, hit = 10, pill = { w = 30, h = 8, rest = 0.85 }, minList = 90, minPage = 150, split = 0.4,
		double = 0.3 },
	fit = { margin = 46, max = 2.1, one = 1.6 },
	max = { w = 21, h = 21, gap = 2.67 },
	chain = { w = 236, tabs = { h = 20, x = 12, gap = 12, rule = 1.25, pad = 0 },
		btn = { size = 22, ["in"] = 6, noW = 78, iconX = 5, gap = 4 } },
	swap = { back = { w = 84, h = 17 } },
}

----------------------------------------
-- Map mode's looks (MM3): Blizzard's list, page and rewards block
----------------------------------------
-- The mock's px are units here (its panel is 330). `list` (UI/List/ListBz.lua), rows at L.row.h: a zone `bar`
-- (Options_ListExpand, `h` high, from `x` in, `x` short of the row's end; its caps at the atlases' aspect, `l` and `r`
-- wide), the name `textX` in; a quest's POI `poi` square `poiX` in, the title from `titleX`, the chain icon `chain`
-- square `gap` after it, "(Dungeon)" `tagGap` after, the check `check` square `checkR` from the row's end; goal lines
-- from `titleX`; the selected quest's band `band` in from each end, its edge `edge` thick. `rw` (UI/Page/
-- PageRewardsBz.lua): the "Rewards" `band`, labels (`labT` above, `labB` below, `pad` in), slots `slot` high in two
-- columns `gapX` apart, rows `gapY` apart, the name plate `plateL` after the icon, its text `textL` in; `foot` under the
-- last row; the chain's end row `endT` under a rule `endLine` thick, `endPad` under it; in the page's flow `mt` under
-- the text; pinned only while the page keeps `minPage`, the seam's fade `fade` high.
L.bz = {
	list = { bar = { h = 17, x = 1, l = 7.85, r = 18.31, textX = 7, font = ns.Type.reading }, poi = 17, poiX = 1,
		titleX = 25, chain = 9, gap = 4, tagGap = 3, check = 13, checkR = 4, font = ns.Type.body,
		goalFont = ns.Type.small, band = 1, edge = 1 },
	rw = { band = 22, bandFont = ns.Type.heading, font = ns.Type.small, labT = 6, labB = 4, pad = 8, slot = 19,
		gapX = 4, gapY = 3, plateL = 1, textL = 4, foot = 6, endT = 6, endLine = 1, endPad = 5, mt = 10,
		minPage = 130, fade = 16 },
}

----------------------------------------
-- Map mode's marks (MM4): the game's quest area and our glow on Blizzard's docked map
----------------------------------------
-- `level`: our frame's level on the map canvas when the game's own quest blob pin can't be found (its level in this
-- client, probed 14 Dec: over the art and fog, under every pin). In the canvas's own units (1002 x 668, so they zoom
-- with the art): `glow`, the soft glow's square on each spawn point of the picked and hovered quests, at most `max` a
-- draw.
L.mm.marks = { level = 2007, glow = 60, max = 400 }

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
-- The boxes Map mode rewrites from Core/Layout's own (the mock's), kept the first time.
local OWN = { "list", "ls", "row", "listHead", "page", "ps", "pageHead", "strip" }
local base -- Core/Layout's own boxes for OWN, before the first lay-out (where each part sits inside its box)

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
-- swap (the quest's place, UI/Frame/Swap.lua): nil, the list over the page with the grip between; "list" or "page",
-- the one shown takes the whole box (both boxes the same; the grip's box at its foot, unshown).
local function placePanel(side, split, chainTab, swap)
	local S, H, M = L.sec, L.head, L.mm
	local left = side == "left"
	local panelX = left and S.xl or (S.c1 + S.seam / 2)
	local mapX = left and (S.c1 + S.seam / 2) or S.xl
	local top = H.y + H.cap + H.line
	local lh = swap and (L.SplitRoom() + M.grip.h) or L.SplitHeight(split, L.SplitRoom())
	local gripY = top + lh
	local pageY = swap and top or (gripY + M.grip.h)
	local pageH = (L.strip.y - S.seam) - pageY
	local pw = M.panel
	local tabsH = chainTab and M.chain.tabs.h or 0
	L.list.x, L.list.y, L.list.w, L.list.h = panelX, top, pw, lh
	L.ls.x, L.ls.y, L.ls.w, L.ls.h = panelX, top + 4, pw - 2, lh - 8 -- the mock's inset 4 / 2 / 4 / 0
	L.row.wScroll = L.ls.w - L.thumb.w
	L.listHead.x, L.listHead.w = panelX, pw
	-- the glass: after the ring when the panel is under it, else a pad in (the mock: tabX - x = 56)
	L.listHead.tabX = panelX + (left and (base.listHead.tabX - base.listHead.x) or H.pad)
	L.page.x, L.page.y, L.page.w, L.page.h = panelX, pageY, pw, pageH
	L.ps.x, L.ps.y, L.ps.w, L.ps.h = panelX, pageY + tabsH, pw - 2, pageH - 8 - tabsH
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
		tabs = chainTab and { x = panelX, y = pageY, w = pw, h = tabsH } or nil,
		panelX = panelX, room = L.SplitRoom(), list = lh, chainTab = chainTab, swap = swap,
	}
end

----------------------------------------
-- Map mode: the quest chain's box (UI/Frame/MapChain.lua)
----------------------------------------
-- The chain's box for a place ("near": a drawer at the map's edge by the panel, "far": at its other edge, "tab": the
-- page under its tabs), `h` high at most (a drawer is as tall as its content, never past the map).
function L.MapChainBox(place, h)
	local B = L.mmBox
	if place == "tab" then
		local t = B.tabs
		local y = t.y + t.h
		return { x = t.x, y = y, w = t.w, h = L.page.y + L.page.h - y }
	end
	local m, w = B.map, L.mm.chain.w
	local right = (B.side == "right") == (place ~= "far") -- the drawer on the map's right edge
	return { x = right and (m.x + m.w - w) or m.x, y = m.y, w = w, h = math.min(m.h, h or m.h) }
end

-- Puts the chain pane (Layout wing) and the selection panel (tray) in a box, the panel's foot on its foot (L.TrayFoot).
function L.PlaceMapChain(box)
	L.wing.x, L.wing.y, L.wing.w, L.wing.h = box.x, box.y, box.w, box.h
	L.tray.x, L.tray.w = box.x, box.w
	L.trayFoot = box.y + box.h
end

-- Lays the boxes out as Map mode: the map in the list's slot and the panel in the page's (L.SetWidths), Map mode's
-- height, then the panel stacked (side "right": the map on the left, Blizzard's; "left": mirrored; opts.swap: nil, or
-- "list" / "page" alone in the panel) and the chain's box (opts.chain: "near", "far" or "tab").
function L.SetMapLayout(opts)
	opts = opts or {}
	if not base then
		base = {}
		for _, key in ipairs(OWN) do
			base[key] = copy(L[key])
		end
	end
	local left = opts.side == "left"
	L.SetWidths(left and L.mm.panel or L.mm.map.w, left and L.mm.map.w or L.mm.panel, L.DEFAULT_WIDTHS.chain)
	L.SetHeight(L.mm.height)
	placePanel(opts.side, opts.split, opts.chain == "tab", opts.swap)
	L.mmChain = opts.chain or "near"
	L.PlaceMapChain(L.MapChainBox(L.mmChain))
end

-- Re-places the panel for a new split in Map mode (the grip's drag); returns the list's height.
function L.SetSplit(split)
	if not L.mmBox then
		return nil
	end
	placePanel(L.mmBox.side, split, L.mmBox.chainTab, L.mmBox.swap)
	return L.mmBox.list
end

-- Re-places the panel for Swap's view (nil: split at `split`; "list" or "page"); true when laid out. The chain's box
-- follows at its next draw (ns.PlaceMapChain), as for a split.
function L.SetSwap(view, split)
	local B = L.mmBox
	if not B then
		return false
	end
	placePanel(B.side, split, B.chainTab, view)
	return true
end
