-- Clean Quest Log: the settings window's drawing helpers (round 66, docs/decisions/settings.md): flat fills, lines and words, placed
-- by the approved picture's pixels (L.opt), and what a control reads and writes. What pointing does: OptionsRest.lua; the hand (a
-- press, the wheel, the keys, Undo): OptionsHand.lua; the controls: OptionsControls.lua, OptionsSlider.lua; a setting's row, a
-- group's name, a page's parts: OptionsRows.lua; the pages: OptionsPages.lua and the Page files; the window: OptionsWindow.lua.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local px = ns.Px

local K = {}
ns.Opt = K
K.controls = {} -- every built row and tile grid with a Refresh: all are redrawn after any change

local W8 = "Interface\\Buttons\\WHITE8X8"
local CIRCLE = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local BLACK, WHITE = { 0, 0, 0 }, C.white
K.BLACK, K.WHITE = BLACK, WHITE

----------------------------------------
-- Placing, by the picture's pixels
----------------------------------------
-- n of them, in the window's own coordinates.
function K.P(n)
	return ns.U(px(n))
end
local P = K.P

-- A region's box: x, y from its parent's top left, w x h.
function K.Put(region, parent, x, y, w, h)
	ns.Place(region, parent, px(x), px(y), w and px(w), h and px(h))
	return region
end

-- A frame (kind "Frame", "Button") in such a box.
function K.Frame(kind, parent, x, y, w, h)
	return K.Put(CreateFrame(kind, nil, parent), parent, x, y, w, h)
end

----------------------------------------
-- Drawing
----------------------------------------
function K.Solid(parent, layer, c, a, sub)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
	t:SetColorTexture(c[1], c[2], c[3], a or 1)
	return t
end

-- One filling its whole frame.
function K.Fill(frame, c, a, layer, sub)
	local t = K.Solid(frame, layer, c, a, sub)
	t:SetAllPoints()
	return t
end

-- From colour c at alpha a to d (else c) at alpha b: "HORIZONTAL" left to right, "VERTICAL" foot to top.
function K.Fade(t, dir, c, a, b, d)
	d = d or c
	t:SetTexture(W8)
	if not ns.Gradient(t, dir, c[1], c[2], c[3], a, d[1], d[2], d[3], b) then
		t:SetColorTexture((c[1] + d[1]) / 2, (c[2] + d[2]) / 2, (c[3] + d[3]) / 2, (a + b) / 2) -- no gradient here: its middle, alpha too
	end
end

-- A line `w` wide round a frame, just inside its edges, or `out` past them; returns its four sides.
function K.Edge(frame, c, a, w, out, layer)
	local e = {}
	for i = 1, 4 do
		e[i] = K.Solid(frame, layer or "BORDER", c, a)
	end
	K.SizeEdge(e, frame, w or O.edge, out)
	return e
end

function K.SizeEdge(e, frame, w, out)
	local W, o = P(w), P(out or 0)
	for i, t in ipairs(e) do
		t:ClearAllPoints()
		local foot, right = i == 2, i == 4
		if i < 3 then
			t:SetPoint(foot and "BOTTOMLEFT" or "TOPLEFT", frame, foot and "BOTTOMLEFT" or "TOPLEFT", -o, foot and -o or o)
			t:SetPoint(foot and "BOTTOMRIGHT" or "TOPRIGHT", frame, foot and "BOTTOMRIGHT" or "TOPRIGHT", o, foot and -o or o)
			t:SetHeight(W)
		else -- between those two, so no corner is laid twice
			t:SetPoint(right and "TOPRIGHT" or "TOPLEFT", frame, right and "TOPRIGHT" or "TOPLEFT", right and o or -o, o - W)
			t:SetPoint(right and "BOTTOMRIGHT" or "BOTTOMLEFT", frame, right and "BOTTOMRIGHT" or "BOTTOMLEFT", right and o or -o, W - o)
			t:SetWidth(W)
		end
	end
end

function K.Recolor(set, c, a)
	for _, t in ipairs(set) do
		t:SetColorTexture(c[1], c[2], c[3], a)
	end
end

