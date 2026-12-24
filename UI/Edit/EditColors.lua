-- Clean Quest Log: Edit mode's colours to pick from (round 68, 24 Dec 2026, docs/decisions/edit-mode.md): a row of swatches for
-- one of the ten kinds (Logic.OWN_COLORS), the theme's own first with a dot in it, then "Your own", which opens the game's
-- colour wheel. Pointing at one shows it on the whole log and its name over the row; a click wears it (Save colours keeps it).
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local OC, A = C.opt, C.optA
local E, K = ns.Edit, ns.Opt
local S = L.edit.sw
local P = K.P
local WHITE = C.white
local hex = Logic.HexRGB

----------------------------------------
-- What there is to pick for a kind
----------------------------------------
-- A theme's ways to colour quest names, as stripes: a quest at your level, a harder one, an easier one.
local NAMES = { game = { "ffd100", "ff8040", "40c040" }, soft = { "eccf87", "e2a067", "86bf78" }, level = { "ffd100", "e6dfcf", "e6dfcf" } }

-- How far apart two colours look (Oklab): what the numbers say of two dark ones is far too little.
local function apart(a, b)
	local aL, aC, aH = Logic.ToLCH(a)
	local bL, bC, bH = Logic.ToLCH(b)
	return math.sqrt((aL - bL) ^ 2 + aC ^ 2 + bC ^ 2 - 2 * aC * bC * math.cos(math.rad(aH - bH)))
end

-- One of the theme part's choices c ({ key, name, colours }).
local function choice(p, c)
	local rgb = {}
	for i, h in ipairs(p.look == "names" and (NAMES[c[1]] or {}) or { c[3], c[4] }) do
		rgb[i] = hex(h)
	end
	return { name = c[2], rgb = rgb[1] and rgb or { ns.ThemeColor("gold") }, part = p.look, v = c[1] }
end

