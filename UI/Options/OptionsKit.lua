-- Clean Quest Log: the settings window's drawing helpers (round 66, docs/decisions/settings.md): flat fills, lines, words and
-- boxed lists, placed by the approved picture's pixels (L.opt), and what pointing at a choice does: it shows on the log at
-- once and goes again as the pointer leaves; only a click keeps it. The controls: OptionsControls.lua; the pages:
-- OptionsPages.lua, PageTheme.lua, PageList.lua; the window: OptionsWindow.lua.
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

-- Cuts a texture to a circle (a switch's ends and knob, a slider's knob).
function K.Round(t, owner)
	pcall(function()
		local m = owner:CreateMaskTexture()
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

-- Over its owner, or under it (owner.tipUnder), where what is over it has to stay in sight.
function K.Tip(owner, title, line)
	GameTooltip:SetOwner(owner, owner.tipUnder and "ANCHOR_BOTTOM" or "ANCHOR_TOP")
	GameTooltip:SetText(title, 1, 1, 1, 1, true)
	if line then
		GameTooltip:AddLine(line, 0.62, 0.62, 0.62, true)
	end
	GameTooltip:Show()
end

function K.Refresh()
	for _, r in ipairs(K.controls) do
		if r:IsVisible() then
			r:Refresh()
		end
	end
end

----------------------------------------
-- Pointing at a choice shows it on the log; leaving puts the log back. Applied once a frame, so going from one to the
-- next draws the log once.
----------------------------------------
-- What is pointed at: a tile's or button's `try` ({ values = { field = value } } or { look (false: the worn one), part, v }) and a row's `peek`,
-- what the list has to show for it to be seen ("empty": its own ground; "open": a zone's quests).
local want, on = {}, {}
local stillX, stillY -- where the pointer was as a question closed (K.Still)
K.want = want

local function settle()
	local was, peek = on.try, on.peek ~= want.peek
	on.try, on.peek = want.try, want.peek
	if peek then
		ns.PeekList(want.peek)
	end
	if on.try ~= was then
		local t = on.try
		if (was and was.look ~= nil) or (t and t.look ~= nil) then
			ns.TryLook(t and t.look, t and t.part, t and t.v)
		end
		ns.TrySettings(t and t.values)
	end
	if peek and ns.frame:IsShown() then
		ns.RenderList()
	end
end

local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", ns.Guard("settings pointer", function(self)
	if stillX then
		local x, y = GetCursorPosition()
		if x == stillX and y == stillY then
			return
		end
		stillX, stillY = nil, nil
	end
	self:Hide()
	settle()
end))

-- A question closed: what lay under it is not tried until the pointer moves (in game, 24 Dec 2026: Cancel put on the log the
-- theme that happened to be under the button).
function K.Still()
	stillX, stillY = GetCursorPosition()
end

function K.Point(what, v)
	if want[what] ~= v then
		want[what] = v
		driver:Show()
	end
end

-- Pointed at no more (the window or its page goes): the log as saved, at once.
function K.Rest()
	want.try, want.peek, K.held = nil, nil, nil
	driver:Hide()
	if on.try or on.peek then
		settle()
	end
end

-- A click keeps what `try` showed: nothing is left to take back.
function K.Kept()
	want.try, on.try = nil, nil
end

----------------------------------------
-- A page's parts: a group's name, a boxed list, its rows
----------------------------------------
-- The group's name in the band y..y + h.
function K.Cap(page, text, y, h)
	return K.Text(page, O.font.cap, text:upper(), O.x + 6, y + h / 2, WHITE, A.cap)
end

function K.Box(page, x, y, w, h)
	local f = K.Frame("Frame", page, x, y, w, h)
	K.Fill(f, BLACK, A.shade)
	K.Edge(f, WHITE, A.box, nil, nil, "OVERLAY")
	return f
end

-- While the pointer is over frame r, or a part of it that passes it on (K.PassHover), the list shows `peek`.
function K.Peeks(r, peek)
	function r.Enter()
		K.Point("peek", peek)
	end
	function r.Leave()
		if not r:IsMouseOver() and not K.held then
			K.Point("peek", nil)
		end
	end
	r:EnableMouse(true)
	r:SetScript("OnEnter", r.Enter)
	r:SetScript("OnLeave", r.Leave)
end

-- A row in a box, from y down it: spec.label and spec.note on the left, every second one darker. While the pointer is over
-- any part of it the list shows what it changes (spec.peek). Its controls are the caller's.
function K.Row(box, spec, y, w, h, even)
	local r = K.Frame("Frame", box, 0, y, w, h)
	r.spec, r.h, r.w = spec, h, w
	if even then
		K.Fill(r, BLACK, A.shade)
	end
	if spec.label then
		local W = h < O.words.low and O.words.tight or O.words.loose
		r.label = K.Text(r, O.font.label, spec.label, O.pad, h / 2 - (spec.note and W[1] or 0), WHITE, A.text)
		if spec.note then
			r.note = K.Text(r, O.font.note, spec.note, O.pad, h / 2 + W[2], WHITE, A.note)
		end
	end
	K.Peeks(r, spec.peek)
	return r
end

-- A part of a row that takes the mouse itself: the row stays pointed at.
function K.PassHover(r, part)
	if r.Enter then
		part:HookScript("OnEnter", r.Enter)
		part:HookScript("OnLeave", r.Leave)
	end
end

-- A control that needs something first (spec.gate says no): faint, and a cover on it takes its clicks and says what
-- (spec.needs).
local function gate(r, spec)
	local row, draw = r:GetParent(), r.Refresh
	local cover = CreateFrame("Button", nil, row)
	cover:SetAllPoints(r)
	cover.raise = 30
	cover:SetFrameLevel(r:GetFrameLevel() + cover.raise)
	cover:SetScript("OnEnter", function(self)
		K.Tip(self, spec.label, spec.needs)
	end)
	cover:SetScript("OnLeave", GameTooltip_Hide)
	r.cover = cover
	function r:Refresh()
		draw(self)
		local ok = spec.gate() and true or false
		self:SetAlpha(ok and 1 or A.dim)
		row.label:SetAlpha(ok and 1 or A.dim)
		cover:SetShown(not ok)
	end
end

-- A built control: redrawn with the rest; r.spec names it.
function K.Add(r, spec)
	r.spec = spec or r.spec
	if r.spec.gate then
		gate(r, r.spec)
	end
	K.controls[#K.controls + 1] = r
	return r
end

----------------------------------------
-- What a control reads and writes. spec.field: a saved field; else spec.get and spec.set. spec.values(v): the fields a
-- choice sets, when it is more than the one; spec.try(v): what trying one shows, when it is no field; spec.also: more that is
-- tried with it, never kept. A choice with spec.click isn't tried: it moves the window or needs a click.
----------------------------------------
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

function K.Pick(spec, v)
	if not spec.also then -- else what is tried with it stays till the pointer goes
		K.Kept()
	end
	if spec.set then
		spec.set(v)
	else
		ns.KeepSettings(fields(spec, v))
	end
	K.Refresh()
end
