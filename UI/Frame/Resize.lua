-- Clean Quest Log: moving and resizing behind the lock (the pane-size round's M3, 13 Dec 2026;
-- ..\CQL-session-prompts\23-pane-sizes\BUILD-PLAN.md). The user: "Can you do the same thing again, but with a lock
-- icon, which will go from open lock to close lock. Whenever you open that up, only then can you move the window
-- around and resize the frames." The lock sits left of the cog, shut whenever the window opens. While it is open the
-- title strip moves the window (UI/Frame/Window.lua) and three handles resize: the seam between the list and the
-- page, the seam between the page and the chain pane (while the window is wide) and the window's right edge (the
-- page, or the chain pane while wide; the window follows). While the lock is open each border shows in Edit Mode's
-- blue with a grab pill at its middle (the user, 13 Dec 2026: "like Blizzard blue of sorts ... almost like they're in
-- edit mode"); under the pointer it lights brighter and each pane's width is drawn across it in the user's numbers
-- (290 / 330 / 290). The pointer is the game's own, as in Edit Mode (an arrow drawn at it lagged behind). A width steps in whole
-- shown numbers and snaps within Layout resize.snap to the mock's and the default sizes and to list = chain; a double
-- click puts the defaults back; nothing moves in combat. What a new width moves is re-placed by UI/Frame/Relayout.lua.
-- M4's corner grip (width and height) is UI/Frame/Corner.lua, built into the same handles frame.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local C = ns.C

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- The widths a drag asks for: the pane it moves snapped, then held inside the limits
------------------------------------------------------------------------------------------------------------------------
-- A drag steps in whole shown widths (L.Shown, the numbers the readout prints); list = chain is equal as shown.
local function snap(w, p, v)
	local Z = L.resize
	v = L.FromShown(p, L.Shown(p, v))
	local marks = { L.MOCK_WIDTHS[p], L.DEFAULT_WIDTHS[p] }
	if p == "list" then
		marks[3] = L.FromShown("list", L.Shown("chain", w.chain))
	elseif p == "chain" then
		marks[3] = L.FromShown("chain", L.Shown("list", w.list))
	end
	local best, gap = v, Z.snap
	for _, m in ipairs(marks) do
		if math.abs(m - v) <= gap then
			best, gap = m, math.abs(m - v)
		end
	end
	return best
end

local function clamp(v, lo, hi)
	return math.max(lo, math.min(hi, v))
end

-- kind: "list" (the first seam: the list against the page), "chain" (the second: the page against the chain pane) or
-- "edge" (the right edge: the last pane, the window follows); d: the pointer's move right in window units.
function ns.DragWidths(kind, w0, d, wide)
	local lim, M = L.WIDTH_LIMITS, L.MOCK_WIDTHS
	local w = { list = w0.list, page = w0.page, chain = w0.chain }
	if kind == "edge" then
		local p = wide and "chain" or "page"
		local room = M.list + M.page + M.chain - (w.list + w.page + w.chain - w[p])
		w[p] = clamp(snap(w, p, w0[p] + d), lim[p][1], math.min(lim[p][2], room))
		return w
	end
	local a, b = "list", "page"
	if kind == "chain" then
		a, b = "page", "chain"
	end
	local p, q, v = a, b, w0[a] + d -- the list seam snaps the list, the chain seam the chain pane
	if kind == "chain" then
		p, q, v = b, a, w0[b] - d
	end
	local sum = w0[a] + w0[b]
	w[p] = clamp(snap(w, p, v), math.max(lim[p][1], sum - lim[q][2]), math.min(lim[p][2], sum - lim[q][1]))
	w[q] = sum - w[p]
	return w
end

------------------------------------------------------------------------------------------------------------------------
-- The handles (H1)
------------------------------------------------------------------------------------------------------------------------
local drag

local function cursorX()
	local x = GetCursorPosition()
	return x / ns.frame:GetEffectiveScale() / L.k
end

-- Pins the window by its top-left, so a width change grows or shrinks it to the right.
local function pinLeft()
	local f = ns.frame
	local left, top = f:GetLeft(), f:GetTop()
	if left and top then
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	end
end

-- The pointer over a border stays the game's own, as Blizzard's Edit Mode leaves it: the border lighting is the cue.
-- (Tried 13 Dec 2026: the game's resize cursor is a diagonal one drawn off its hot spot; a clear cursor texture showed
-- a black box; a left-right arrow drawn at the pointer each frame trailed it, a frame behind.)

-- The widths across the panes, in the numbers the user picked them in (L.Shown), while a border is hovered or held.
local DIM_PANES = { { "list", "list" }, { "page", "page" }, { "chain", "wing" } }

local function placeDims()
	local D = F.resizeDims
	if not D then
		return
	end
	local f, S, Z = ns.frame, L.sec, L.resize.dim
	local y = (S.top + S.bot) / 2
	local wide = ns.IsWide()
	for _, pk in ipairs(DIM_PANES) do
		local d, box = D[pk[1]], L[pk[2]]
		local on = pk[1] ~= "chain" or wide
		d.line:SetShown(on)
		d.l:SetShown(on)
		d.r:SetShown(on)
		d.tag:SetShown(on)
		d.rim:SetShown(on)
		if on then
			local x0, x1 = box.x + Z.inset, box.x + box.w - Z.inset
			ns.Place(d.line, f, x0, y - Z.line / 2, x1 - x0, Z.line)
			ns.Place(d.l, f, x0, y - Z.tick / 2, Z.line, Z.tick)
			ns.Place(d.r, f, x1 - Z.line, y - Z.tick / 2, Z.line, Z.tick)
			d.text:SetText(L.Shown(pk[1], box.w))
			local tw = d.text:GetStringWidth() / L.k + 2 * Z.padX
			ns.Place(d.tag, f, box.x + (box.w - tw) / 2, y - Z.h / 2, tw, Z.h)
			ns.Place(d.rim, f, box.x + (box.w - tw) / 2 - Z.rim, y - Z.h / 2 - Z.rim, tw + 2 * Z.rim, Z.h + 2 * Z.rim)
		end
	end
	if ns.PlaceHeightDim then
		ns.PlaceHeightDim()
	end
end

-- on: the readout shown; height: the window's height too (the corner grip, UI/Frame/Corner.lua).
local function showDims(on, height)
	local D = F.resizeDims
	if D then
		D:SetShown(on and true or false)
		if on then
			placeDims()
		end
		for _, part in pairs(D.height or {}) do
			part:SetShown(on and height and true or false)
		end
	end
end
ns.ShowResizeDims = showDims

local function lit(h, on)
	h.glow:SetShown(on and true or false)
	h.pill:SetAlpha(on and 1 or L.resize.pill.rest)
end

local function step(h)
	if not drag then
		return
	end
	local w = ns.DragWidths(h.kind, drag.w0, cursorX() - drag.x0, ns.IsWide())
	local c = drag.cur
	if math.abs(w.list - c.list) + math.abs(w.page - c.page) + math.abs(w.chain - c.chain) > 0.001 then
		drag.cur = w
		ns.ApplyWidths(w)
	end
end

local function stop(h)
	if not drag then
		return
	end
	h:SetScript("OnUpdate", nil)
	ns.SaveWidths(drag.cur)
	drag = nil
	ns.SaveWindowPoint() -- pinned by its top left (pinLeft); wide, shutting keeps that left edge
	local over = h:IsMouseOver()
	lit(h, over)
	showDims(over)
end

local function down(h, button)
	if button ~= "LeftButton" or InCombatLockdown() then
		return
	end
	local now = GetTime()
	if h.last and now - h.last <= L.resize.double then -- a double click: the default sizes
		h.last = nil
		pinLeft()
		ns.ApplyWidths(L.DEFAULT_WIDTHS)
		ns.SaveWidths(nil)
		return
	end
	h.last = now
	pinLeft()
	local w = { list = L.list.w, page = L.page.w, chain = L.wing.w } -- as laid out now
	drag = { x0 = cursorX(), w0 = w, cur = w }
	h:SetScript("OnUpdate", step)
end

local function makeHandle(kind)
	local h = CreateFrame("Frame", nil, F.resize)
	h.kind = kind
	h:EnableMouse(true)
	local B = C.editBlue
	local rail = h:CreateTexture(nil, "ARTWORK") -- the border, in Edit Mode's blue while the lock is open
	rail:SetColorTexture(B[1], B[2], B[3], L.resize.rest)
	h.rail = rail
	local g = h:CreateTexture(nil, "OVERLAY") -- brighter under the pointer, a little wider than the rail
	g:SetColorTexture(B[1], B[2], B[3], L.resize.glow)
	g:SetBlendMode("ADD")
	g:Hide()
	h.glow = g
	local pill = h:CreateTexture(nil, "OVERLAY", nil, 1) -- the grab pill at the border's middle
	ns.Media(pill, "GripPill")
	h.pill = pill
	lit(h, false)
	h:SetScript("OnEnter", function(self)
		lit(self, true)
		showDims(true)
	end)
	h:SetScript("OnLeave", function(self)
		if not drag then
			lit(self, false)
			showDims(false)
		end
	end)
	h:SetScript("OnMouseDown", down)
	h:SetScript("OnMouseUp", stop)
	return h
end

-- Each handle Layout resize.hit wide, centred on its border (the edge's a little outside the panes' right edge, on
-- the frame's rail), from the headers' top to the panes' foot; the blue and the pill on the handle's own middle, so
-- what lights is where the pointer is.
function ns.PlaceResize()
	local R = F.resize
	if not R then
		return
	end
	local f, S, Z = ns.frame, L.sec, L.resize
	local wide = ns.IsWide()
	local y, h = S.top, S.bot - S.top
	local function put(hd, cx, gw)
		local x = cx - Z.hit / 2
		ns.Place(hd, f, x, y, Z.hit, h)
		ns.Place(hd.rail, hd, (Z.hit - gw) / 2, 0, gw, h)
		ns.Place(hd.glow, hd, (Z.hit - gw) / 2 - Z.glowPad, 0, gw + 2 * Z.glowPad, h)
		ns.Place(hd.pill, hd, (Z.hit - Z.pill.w) / 2, (h - Z.pill.h) / 2, Z.pill.w, Z.pill.h)
	end
	put(R.list, S.c1, S.seam)
	put(R.chain, S.c2, S.seam)
	R.chain:SetShown(wide)
	local right = wide and (L.wing.x + L.wing.w) or S.xr
	put(R.edge, right + Z.edge, Z.line)
	if ns.PlaceCorner then
		ns.PlaceCorner()
	end
	if F.resizeDims and F.resizeDims:IsShown() then
		placeDims()
	end
end

------------------------------------------------------------------------------------------------------------------------
-- The lock (beside the cog, the same red face)
------------------------------------------------------------------------------------------------------------------------
function ns.Unlocked()
	return F.unlocked == true
end

local function lockTip(self)
	if ns.Unlocked() then
		ns.Tip(self, "Unlocked", { { key = "Drag the title to move the window, a seam or the right edge to resize.",
			dim = true }, { key = "Drag the bottom-right corner for the width and the height.", dim = true },
			{ key = "Double-click a seam or the corner for the default sizes. Click to lock.", dim = true } })
	else
		ns.Tip(self, "Locked", { { key = "Click to move the window and resize the panes.", dim = true } })
	end
end

function ns.SetUnlocked(on)
	on = on and true or false
	F.unlocked = on
	if not F.lock then
		return
	end
	ns.Media(F.lock.glyph, on and "GlyphUnlock" or "GlyphLock")
	if not on and drag then
		for _, h in pairs({ F.resize.list, F.resize.chain, F.resize.edge }) do
			stop(h)
		end
	end
	if not on and ns.StopCorner then
		ns.StopCorner()
	end
	F.resize:SetShown(on)
	for _, h in pairs({ F.resize.list, F.resize.chain, F.resize.edge }) do
		lit(h, false)
	end
	showDims(false)
	ns.PlaceResize()
	if F.lock:IsMouseOver() then
		lockTip(F.lock)
	end
end

function ns.BuildResize()
	local f = ns.frame
	local lock = ns.RedSquare(f, L.lock, "GlyphLock")
	F.lock = lock
	ns.PlaceBox(lock, f, L.lock)
	lock:SetScript("OnEnter", lockTip)
	lock:SetScript("OnLeave", GameTooltip_Hide)
	lock:SetScript("OnClick", function()
		ns.SetUnlocked(not ns.Unlocked())
	end)
	local R = CreateFrame("Frame", nil, f)
	F.resize = R
	R:SetAllPoints(f)
	R:EnableMouse(false)
	R.list, R.chain, R.edge = makeHandle("list"), makeHandle("chain"), makeHandle("edge")
	local D = CreateFrame("Frame", nil, R) -- the readout, over the panes, never under the pointer
	D:EnableMouse(false)
	D:Hide()
	F.resizeDims = D
	local Z = L.resize.dim
	for _, pk in ipairs(DIM_PANES) do
		local d = {}
		local B = C.editBlue
		for _, part in ipairs({ "line", "l", "r" }) do
			d[part] = D:CreateTexture(nil, "ARTWORK")
			d[part]:SetColorTexture(B[1], B[2], B[3], Z.gold)
		end
		d.rim = D:CreateTexture(nil, "ARTWORK", nil, 7) -- the tag's blue edge, over the line
		d.rim:SetColorTexture(B[1], B[2], B[3], Z.gold)
		d.tag = D:CreateTexture(nil, "OVERLAY")
		d.tag:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], Z.back)
		d.text = ns.Text(D, Z.font, C.white, nil, "OVERLAY")
		d.text:SetDrawLayer("OVERLAY", 1)
		d.text:SetPoint("CENTER", d.tag, "CENTER", 0, 0)
		D[pk[1]] = d
	end
	if ns.BuildCorner then
		ns.BuildCorner() -- UI/Frame/Corner.lua: the corner grip (M4), in this frame, the readout's height in D
	end
	f:HookScript("OnHide", function()
		ns.SetUnlocked(false) -- shut whenever the window opens again
	end)
	ns.SetUnlocked(false)
end
