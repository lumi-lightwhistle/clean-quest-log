-- Clean Quest Log: the settings window's Colours page (the "Quest log polish" round, 22 Dec 2026,
-- docs/decisions/colours.md): the looks (UI/Options/OptionsLooks.lua), a row of swatches for each of the seven parts, the
-- last one a colour of your own (the game's colour picker), and three sliders. A change to a look makes "My mix"
-- (Settings/Looks.lua); a dot marks the swatch the look it began as has.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local U = ns.U
local K = ns.Opt
local Logic = ns.Logic
local WHITE, BLACK = C.white, { 0, 0, 0 }

----------------------------------------
-- A colour of your own: the game's picker, worn as you move in it; Cancel and Esc put back what was worn before, a
-- click elsewhere keeps it (the game calls that a Cancel too)
----------------------------------------
local picking -- the picker's own setup table while it is ours

function K.CloseColourPicker()
	local p = picking
	picking = nil
	if p and ColorPickerFrame.swatchFunc == p.swatchFunc then
		ColorPickerFrame:Hide()
	end
end

-- The colour a part shows now, before the sliders (the picker's first one).
local SHOWS = { panel = "panel", gold = "gold", line = "line", btn = "btn", green = "ready", ink = "link" }
local function shown(part)
	local o = Logic.ValidPicks(ns.LookWorn(), Logic.LOOK_DEFAULT)
	if o[part] == "own" then
		return Logic.HexRGB(o.own[part])
	end
	for _, s in ipairs(Logic.LOOK_SLIDERS) do
		o[s.key] = 100
	end
	return Logic.LookJobs(o)[SHOWS[part]]
end

local function pickOwn(part)
	K.CloseColourPicker()
	local before, c = ns.LookState(), shown(part)
	local worn
	local function wear(r, g, b)
		local code = Logic.RGBHex({ r, g, b })
		if code ~= worn then
			worn = code
			ns.SetLookPick(part, "own", code)
			K.Refresh()
		end
	end
	wear(c[1], c[2], c[3])
	local first = worn
	local p = { r = c[1], g = c[2], b = c[3], hasOpacity = false }
	function p.swatchFunc()
		if picking == p then
			wear(ColorPickerFrame:GetColorRGB())
		end
	end
	function p.cancelFunc()
		if picking == p then
			picking = nil
			if worn == first or not IsMouseButtonDown() or ColorPickerFrame:IsMouseOver() then
				ns.RestoreLook(before)
				K.Refresh()
			end
		end
	end
	picking = p
	ColorPickerFrame:SetupColorPickerAndShow(p)
end

----------------------------------------
-- A swatch: one of a part's choices
----------------------------------------
-- Its colours: gold's "several", ready and done, and the page's two are split on the diagonal; quest names are three
-- bands; a dark panel is lit from the top as the panels are; the rest one colour.
local function paint(s, part, choice)
	local o = Logic.ValidPicks(ns.LookWorn(), Logic.LOOK_DEFAULT)
	if choice == "own" and o[part] ~= "own" then
		s.any:Show()
		s.a:Hide()
		s.b:Hide()
		return
	end
	o[part] = choice
	for _, sl in ipairs(Logic.LOOK_SLIDERS) do
		o[sl.key] = 100
	end
	local J = Logic.LookJobs(o)
	local a, b, c = J[part], nil, nil
	if part == "names" then
		a, b, c = K.NameTones(o, J)
	elseif part == "green" then
		a, b = J.ready, J.done
	elseif part == "ink" then
		a, b = J.heads or K.PAGE_INK, J.link
	elseif part == "gold" and choice == "now" then
		a, b = Logic.HexRGB("ffd100"), J.gold
	end
	if part == "panel" then
		local pL, pC, pH = Logic.ToLCH(J.panel)
		local top = Logic.FromLCH(pL + 0.15, pC * 2, pH)
		local k = 1 / 1.3
		s.a:SetColorTexture(1, 1, 1, 1)
		ns.SetGradient(s.a, top, { top[1] + (a[1] - top[1]) * k, top[2] + (a[2] - top[2]) * k, top[3] + (a[3] - top[3]) * k })
	else
		s.a:SetColorTexture(a[1], a[2], a[3], 1)
	end
	s.a:Show()
	if s.any then
		s.any:Hide()
	end
	s.b:SetShown(b ~= nil)
	if b then
		s.b:SetVertexColor(b[1], b[2], b[3])
	end
	if c then
		s.c:SetColorTexture(c[1], c[2], c[3], 1)
	end
end

local function solid(s, layer, sub, size, round)
	local t = s:CreateTexture(nil, layer, nil, sub)
	t:SetSize(U(size), U(size))
	t:SetPoint("CENTER")
	if round then
		K.Round(t, s)
	end
	return t
end

local function swatch(r, part, choice)
	local S = O.chip
	local own = choice == "own"
	local s = CreateFrame("Button", nil, r)
	s:SetSize(U(S.size), U(S.size))
	s.part, s.choice = part, choice
	local inner = S.size - 2 * S.pad
	s.on = solid(s, "BACKGROUND", 3, S.size, own)
	s.on:SetColorTexture(OC.accent[1], OC.accent[2], OC.accent[3], 1)
	s.gap = solid(s, "BACKGROUND", 4, S.size - 2 * S.on, own)
	s.gap:SetColorTexture(OC.window[1], OC.window[2], OC.window[3], 1)
	s.rim = solid(s, "BORDER", 0, inner + 2, own)
	s.a = solid(s, "ARTWORK", 0, inner, own)
	s.b = solid(s, "ARTWORK", 1, inner, own)
	if part == "names" then
		s.b:SetTexture("Interface\\Buttons\\WHITE8X8")
		s.b:SetSize(U(inner), U(inner / 3))
		s.c = solid(s, "ARTWORK", 1, inner)
		s.c:SetSize(U(inner), U(inner / 3))
		s.c:ClearAllPoints()
		s.c:SetPoint("BOTTOM", s.a)
	else
		ns.Media(s.b, "ChipHalf")
	end
	if own then
		s.any = solid(s, "ARTWORK", 2, inner)
		ns.Media(s.any, "ChipAny")
	end
	s.dot = solid(s, "OVERLAY", 0, S.dot, true)
	s.dot:SetColorTexture(OC.accent[1], OC.accent[2], OC.accent[3], 1)
	s.dot:ClearAllPoints()
	s.dot:SetPoint("CENTER", s, "BOTTOM", 0, -U(S.dotY))
	return s
end

-- The look a mix began as has this choice.
local function origin(s)
	local mix = ns.Look() == "mix" and ns.LookMix()
	return mix and mix[s.part] ~= s.choice and Logic.LookPicks(mix.from)[s.part] == s.choice and mix.from or nil
end

local function dress(s)
	local on = ns.LookWorn()[s.part] == s.choice
	s.on:SetShown(on)
	s.gap:SetShown(on)
	local c = on and BLACK or WHITE
	s.rim:SetColorTexture(c[1], c[2], c[3], on and A.swatchOn or s.hot and A.swatchHot or A.swatch)
	s.dot:SetShown(origin(s) ~= nil)
end

local function swatchTip(s)
	local ch = Logic.LookChoice(s.part, s.choice)
	local from = origin(s)
	K.ColourTip(s, ch and ch[2] or "Your own", ch and ch.note or not ch and "Pick any colour" or nil,
		from and Logic.LookName(from) .. " has this one" or nil)
end

----------------------------------------
-- A part's row: its name, what is picked, the swatches
----------------------------------------
local function said(part)
	local o = ns.LookWorn()
	if o[part] ~= "own" then
		return Logic.LookChoice(part, o[part])[2]
	end
	local _, eased = Logic.SafeColor(part, Logic.HexRGB(o.own[part]))
	return eased and "Your own, eased so words stay readable" or "Your own"
end

local function colour(page, spec)
	local S = O.chip
	local r = K.Row(page, spec, O.row.note)
	local note = K.Labels(page, r, spec, O.row.label)
	local part = spec.part
	local keys = {}
	for i, ch in ipairs(part.choices) do
		keys[i] = ch[1]
	end
	local canOwn = not part.noOwn and ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow
	r.chips = {}
	local x = S.r + S.size + S.own + S.gap -- the last choice stands left of the place of your own
	for i = #keys, 1, -1 do
		local s = swatch(r, part.key, keys[i])
		s:SetPoint("RIGHT", -U(x), 0)
		x = x + S.size + S.gap
		r.chips[i] = s
	end
	if canOwn then
		local s = swatch(r, part.key, "own")
		s:SetPoint("RIGHT", -U(S.r), 0)
		r.chips[#keys + 1] = s
	end
	for _, s in ipairs(r.chips) do
		paint(s, s.part, s.choice)
		s:SetScript("OnClick", function(self)
			if self.choice == "own" then
				pickOwn(self.part)
			else
				K.CloseColourPicker()
				ns.SetLookPick(self.part, self.choice)
				K.Refresh()
			end
		end)
		s:SetScript("OnEnter", function(self)
			self.hot = true
			dress(self)
			swatchTip(self)
		end)
		s:SetScript("OnLeave", function(self)
			self.hot = nil
			dress(self)
			GameTooltip_Hide()
		end)
		K.PassHover(r, s)
	end
	function r:Refresh()
		note:SetText(said(part.key))
		for _, s in ipairs(self.chips) do
			if s.choice == "own" or (s.part == "names" and s.choice == "gold") then -- the ones that follow the picks
				paint(s, s.part, s.choice)
			end
			dress(s)
		end
	end
	r:SetScript("OnHide", K.CloseColourPicker) -- another page, or the window shut
	return r
end

K.BUILD.colour = colour

----------------------------------------
-- The page (UI/Options/OptionsPages.lua)
----------------------------------------
function K.ColoursPage()
	local parts, sliders = {}, {}
	for i, p in ipairs(Logic.LOOK_PARTS) do
		parts[i] = { kind = "colour", label = p.name, note = " ", part = p }
	end
	for i, s in ipairs(Logic.LOOK_SLIDERS) do
		sliders[i] = { kind = "slider", label = s.name, note = s.note, min = s.min, max = s.max, step = s.step, unit = "%",
			get = function()
				return ns.LookWorn()[s.key]
			end, set = function(v)
				K.CloseColourPicker()
				ns.SetLookPick(s.key, v)
			end }
	end
	return { name = "Colours", note = "Pick a look, then change any part of it", group = "window", groups = {
		{ t = "Looks", rows = { { kind = "looks" } } },
		{ t = "Each part", rows = parts, side = function()
			local mix = ns.Look() == "mix" and ns.LookMix()
			return mix and ("Began as %s. The dot marks its colour"):format(Logic.LookName(mix.from)) or ""
		end },
		{ t = "Fine tune", rows = sliders },
	} }
end