-- Cuts a texture to a circle (a switch's ends and knob, a slider's knob). free: it moves, so it may stand between two pixels.
function K.Round(t, owner, free)
	pcall(function()
		local m = owner:CreateMaskTexture()
		for _, r in ipairs(free and { t, m } or {}) do
			r:SetSnapToPixelGrid(false)
			r:SetTexelSnappingBias(0)
		end
		m:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(t)
		t:AddMaskTexture(m)
	end)
end

-- Words `size` units high in c at alpha a, their left at x and their middle at y (no x: centred on their frame).
function K.Text(parent, size, text, x, y, c, a)
	local fs = ns.Text(parent, size)
	c = c or WHITE
	fs:SetTextColor(c[1], c[2], c[3], a or 1)
	if x then
		fs:SetPoint("LEFT", parent, "TOPLEFT", P(x), -P(y))
	else
		fs:SetPoint("CENTER")
		fs:SetJustifyH("CENTER")
	end
	fs:SetText(text or "")
	return fs
end

function K.Ink(fs, c, a)
	fs:SetTextColor(c[1], c[2], c[3], a)
end

-- How wide words are, in the picture's pixels.
function K.WordsW(fs)
	return fs:GetStringWidth() / P(1)
end

-- Every control on show, sent to where its setting is: gliding, but at once when it wasn't on show the last time.
function K.Refresh()
	for _, r in ipairs(K.controls) do
		if r:IsVisible() then
			ns.Try("settings control", r.Refresh, r, not r.seen)
			r.seen = true
		end
	end
end

----------------------------------------
-- A row, and what the pointer on it does
----------------------------------------
-- While the pointer is over frame r, or a part of it that passes it on (K.PassHover), the list shows `peek`, the row is lit
-- (r.hot) and the wheel and the keys are its only control's (r.only: OptionsHand.lua).
function K.Peeks(r, peek)
	function r.Enter()
		K.Point("peek", peek)
		K.Under(r.only)
		if r.hot then
			r.hot:Go(1)
		end
	end
	function r.Leave()
		if not K.Over(r) then
			K.Point("peek", nil)
			K.Under(nil)
			if r.hot then
				r.hot:Go(0)
			end
		end
	end
	r:EnableMouse(true)
	r:SetScript("OnEnter", r.Enter)
	r:SetScript("OnLeave", r.Leave)
end

-- Row r (w x h) lit from edge to edge while it is pointed at, `out` past its sides (r.hot, how much: draw() with it); the wheel over it
-- is its only control's.
function K.Lights(r, w, h, out, draw)
	local light = K.Put(K.Solid(r, "BACKGROUND", OC.accent, 1, 1), r, -out, 0, w + 2 * out, h)
	light:SetAlpha(0)
	r.hot = ns.Spring(0, function()
		light:SetAlpha(A.row * r.hot.x)
		if draw then
			draw()
		end
	end, 0.01, 1, r)
	r:EnableMouseWheel(true)
	r:SetScript("OnMouseWheel", function(_, d)
		if r.only then
			K.Nudge(r.only, d)
		end
	end)
end

-- A row of one of Edit mode's boxes, from y down it: its words and its controls are the caller's.
function K.Row(box, peek, y, w, h, lit)
	local r = K.Frame("Frame", box, 0, y, w, h)
	r.h, r.w = h, w
	K.Peeks(r, peek)
	if lit then
		K.Lights(r, w, h, -O.edge)
	end
	return r
end

-- A part of a row that takes the mouse itself: the row stays pointed at.
function K.PassHover(r, part)
	if r.Enter then
		part:HookScript("OnEnter", r.Enter)
		part:HookScript("OnLeave", r.Leave)
	end
end

-- How far past its own box part b takes the mouse, in the picture's pixels: what it is on answers as a whole.
function K.Reach(b, left, right, top, foot)
	b.reach = { P(top), -P(foot), -P(left), P(right) }
	b:SetHitRectInsets(-P(left), -P(right), -P(top), -P(foot))
end

