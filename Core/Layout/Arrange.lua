-- Clean Quest Log: where every part of the window lies. L.Arrange puts each one's place, x and y from the window's top-left, y down, beside
-- the sizes it is given (Core/Layout.lua, Core/Layout/MapMode.lua), from those sizes and the player's picks alone, all of them each time.
-- A new part with a place of its own gets it here.
local _, ns = ...
local L = ns.Layout

-- The map's side of the window: the map, the band over it, the quest list's hide arrow; the panel's `side`, and whether the list is `hidden`.
L.mmBox = { map = {}, band = {}, hide = {} }

local function put(box, x, y, w, h)
	box.x, box.y, box.w, box.h = x, y, w, h
end

----------------------------------------
-- The title bar's buttons, from the right: close, maximise, lock, cog; other add-ons' (MapTray.lua)
----------------------------------------
local function placeTitle()
	local x = L.win.w - L.close.r
	for _, b in ipairs({ L.close, L.mm.max, L.lock, L.cog }) do
		b.x = x - b.w
		x = b.x - L.mm.max.gap
	end
	local G = L.mm.guests
	G.line.x = L.cog.x - G.line.gap
	G.x, G.y = G.line.x - G.line.gap + G.line.w - G.w, L.cog.y
end

----------------------------------------
-- The panel, from x: its header, the list, or in its place the quest's page and under that its buttons
----------------------------------------
-- ring: the book's ring lies over the header's start.
local function placePanel(x, top, ring)
	local w, h = L.mm.panel, L.mm.map.h
	local LH, S, B = L.listHead, L.strip, L.buttons
	LH.x, LH.w, LH.tabX = x, w, x + (ring and LH.ring or L.head.pad)
	put(L.list, x, top, w, h)
	put(L.ls, x, top, w, h - L.ls.foot)
	L.row.wScroll = w - L.thumb.w
	put(S, x, top + h - S.h, w, S.h)
	put(L.page, x, top, w, h - S.h)
	put(L.ps, x, top, w - L.ps.r, L.page.h - L.ps.foot)
	L.ps.contentW = L.ps.w - L.ps.padL - L.ps.padR
	for i, b in ipairs({ B.abandon, B.track, B.share }) do
		put(b, x + (i - 1) * w / 3, S.y, w / 3, S.h)
	end
	put(B.stepBack, x, S.y, w, S.h)
end

----------------------------------------
-- The map, from x: the band over it, the hide arrow in its foot corner by the panel, the quest chain's panel over it
----------------------------------------
-- right: the panel is on its right; far: the chain is at the map's other edge. As high as the map, until it is drawn (ns.PlaceMapChain).
local function placeMap(x, top, right, far)
	local B, H, A, W, w, h = L.mmBox, L.head, L.mm.hide, L.wing, L.mm.map.w, L.mm.map.h
	put(B.map, x, top, w, h)
	put(B.band, x, H.y, w, H.cap + H.line)
	put(B.hide, (right and x + w - A.x or x + A.x) - A.size / 2, top + h - A.y - A.size / 2, A.size, A.size)
	W.right = right ~= far
	put(W, W.right and x + w - L.mm.chain.w or x, top, L.mm.chain.w, h)
end

----------------------------------------
-- All of it
----------------------------------------
-- o: side ("right" or "left": the panel's, the map at the other), chain ("near" the panel or "far"), hidden (the quest list: the window is
-- the map's own width, the panel's boxes kept past its edge or under the map, for its return), xp (the XP bar shown: L.foot.on, which all its
-- parts go by; without it the window closes up under the panes).
function L.Arrange(o)
	local S, H, W, map, right = L.sec, L.head, L.win, L.mm.map, o.side ~= "left"
	-- across: the frame, the map and the panel with a seam between them, the frame
	local full = map.w + S.seam + L.mm.panel
	local w = o.hidden and map.w or full
	S.xr = S.xl + w
	W.w = S.xr + S.xl
	local mapX, panelX = S.xl, S.xl + map.w + S.seam
	if not right then
		mapX, panelX = S.xr - map.w, S.xl
	end
	S.c1 = (right and panelX or mapX) - S.seam / 2
	-- down: the headers' row, the panes, a seam, the XP bar, the frame's foot
	local top = H.y + H.cap + H.line
	S.bot = top + map.h
	put(L.foot, S.xl, S.bot + S.seam, w, L.foot.h)
	L.foot.on = o.xp and true or false
	W.h = (L.foot.on and L.foot.y + L.foot.h or S.bot) + W.foot
	L.xpf.step = full / L.xpf.segs
	placeTitle()
	placePanel(panelX, top, not right)
	placeMap(mapX, top, right, o.chain == "far")
	L.mmBox.side, L.mmBox.hidden = right and "right" or "left", o.hidden and true or false
end
