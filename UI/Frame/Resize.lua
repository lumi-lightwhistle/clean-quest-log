-- Clean Quest Log: moving and resizing behind the lock (shut whenever the window opens). While it is open the title
-- strip moves the window (UI/Frame/Window.lua) and three handles resize: the list|page seam, the page|chain seam
-- (while wide) and the window's right edge (the last pane; the window follows). Borders show in Edit Mode's blue with a
-- grab pill; under the pointer each lights and shows its pane's width. The pointer stays the game's own. Widths step in
-- whole shown numbers, snap within Layout resize.snap to the defaults and to list = chain; a double click restores the
-- defaults; nothing moves in combat. Re-placing is UI/Frame/Relayout.lua; the corner grip is UI/Frame/Corner.lua.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local C = ns.C

local U = ns.U

----------------------------------------
-- The widths a drag asks for
----------------------------------------
-- Whole shown widths (L.Shown); list = chain is equal as shown.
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

-- kind: "list" seam, "chain" seam or "edge" (the last pane; the window follows); d: the pointer's move right in window
-- units.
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
	local p, q, v = a, b, w0[a] + d
	if kind == "chain" then
		p, q, v = b, a, w0[b] - d
	end
	local sum = w0[a] + w0[b]
	w[p] = clamp(snap(w, p, v), math.max(lim[p][1], sum - lim[q][2]), math.min(lim[p][2], sum - lim[q][1]))
	w[q] = sum - w[p]
	return w
end

----------------------------------------
-- The handles
----------------------------------------
local function cursorX()
	local x = GetCursorPosition()
	return x / ns.frame:GetEffectiveScale() / L.k
end

-- Pins the window by its top-left, so a width change grows it right.
local function pinLeft()
	local f = ns.frame
	local left, top = f:GetLeft(), f:GetTop()
	if left and top then
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	end
end

-- The pointer over a border stays the game's own, as in Edit Mode (a drawn arrow trailed it a frame behind).

-- The width readout (L.Shown), while a border is hovered or held.
local DIM_PANES = { { "list", "list" }, { "page", "page" }, { "chain", "wing" } }

-- A readout's tag and rim around its text s: top ty, centred on the span from a, b wide (b = 0: centred on a).
local function placeTag(d, f, s, ty, a, b)
	local Z = L.resize.dim
	d.text:SetText(s)
	local tw = d.text:GetStringWidth() / L.k + 2 * Z.padX
	local x = a + (b - tw) / 2
	ns.Place(d.tag, f, x, ty, tw, Z.h)
	ns.Place(d.rim, f, x - Z.rim, ty - Z.rim, tw + 2 * Z.rim, Z.h + 2 * Z.rim)
end

-- One pane's readout parts (a line, its two ticks, a rim, a tag, the text) in the readout frame D.
local function dimParts(D)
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
	return d
end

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
			placeTag(d, f, L.Shown(pk[1], box.w), y - Z.h / 2, box.x, box.w)
		end
	end
	ns.PlaceHeightDim()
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

-- True when widths w differ from c (pane widths in window units).
local function moved(w, c)
	return math.abs(w.list - c.list) + math.abs(w.page - c.page) + math.abs(w.chain - c.chain) > 0.001
end

-- A press on grip g for kit K: out of combat, pins the window's top-left and begins (true), or on a second press
-- within Layout resize.double restores the defaults instead.
local function press(K, spec, g, button)
	if button ~= "LeftButton" or InCombatLockdown() then
		return false
	end
	local now = GetTime()
	if g.last and now - g.last <= L.resize.double then
		g.last = nil
		pinLeft()
		spec.reset()
		return false
	end
	g.last = now
	pinLeft()
	K.drag = spec.begin()
	return true
end

-- Hover lights grip g and shows the readout; leaving undoes both unless kit K is dragging.
local function hover(K, spec, g)
	g:SetScript("OnEnter", function(self)
		spec.lit(self, true)
		spec.show(true)
	end)
	g:SetScript("OnLeave", function(self)
		if not K.drag then
			spec.lit(self, false)
			spec.show(false)
		end
	end)
end