-- That for a control of r's whose box is x, y, w, h: over and under it all of a row's height, or a little past its own in a
-- section and on a page. A switch (wide) takes all of its row, or its part of r (r.area).
function K.ReachOver(b, r, x, y, w, h, wide)
	local area = wide and r.area or r.hot and { 0, 0, r.w, r.h } or { x, y - O.reach, w, h + 2 * O.reach }
	local across = wide or not r.hot
	K.Reach(b, across and x - area[1] or 0, across and area[1] + area[3] - x - w or 0, y - area[2], area[2] + area[4] - y - h)
end

function K.Over(b)
	return b:IsMouseOver(unpack(b.reach or {}))
end

-- A control that needs something first (spec.gate says no): faint, and a cover on it takes its clicks and says what
-- (spec.needs).
local function gate(r, spec)
	local row, draw = r:GetParent(), r.Refresh -- (its Refresh takes `snap`: K.Refresh)
	local cover = CreateFrame("Button", nil, row)
	cover:SetAllPoints(r)
	cover.raise = 30
	cover:SetFrameLevel(r:GetFrameLevel() + cover.raise)
	if r.reach then
		local R1 = r.reach
		cover:SetHitRectInsets(R1[3], -R1[4], -R1[1], R1[2])
	end
	if not row.Say then -- (a setting's row says it in place of its note: OptionsRows.lua)
		cover:SetScript("OnEnter", function(self)
			K.Tip(self, spec.label, spec.needs)
		end)
		cover:SetScript("OnLeave", K.Untip)
	end
	K.PassHover(row, cover)
	r.cover = cover
	function r:Refresh(snap)
		draw(self, snap)
		local ok = spec.gate() and true or false
		self:SetAlpha(ok and 1 or A.dim)
		if row.Say then
			row.Say(ok and row.said or nil)
		else
			row.label:SetAlpha(ok and A.text or A.dim) -- (its own, as the names beside it)
		end
		cover:SetShown(not ok)
	end
end

-- A built control: redrawn with the rest; r.spec names it. r.seen: it is on show, so what changes in it glides.
function K.Add(r, spec)
	r.spec = spec or r.spec
	r:HookScript("OnHide", function()
		r.seen = nil
	end)
	if r.spec.gate then
		gate(r, r.spec)
	end
	K.controls[#K.controls + 1] = r
	return r
end

----------------------------------------
-- What a control reads and writes: its spec, all that its setting's row says (Settings/Rows.lua), or one of its own. Besides what
-- a row has: field, the row's name; wide, a choice's widths; try(v): what trying one shows, when it is no field; also: more that is tried
-- with it, never kept.
----------------------------------------
-- What a page or a box names: a setting ("scale"); one with something said another way there ({ "scale", label = "Size" }); or a control
-- of its own ({ label, get, values ... }).
function K.Spec(one)
	one = type(one) == "string" and { one } or one
	local spec, field = {}, one[1]
	if field and not ns.SETTINGS[field] then
		error("no setting " .. tostring(field))
	end
	for _, set in ipairs({ field and ns.SETTINGS[field] or {}, one }) do
		for k, v in pairs(set) do
			spec[k] = v
		end
	end
	spec[1], spec.field = nil, field or spec.field
	return spec
end

function K.Value(spec)
	if spec.get then
		return spec.get()
	end
	return ns.KeptSetting(spec.field)
end

local function fields(spec, v)
	return spec.values and spec.values(v) or { [spec.field] = v }
end

function K.TryOf(spec, v)
	if spec.try then
		return spec.try(v)
	elseif spec.click or spec.set then
		return nil
	end
	local t = {}
	for _, set in ipairs({ spec.also or {}, fields(spec, v) }) do
		for field, value in pairs(set) do
			t[field] = value
		end
	end
	return { values = t }
end

-- Value v into the saved settings, or put to what holds it (spec.set).
function K.Set(spec, v)
	if not spec.also then -- else what is tried with it stays till the pointer goes
		K.Kept()
	end
	if spec.set then
		spec.set(v)
	else
		ns.KeepSettings(fields(spec, v))
	end
end

-- A pick, whole: one change for Undo (OptionsHand.lua). by: the control it is a nudge of.
function K.Pick(spec, v, by)
	K.Change(spec, function()
		K.Set(spec, v)
	end, by)
	K.Refresh()
end