-- Kind p's list ({ name, rgb = its stripes, part and v = what it sets, first = the theme's own }), and which of them is worn (nil:
-- a colour of the player's own).
function E.Choices(p)
	local worn, plain, out = ns.LookWorn(), Logic.LookPicks(ns.Look()), {}
	local own, at = worn.own and worn.own[p.key], nil
	local function put(c, on)
		if #out < (p.keys and S.most or 8) then
			out[#out + 1] = c
			at = on and #out or at
		end
	end
	if p.look then
		local now = worn[p.look]
		put(choice(p, Logic.LookChoice(p.look, plain[p.look])), not own and now == plain[p.look])
		for _, c in ipairs(Logic.LookChoices(p.look)) do
			local on = not own and now == c[1]
			if c[1] ~= plain[p.look] and (on or p.look ~= "names" or c[1] == "game" or c[1] == "soft") then
				put(choice(p, c), on)
			end
		end
	else
		local rgb = ns.ThemeColor(p.keys:match("%S+"))
		put({ rgb = { rgb }, part = p.key }, not own)
	end
	out[1].first, out[1].name = true, "Theme's own"
	local twin, least = nil, S.alike -- the one that is the theme's own again, unless it is the one worn
	for _, s in ipairs(p.look and {} or p.swatches) do
		local far = apart(hex(s[1]), out[1].rgb[1])
		if far < least then
			twin, least = s, far
		end
	end
	for _, s in ipairs(p.swatches or {}) do
		local on = own ~= nil and own == Logic.OwnHex(p.key, s[1])
		if s ~= twin or on then
			put({ name = s[2], rgb = { hex(s[1]) }, part = p.key, v = s[1] }, on)
		end
	end
	return out, at
end

-- What kind p looks like now ({ colours }), its name, and whether it is the theme's own.
function E.ColorNow(p)
	local list, at = E.Choices(p)
	if at then
		return list[at].rgb, list[at].name, at == 1
	end
	return { hex(ns.LookWorn().own[p.key]) }, "Your own", false
end

----------------------------------------
-- A square in one to three stripes
----------------------------------------
function E.Chip(b, size, edge)
	b.stripes = {}
	for i = 1, 3 do
		b.stripes[i] = K.Solid(b, "BACKGROUND", WHITE)
	end
	K.Edge(b, WHITE, edge, nil, nil, "BORDER")
	function b.Fill(rgb)
		for i, t in ipairs(b.stripes) do
			local c = rgb[i]
			t:SetShown(c ~= nil)
			if c then
				local from, to = math.floor((i - 1) * size / #rgb + 0.5), math.floor(i * size / #rgb + 0.5)
				K.Put(t, b, from, 0, to - from, size)
				t:SetColorTexture(c[1], c[2], c[3], 1)
			end
		end
	end
	return b
end

----------------------------------------
-- The game's colour wheel, for a colour of the player's own: the log follows it; Cancel puts back what was there
----------------------------------------
local wheel -- { p, v = the colour it says, fn } while it is open for one of ours

local follow = CreateFrame("Frame") -- once a frame, however often the wheel says it moved
follow:Hide()
follow:SetScript("OnUpdate", ns.Guard("edit colour", function(self)
	self:Hide()
	if wheel then
		ns.SetOwnColor(wheel.p.key, wheel.v)
		K.Refresh()
	end
end))

-- The box is shut, or another colour is picked: the wheel goes, its colour stays.
function E.ShutWheel()
	local frame, was = rawget(_G, "ColorPickerFrame"), wheel
	wheel = nil
	follow:Hide()
	if was and frame and frame:IsShown() and frame.swatchFunc == was.fn then
		frame:Hide()
	end
end

function E.OpenWheel(p)
	local frame = rawget(_G, "ColorPickerFrame")
	if not (frame and frame.SetupColorPickerAndShow) then
		return
	end
	E.ShutWheel()
	local from, was = E.ColorNow(p)[1], ns.LookWorn().own
	was = was and was[p.key]
	local me = { p = p }
	function me.fn()
		local r, g, b = frame:GetColorRGB()
		if wheel ~= me or not me.v and Logic.HexOf({ r, g, b }) == Logic.HexOf(from) then
			return -- as it opens it says the colour it was given
		end
		me.v = Logic.HexOf({ r, g, b })
		follow:Show()
	end
	wheel = me
	frame:SetupColorPickerAndShow({ r = from[1], g = from[2], b = from[3], hasOpacity = false, swatchFunc = me.fn,
		cancelFunc = function()
			if wheel == me then
				wheel = nil
				follow:Hide()
				ns.SetOwnColor(p.key, was)
				K.Refresh()
			end
		end })
end

----------------------------------------
-- The row of swatches
----------------------------------------
local function dress(b)
	K.Recolor(b.ring, OC.accent, b.on and 1 or b.over and A.tileHot or 0)
end

local function swatch(row, i)
	local b = K.Frame("Button", row, (i - 1) * (S.size + S.gap), 0, S.size, S.size)
	E.Chip(b, S.size, S.edge)
	b.ring = K.Edge(b, OC.accent, 0, S.on, S.out)
	local rim, dot = K.Solid(b, "ARTWORK", WHITE, A.seg, 1), K.Solid(b, "ARTWORK", OC.window, 1, 2) -- the theme's own
	for size, t in pairs({ [S.ring] = rim, [S.dot] = dot }) do
		t:SetSize(P(size), P(size))
		t:SetPoint("CENTER")
		K.Round(t, b)
	end
	b.dot = { rim, dot }
	b:SetScript("OnEnter", function(self)
		self.over = true
		dress(self)
		K.Point("try", self.try)
		row.Say(self.pick.name)
	end)
	b:SetScript("OnLeave", function(self)
		self.over = nil
		dress(self)
		K.Point("try", nil)
		row.Say()
	end)
	b:SetScript("OnClick", function(self)
		local c, p = self.pick, row.p
		E.ShutWheel()
		K.Kept()
		if c.part == p.key then
			ns.SetOwnColor(p.key, c.v)
		else
			ns.SetLookPick(c.part, c.v)
		end
		K.Refresh()
	end)
	return b
end

-- For kind p, at x, y in `parent`; says: the words that name the one pointed at, else the one worn, their right edge the caller's.
function E.Swatches(parent, p, x, y, says)
	local row = K.Frame("Frame", parent, x, y, 1, S.size)
	row.p, row.list = p, {}
	if p.keys then
		row.own = K.Button(row, "Your own", 0, 0, S.own, S.size, false, L.edit.box.btn, A.text, function()
			K.Kept()
			E.OpenWheel(p)
		end)
	end
	function row.Say(name)
		says:SetText(name or row.at and row.list[row.at].pick.name or "Your own")
	end
	function row:Refresh()
		local list, at = E.Choices(p)
		for i = 1, math.max(#list, #self.list) do
			local c, b = list[i], self.list[i]
			if c and not b then
				b = swatch(self, i)
				ns.LevelNew(b)
				self.list[i] = b
			end
			b:SetShown(c ~= nil)
			if c then
				b.pick, b.on = c, i == at
				b.try = { look = false, part = c.part, v = c.v }
				b.Fill(c.rgb)
				b.dot[1]:SetShown(c.first or false)
				b.dot[2]:SetShown(c.first or false)
				dress(b)
			end
		end
		self.at = at
		if self.own then
			K.Put(self.own, self, #list * (S.size + S.gap), 0, S.own, S.size)
			K.Recolor(self.own.edges, at and WHITE or OC.accent, at and A.btn or 1)
			K.Ink(self.own.text, at and WHITE or OC.accent, at and A.text or 1)
		end
		local over
		for _, b in ipairs(self.list) do
			over = b.over and b:IsShown() and b.pick.name or over
		end
		row.Say(over)
	end
	return K.Add(row, { label = p.name })
end
