-- Clean Quest Log: the corner grip. While the lock is open (UI/Frame/Resize.lua), Blizzard's chat size grabber sits in
-- the window's bottom-right corner (over the XP crest while the map is shut). Dragging it sizes the last pane as the
-- right edge does and the window's height (L.SetHeight; text keeps its size), top-left kept. The height steps in whole
-- units, snaps within Layout resize.snap to the default, stays inside L.HEIGHT_LIMITS; double click: defaults.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local C = ns.C

local U = ns.U

local GRABBER = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"

local kit -- Resize.lua's shared pieces, handed to ns.BuildCorner
local grip -- the corner's drag (kit.gripKit)

----------------------------------------
-- The height a drag asks for
----------------------------------------
-- h0: the height when the drag began; d: the pointer's move down in window units.
function ns.DragHeight(h0, d)
	local v = math.floor(h0 + d + 0.5)
	if math.abs(v - L.DEFAULT_HEIGHT) <= L.resize.snap then
		v = L.DEFAULT_HEIGHT
	end
	local lim = L.HEIGHT_LIMITS
	return math.max(lim[1], math.min(lim[2], v))
end

----------------------------------------
-- The height's readout
----------------------------------------
function ns.PlaceHeightDim()
	local D = F.resizeDims
	local d = D and D.height
	if not d then
		return
	end
	local f, Z, K = ns.frame, L.resize.dim, L.resize.corner
	local right = ns.IsWide() and (L.wing.x + L.wing.w) or L.sec.xr
	local x = right - K.inset
	local y0, y1 = L.sec.top + Z.inset, L.sec.bot - Z.inset
	ns.Place(d.line, f, x - Z.line / 2, y0, Z.line, y1 - y0)
	ns.Place(d.l, f, x - Z.tick / 2, y0, Z.tick, Z.line)
	ns.Place(d.r, f, x - Z.tick / 2, y1 - Z.line, Z.tick, Z.line)
	kit.placeTag(d, f, math.floor(L.win.h + 0.5), (y0 + y1) / 2 - Z.h / 2, x, 0)
end

----------------------------------------
-- The grip
----------------------------------------
local function cursor()
	local x, y = GetCursorPosition()
	local s = ns.frame:GetEffectiveScale() * L.k
	return x / s, y / s
end

local function lit(g, on)
	g.glow:SetShown(on and true or false)
end

local function show(on)
	ns.ShowResizeDims(on, true)
end

-- The grip's drag, for kit.gripKit: the last pane's width and the height.
local spec = {
	lit = lit,
	show = show,
	reset = function()
		L.SetWidths(L.DEFAULT_WIDTHS.list, L.DEFAULT_WIDTHS.page, L.DEFAULT_WIDTHS.chain)
		ns.ApplyHeight(L.DEFAULT_HEIGHT)
		ns.SaveWidths(nil)
		ns.SaveHeight(nil)
	end,
	begin = function()
		local x, y = cursor()
		local w = { list = L.list.w, page = L.page.w, chain = L.wing.w }
		return { x0 = x, y0 = y, w0 = w, cur = w, h0 = L.win.h, h = L.win.h }
	end,
	step = function(drag)
		local x, y = cursor()
		local w = ns.DragWidths("edge", drag.w0, x - drag.x0, ns.IsWide())
		local h = ns.DragHeight(drag.h0, drag.y0 - y)
		if kit.moved(w, drag.cur) or math.abs(h - drag.h) > 0.001 then
			drag.cur, drag.h = w, h
			L.SetWidths(w.list, w.page, w.chain)
			ns.ApplyHeight(h)
		end
	end,
	save = function(drag)
		ns.SaveWidths(drag.cur)
		ns.SaveHeight(drag.h)
	end,
}

-- Ends a drag in progress (the lock shutting).
function ns.StopCorner()
	local g = F.resize and F.resize.corner
	if g then
		grip.stop(g)
		lit(g, false)
	end
end

-- The grip: its art's right side and foot Layout resize.corner.out past the window's corner (negative: inside), with
-- the hit square around it.
function ns.PlaceCorner()
	local g = F.resize and F.resize.corner
	if not g then
		return
	end
	local K = L.resize.corner
	local right = ns.IsWide() and L.wide.w or L.win.w
	local x1, y1 = right + K.out, L.win.h + K.out
	local pad = (K.hit - K.size) / 2
	ns.Place(g, ns.frame, x1 - K.size - pad, y1 - K.size - pad, K.hit, K.hit)
	local r = L.resize.dim.rim
	ns.Place(g.rim, g, -r, -r, K.hit + 2 * r, K.hit + 2 * r)
	ns.Place(g.back, g, 0, 0, K.hit, K.hit)
	ns.Place(g.mark, g, pad, pad, K.size, K.size)
	ns.Place(g.glow, g, pad, pad, K.size, K.size)
end

-- k: Resize.lua's gripKit, moved, dimParts and placeTag.
function ns.BuildCorner(k)
	kit = k
	grip = kit.gripKit(spec)
	local R = F.resize
	local g = CreateFrame("Frame", nil, R)
	R.corner = g
	g:EnableMouse(true)
	local B, Z = C.editBlue, L.resize.dim
	-- A badge for the readout's tags: dark ink on a thin blue rim, readable on the crest, the gold or a pane.
	local rim = g:CreateTexture(nil, "BACKGROUND")
	rim:SetColorTexture(B[1], B[2], B[3], Z.gold)
	g.rim = rim
	local back = g:CreateTexture(nil, "BORDER")
	back:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], Z.back)
	g.back = back
	local mark = g:CreateTexture(nil, "ARTWORK")
	mark:SetTexture(GRABBER .. "Highlight")
	mark:SetVertexColor(B[1], B[2], B[3])
	g.mark = mark
	local glow = g:CreateTexture(nil, "OVERLAY")
	glow:SetTexture(GRABBER .. "Highlight")
	glow:SetVertexColor(B[1], B[2], B[3])
	glow:SetBlendMode("ADD")
	glow:Hide()
	g.glow = glow
	grip.hook(g)
	F.resizeDims.height = kit.dimParts(F.resizeDims) -- the height's readout parts
	ns.PlaceCorner()
end
