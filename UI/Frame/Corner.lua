-- Clean Quest Log: the corner grip (the pane-size round's M4, 13 Dec 2026; ..\CQL-session-prompts\23-pane-sizes\
-- CORNER-PLAN.md). The user: "a grapple bit on the very bottom right. Corner of the entire thing ... resize almost the
-- whole thing, but within reason, you know, like with like some limits"; asked "scale the whole window, or width and
-- height?", they picked width and height. While the lock is open (UI/Frame/Resize.lua) Blizzard's chat size grabber
-- (its bright Highlight art: the Up art was lost on the gold, seen in game) sits just inside the window's bottom-right
-- corner in Edit Mode's blue, over the XP bar's crest while the map is shut (UI/Frame/Window.lua's levels): dragging it sizes the last pane as the right edge does
-- (the page, or the chain pane while wide) and the window's height (L.SetHeight: the panes show more or fewer rows,
-- text keeps its size), the top-left kept. The height steps in whole units, snaps within Layout resize.snap to the
-- default and stays inside L.HEIGHT_LIMITS; a double click puts the default widths and height back; nothing moves in
-- combat. While it is hovered or held the readout shows the widths and the height.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local C = ns.C

local U = ns.U

local GRABBER = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"

------------------------------------------------------------------------------------------------------------------------
-- The height a drag asks for
------------------------------------------------------------------------------------------------------------------------
-- h0: the height when the drag began; d: the pointer's move down in window units. Whole units, snapped to the default
-- within Layout resize.snap, inside the limits.
function ns.DragHeight(h0, d)
	local v = math.floor(h0 + d + 0.5)
	if math.abs(v - L.DEFAULT_HEIGHT) <= L.resize.snap then
		v = L.DEFAULT_HEIGHT
	end
	local lim = L.HEIGHT_LIMITS
	return math.max(lim[1], math.min(lim[2], v))
end

------------------------------------------------------------------------------------------------------------------------
-- The height's readout: a line down the window beside the last pane's right side, its number in a tag at the middle
------------------------------------------------------------------------------------------------------------------------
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
	d.text:SetText(math.floor(L.win.h + 0.5))
	local tw = d.text:GetStringWidth() / L.k + 2 * Z.padX
	local ty = (y0 + y1) / 2 - Z.h / 2
	ns.Place(d.tag, f, x - tw / 2, ty, tw, Z.h)
	ns.Place(d.rim, f, x - tw / 2 - Z.rim, ty - Z.rim, tw + 2 * Z.rim, Z.h + 2 * Z.rim)
end

-- The readout's parts for the height, in Resize.lua's readout frame (its widths' own look).
local function buildDim()
	local D = F.resizeDims
	local Z, B = L.resize.dim, C.editBlue
	local d = {}
	for _, part in ipairs({ "line", "l", "r" }) do
		d[part] = D:CreateTexture(nil, "ARTWORK")
		d[part]:SetColorTexture(B[1], B[2], B[3], Z.gold)
	end
	d.rim = D:CreateTexture(nil, "ARTWORK", nil, 7)
	d.rim:SetColorTexture(B[1], B[2], B[3], Z.gold)
	d.tag = D:CreateTexture(nil, "OVERLAY")
	d.tag:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], Z.back)
	d.text = ns.Text(D, Z.font, C.white, nil, "OVERLAY")
	d.text:SetDrawLayer("OVERLAY", 1)
	d.text:SetPoint("CENTER", d.tag, "CENTER", 0, 0)
	D.height = d
end

------------------------------------------------------------------------------------------------------------------------
-- The grip
------------------------------------------------------------------------------------------------------------------------
local drag

local function cursor()
	local x, y = GetCursorPosition()
	local s = ns.frame:GetEffectiveScale() * L.k
	return x / s, y / s
end

-- Pins the window by its top-left: the corner grows it right and down.
local function pinTopLeft()
	local f = ns.frame
	local left, top = f:GetLeft(), f:GetTop()
	if left and top then
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	end
end

local function lit(g, on)
	g.glow:SetShown(on and true or false)
