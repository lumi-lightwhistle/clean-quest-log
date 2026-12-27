-- Clean Quest Log: the settings' drawing helpers (rounds 66 and 82, docs/decisions/settings.md): fills, boxes, lines and words, placed
-- by the approved picture's pixels (L.opt), and what a control reads and writes. What pointing does: OptionsRest.lua; the hand (a
-- press, the wheel, the keys, Undo): OptionsHand.lua; the controls: OptionsControls.lua, OptionsSlider.lua; a setting's row and
-- what else a page is made of: OptionsRows.lua; the pages: the Page files; the panel: OptionsTurn.lua, OptionsWindow.lua.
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
K.BLACK = BLACK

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

-- A box with round corners, r in the picture's pixels, its line 1 of them: on frame `on` (layer, sublevel). b.At(x, y, w, h) places it in
-- `on`, b.Paint(ground, edge) colours it: each a colour, or two (its top's and its foot's).
function K.Box(on, r, layer, sub)
	local b = { ns.Round(on, layer or "BACKGROUND", sub or 0), ns.Round(on, layer or "BACKGROUND", (sub or 0) + 1) }
	function b.At(x, y, w, h, flatL, flatR)
		ns.PlaceRound(b[1], on, px(x), px(y), px(w), px(h), px(r), flatL, flatR)
		ns.PlaceRound(b[2], on, px(x + 1), px(y + 1), px(w - 2), px(h - 2), px(r - 1), flatL, flatR)
		ns.ShadeRound(b[1])
		ns.ShadeRound(b[2])
	end
	function b.Paint(ground, edge, a)
		for i, c in ipairs({ edge, ground }) do
			local top, foot = type(c[1]) == "table" and c[1] or c, type(c[1]) == "table" and c[2] or c
			ns.ShadeRound(b[i], function(k)
				local r1, g1, b1 = ns.MixRGB(top, foot, k)
				return r1, g1, b1, a or 1
			end)
		end
	end
	return b
end

-- Words `size` units high in c at alpha a, their left at x and their middle at y (no x: centred on their frame).
function K.Text(parent, size, text, x, y, c, a)
	local fs = ns.Text(parent, size)
	c = c or WHITE
	local down = ns.U(O.ink * size) -- its capitals' middle, not its line's
	fs:SetTextColor(c[1], c[2], c[3], a or 1)
	if x then
		fs:SetPoint("LEFT", parent, "TOPLEFT", P(x), -P(y) - down)
	else
		fs:SetPoint("CENTER", 0, -down)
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

-- `text` in lines at most `w` wide, as even as they come ("\n": a new one there anyway).
local measure
local function fill(words, w)
	local out, line = {}, nil
	for _, word in ipairs(words) do
		measure:SetText(line and line .. " " .. word or word)
		if line and K.WordsW(measure) > w then
			out[#out + 1], line = line, word
		else
			line = line and line .. " " .. word or word
		end
	end
	out[#out + 1] = line
	return out
end

function K.Wrap(parent, size, text, w)
	measure = ns.Text(parent, size)
	local out = {}
	for part in (text .. "\n"):gmatch("(.-)\n") do
		local words = {}
		for word in part:gmatch("%S+") do
			words[#words + 1] = word
		end
		local lines, least = fill(words, w), w
		while #lines > 1 and least > w / 2 and #fill(words, least - 4) == #lines do
			least = least - 4
		end
		for _, l in ipairs(fill(words, least)) do
			out[#out + 1] = l
		end
	end
	measure:Hide()
	return out
end

-- Those under each other, `line` high each, the first from y; returns them and where they end.
function K.Lines(parent, size, text, x, y, line, w, c)
	local list = K.Wrap(parent, size, text, w)
	for i, words in ipairs(list) do
		list[i] = K.Text(parent, size, words, x, y + (i - 0.5) * line, c)
	end
	return list, y + #list * line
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
-- While the pointer is over frame r, or a part of it that passes it on (K.PassHover), all the setting doesn't change goes dark (light: what
-- it does, OptionsDark.lua; nil: nothing goes dark), the log turns to what shows it (r.view), the row is lit (r.hot) and the wheel and the keys are its only control's (r.only:
-- OptionsHand.lua).
function K.Points(r, light)
	function r.Enter()
		K.Point("light", light)
		if r.view then
			K.Point("view", r.view)
		end
		K.Under(r.only)
		r.hot:Go(1)
	end
	function r.Leave()
		if not K.Over(r) then
			K.Point("light", nil)
			K.Under(nil)
			r.hot:Go(0)
		end
	end
	local lit = K.Fill(r, OC.gold, 1)
	lit:SetAlpha(0)
	r.hot = ns.Spring(0, function()
		lit:SetAlpha(A.row * math.max(r.hot.x, r.base or 0)) -- (base: open, Swatches.lua)
	end, 0.01, 1, r)
	r:EnableMouse(true)
	function r.padSkip() -- a controller's pointer goes to what is on it (OptionsPad.lua)
		return not r.only or r.only.tiles ~= nil
	end
	r:SetScript("OnEnter", r.Enter)
	r:SetScript("OnLeave", r.Leave)
	r:EnableMouseWheel(true)
	r:SetScript("OnMouseWheel", function(_, d)
		if r.only then
			K.Nudge(r.only, d)
		end
	end)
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

-- That for a control of r's whose box is x, y, w, h: a little past its own over and under it; a switch (wide) takes all of its row.
function K.ReachOver(b, r, x, y, w, h, wide)
	if wide then
		K.Reach(b, x, r.w - x - w, y, r.h - y - h)
	else
		K.Reach(b, 0, 0, O.reach, O.reach)
	end
end

function K.Over(b)
	return ns.PadOn(b, true) or b:IsMouseOver(unpack(b.reach or {}))
end

-- A control that needs something first (spec.gate says no): a cover on it takes its clicks and makes it faint with the panel's own ground (a faint
-- frame's parts would show through each other), and its row says what (row.Say).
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
	K.PassHover(row, cover)
	cover.padSkip = true
	r.cover = cover
	local veil = cover:CreateTexture(nil, "ARTWORK")
	veil:SetAllPoints(r)
	local G, cut = OC.ground, O.cut
	local over = row.deep < cut
	local g1, g2, g3 = ns.MixRGB(G[over and 1 or 2], G[over and 2 or 3], over and row.deep / cut or (row.deep - cut) / (1 - cut))
	veil:SetColorTexture(g1, g2, g3, 1 - (row.faint or A.dim))
	function r:Refresh(snap)
		draw(self, snap)
		local ok = spec.gate() and true or false
		if row.Say and not row.faint then -- (faint: all of its page is, and says why: K.Needs)
			row.Say(ok)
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
-- a row has: field, the row's name; try(v): what trying one shows, when it is no field.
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
	elseif spec.click or spec.moves or spec.set then
		return nil
	end
	return { values = fields(spec, v) }
end

-- Value v into the saved settings, or put to what holds it (spec.set).
function K.Set(spec, v)
	K.Kept()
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