-- One drag behind grip frames (the seams and edge here, the corner in UI/Frame/Corner.lua). Hover lights a grip and
-- shows the readout; a left press out of combat pins the window's top-left and begins, a second within Layout
-- resize.double restores the defaults instead; each frame while held steps; the release saves. spec: lit(g, on),
-- show(on), reset(), begin() -> the drag's state, step(drag, g), save(drag). Returns kit: .drag (nil when idle),
-- .stop(g), .hook(g).
local function gripKit(spec)
	local K = {}
	local function step(g)
		if K.drag then
			spec.step(K.drag, g)
		end
	end
	function K.stop(g)
		if not K.drag then
			return
		end
		g:SetScript("OnUpdate", nil)
		spec.save(K.drag)
		K.drag = nil
		ns.SaveWindowPoint() -- pinned by its top left
		local over = g:IsMouseOver()
		spec.lit(g, over)
		spec.show(over)
	end
	local function down(g, button)
		if press(K, spec, g, button) then
			g:SetScript("OnUpdate", step)
		end
	end
	function K.hook(g)
		spec.lit(g, false)
		hover(K, spec, g)
		g:SetScript("OnMouseDown", down)
		g:SetScript("OnMouseUp", K.stop)
	end
	return K
end

local handles = gripKit({
	lit = lit,
	show = showDims,
	reset = function()
		ns.ApplyWidths(L.DEFAULT_WIDTHS)
		ns.SaveWidths(nil)
	end,
	begin = function()
		local w = { list = L.list.w, page = L.page.w, chain = L.wing.w }
		return { x0 = cursorX(), w0 = w, cur = w }
	end,
	step = function(drag, h)
		local w = ns.DragWidths(h.kind, drag.w0, cursorX() - drag.x0, ns.IsWide())
		if moved(w, drag.cur) then
			drag.cur = w
			ns.ApplyWidths(w)
		end
	end,
	save = function(drag)
		ns.SaveWidths(drag.cur)
	end,
})

local function makeHandle(kind)
	local h = CreateFrame("Frame", nil, F.resize)
	h.kind = kind
	h:EnableMouse(true)
	local B = C.editBlue
	local rail = h:CreateTexture(nil, "ARTWORK")
	rail:SetColorTexture(B[1], B[2], B[3], L.resize.rest)
	h.rail = rail
	local g = h:CreateTexture(nil, "OVERLAY")
	g:SetColorTexture(B[1], B[2], B[3], L.resize.glow)
	g:SetBlendMode("ADD")
	g:Hide()
	h.glow = g
	local pill = h:CreateTexture(nil, "OVERLAY", nil, 1)
	ns.Media(pill, "GripPill")
	h.pill = pill
	handles.hook(h)
	return h
end

-- Each handle Layout resize.hit wide, centred on its border (the edge's a little outside the panes), from the headers'
-- top to the panes' foot; the blue and the pill sit on the handle's middle, where the pointer is.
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
	if ns.InMapMode() or R.mapMode then -- Map mode's sizes are fixed: the lock only moves the window
		local mm = ns.InMapMode()
		R.mapMode = mm
		R.list:SetShown(not mm)
		R.edge:SetShown(not mm)
		R.chain:SetShown(wide and not mm)
		R.corner:SetShown(not mm)
	end
	ns.PlaceCorner()
	if F.resizeDims and F.resizeDims:IsShown() then
		placeDims()
	end
end

----------------------------------------
-- The lock (beside the cog)
----------------------------------------
function ns.Unlocked()
	return F.unlocked == true
end

local function lockTip(self)
	if ns.Unlocked() and ns.InMapMode() then
		ns.Tip(self, "Unlocked", { { key = "Drag the title to move the window. Click to lock.", dim = true } })
	elseif ns.Unlocked() then
		ns.Tip(self, "Unlocked", { { key = "Drag the title to move the window, a seam or the right edge to resize.",
			dim = true }, { key = "Drag the bottom-right corner for the width and the height.", dim = true },
			{ key = "Double-click a seam or the corner for the default sizes. Click to lock.", dim = true } })
	else
		ns.Tip(self, "Locked", { { key = ns.InMapMode() and "Click to move the window."
			or "Click to move the window and resize the panes.", dim = true } })
	end
end

function ns.SetUnlocked(on)
	on = on and true or false
	F.unlocked = on
	if not F.lock then
		return
	end
	ns.Media(F.lock.glyph, on and "GlyphUnlock" or "GlyphLock")
	if not on and handles.drag then
		for _, h in pairs({ F.resize.list, F.resize.chain, F.resize.edge }) do
			handles.stop(h)
		end
	end
	if not on then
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
	local D = CreateFrame("Frame", nil, R) -- the readout, never under the pointer
	D:EnableMouse(false)
	D:Hide()
	F.resizeDims = D
	for _, pk in ipairs(DIM_PANES) do
		D[pk[1]] = dimParts(D)
	end
	-- UI/Frame/Corner.lua, handed the shared drag and readout pieces
	ns.BuildCorner({ gripKit = gripKit, moved = moved, dimParts = dimParts, placeTag = placeTag })
	f:HookScript("OnHide", function()
		ns.SetUnlocked(false) -- shut whenever the window opens again
	end)
	ns.SetUnlocked(false)
end