end

local function show(on)
	if ns.ShowResizeDims then
		ns.ShowResizeDims(on, true)
	end
end

local function step(g)
	if not drag then
		return
	end
	local x, y = cursor()
	local w = ns.DragWidths("edge", drag.w0, x - drag.x0, ns.IsWide())
	local h = ns.DragHeight(drag.h0, drag.y0 - y)
	local c = drag.cur
	if math.abs(w.list - c.list) + math.abs(w.page - c.page) + math.abs(w.chain - c.chain) > 0.001
		or math.abs(h - drag.h) > 0.001 then
		drag.cur, drag.h = w, h
		L.SetWidths(w.list, w.page, w.chain)
		ns.ApplyHeight(h)
	end
end

local function stop(g)
	if not drag then
		return
	end
	g:SetScript("OnUpdate", nil)
	ns.SaveWidths(drag.cur)
	ns.SaveHeight(drag.h)
	drag = nil
	ns.SaveWindowPoint()
	local over = g:IsMouseOver()
	lit(g, over)
	show(over)
end

local function down(g, button)
	if button ~= "LeftButton" or InCombatLockdown() then
		return
	end
	local now = GetTime()
	if g.last and now - g.last <= L.resize.double then -- a double click: the default widths and height
		g.last = nil
		pinTopLeft()
		L.SetWidths(L.DEFAULT_WIDTHS.list, L.DEFAULT_WIDTHS.page, L.DEFAULT_WIDTHS.chain)
		ns.ApplyHeight(L.DEFAULT_HEIGHT)
		ns.SaveWidths(nil)
		ns.SaveHeight(nil)
		return
	end
	g.last = now
	pinTopLeft()
	local x, y = cursor()
	local w = { list = L.list.w, page = L.page.w, chain = L.wing.w } -- as laid out now
	drag = { x0 = x, y0 = y, w0 = w, cur = w, h0 = L.win.h, h = L.win.h }
	g:SetScript("OnUpdate", step)
end

-- Ends a drag in progress (the lock shutting).
function ns.StopCorner()
	local g = F.resize and F.resize.corner
	if g then
		stop(g)
		lit(g, false)
	end
end

-- The grip in the window's bottom-right corner (the chain pane's while wide), its art's right side and foot Layout
-- resize.corner.out past the corner (negative: inside), the hit square around the art.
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

function ns.BuildCorner()
	local R = F.resize
	local g = CreateFrame("Frame", nil, R)
	R.corner = g
	g:EnableMouse(true)
	local B, Z = C.editBlue, L.resize.dim
	-- A badge as the readout's tags: dark ink on a thin blue rim, so the lines read on the crest, the gold or a pane
	-- (the user, 13 Dec 2026: "Very hard to see ... whenever it's overlaid over the crest").
	local rim = g:CreateTexture(nil, "BACKGROUND")
	rim:SetColorTexture(B[1], B[2], B[3], Z.gold)
	g.rim = rim
	local back = g:CreateTexture(nil, "BORDER")
	back:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], Z.back)
	g.back = back
	local mark = g:CreateTexture(nil, "ARTWORK") -- Blizzard's grabber, in Edit Mode's blue
	mark:SetTexture(GRABBER .. "Highlight")
	mark:SetVertexColor(B[1], B[2], B[3])
	g.mark = mark
	local glow = g:CreateTexture(nil, "OVERLAY") -- its highlight under the pointer, as the borders brighten
	glow:SetTexture(GRABBER .. "Highlight")
	glow:SetVertexColor(B[1], B[2], B[3])
	glow:SetBlendMode("ADD")
	glow:Hide()
	g.glow = glow
	lit(g, false)
	g:SetScript("OnEnter", function(self)
		lit(self, true)
		show(true)
	end)
	g:SetScript("OnLeave", function(self)
		if not drag then
			lit(self, false)
			show(false)
		end
	end)
	g:SetScript("OnMouseDown", down)
	g:SetScript("OnMouseUp", stop)
	buildDim()
	ns.PlaceCorner()
end
