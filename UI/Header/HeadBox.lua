-- Clean Quest Log: how the list header's buttons and the search's field are drawn (rounds 41, 54 and 60, 21-23 Dec 2026,
-- docs/decisions/header.md): a small dark well with a thin line, bronze while off, lit gold with a soft glow while on. The search
-- glass, All and Ready (Toolbar.lua, Search.lua), your zone's pin, the sort button and "You are here" (UI/List). Sizes: L.here;
-- the art: Media/Here* (tools/make_art.py). And the title bar's red buttons (L.redSquare).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U

local A = {}
ns.HeadBox = A

local WHITE = "Interface\\Buttons\\WHITE8X8"

local function flat(c, a)
	return function()
		return c[1], c[2], c[3], a
	end
end

----------------------------------------
-- The well: dark, a soft shade inside its top, a thin gold line round it, a little light under its foot
----------------------------------------
function A.Well(on)
	local w = { fill = ns.Round(on, "BACKGROUND", 0, "HereWell", 12 / 32),
		edge = ns.Round(on, "BORDER", 0, "HereEdge", 12 / 32), lip = on:CreateTexture(nil, "BACKGROUND") }
	w.lip:SetTexture(WHITE)
	ns.PaintVertex(w.lip, C.boxLip)
	return w
end

-- Over a whole frame w x h, its corners `round` (the art has a quarter of that clear round it).
function A.PlaceWell(well, w, h, round)
	local m = round / 4
	for _, b in ipairs({ well.fill, well.edge }) do
		ns.PlaceRound(b, nil, -m, -m, w + 2 * m, h + 2 * m, 6 * m)
	end
	ns.Place(well.lip, well.fill.on, round, h, w - 2 * round, L.here.lip)
end

----------------------------------------
-- The header's square buttons: the search glass (UI/Header/Search.lua), your zone's pin (ListHere.lua), the sort button (ListSort.lua)
----------------------------------------
-- A Media texture on b (name: nil for none yet), `size` wide and high, its middle b's.
local function art(b, name, size, layer, sub)
	local t = b:CreateTexture(nil, layer, nil, sub)
	if name then
		ns.Media(t, name)
	end
	t:SetSize(U(size), U(size))
	t:SetPoint("CENTER", b, "CENTER", 0, 0)
	return t
end

-- Whether b looks other than it was last drawn: in use (on), under the pointer (b.over), pressed (b.down); or `fresh`.
local function moved(b, on, fresh)
	if not fresh and b.on == on and b.wasOver == b.over and b.wasDown == b.down then
		return false
	end
	b.on, b.wasOver, b.wasDown = on, b.over, b.down
	return true
end

-- Button b as a square, head.ctl wide: the well, what lights it, a press's dark under its icon, the hover's light over all (its own
-- shape: BadgePill's corners, a quarter of it).
function A.Square(b)
	local B, w = L.here.btn, L.head.ctl
	b:SetSize(U(w), U(w))
	b.well = A.Well(b)
	A.PlaceWell(b.well, w, w, B.round)
	b.lights = { art(b, "HereGlow", B.glow, "BACKGROUND", 1), art(b, "BadgePill", w, "BACKGROUND", 2),
		art(b, "HereLight", w, "BACKGROUND", 3) }
	ns.PaintVertex(b.lights[1], C.hereName, B.glowA)
	ns.PaintVertex(b.lights[2], C.hereLit)
	ns.PaintVertex(b.lights[3], C.hereName, B.light)
	b.dark = art(b, "BadgePill", w, "BORDER", 1)
	b.dark:SetVertexColor(0, 0, 0, B.press)
	b.lit = art(b, "BadgePill", w, "ARTWORK", 7)
	b.lit:SetVertexColor(1, 1, 1, B.over)
end

-- Lit (on): a warm light, a gold line and a soft glow round it; off: the tag's dark well. False when it already is so (its
-- icon too, then: A.PaintIcon), unless `fresh`.
function A.PaintSquare(b, on, fresh)
	if not moved(b, on, fresh) then
		return false
	end
	for _, t in ipairs(b.lights) do
		t:SetShown(on)
	end
	for _, t in ipairs(b.well.fill) do
		t:SetShown(not on)
	end
	local c = on and C.hereName or C.hereEdge
	ns.ShadeRound(b.well.edge, function()
		return c[1], c[2], c[3], on and 1 or L.here.btn.edgeA
	end)
	b.lit:SetShown(b.over and not b.down or false)
	b.dark:SetShown(b.down or false)
	return true
end

-- Its gold icon: whole while lit or under the pointer, else greyer and dimmer; a little lower while pressed.
function A.PaintIcon(b, icon)
	A.DimIcon(icon, (b.on or b.over) and 0 or 1)
	icon:SetPoint("CENTER", b, "CENTER", 0, b.down and -U(L.btnPress) or 0)
end

-- k: 0 whole and gold, 1 as an unlit button's.
function A.DimIcon(icon, k)
	local off = L.here.btn.off
	ns.TintGold(icon, 1 + (off.dim - 1) * k)
	local gold = C.art.gold
	icon:SetDesaturation(gold and math.max(gold.grey or 1, off.grey * k) or off.grey * k)
end

-- The pointer over it (b.over) and a press (b.down: by a button it clicks with; b.right: both).
function A.Hover(b, paint, tip)
	local function away(self)
		if self.over or self.down then
			self.over, self.down = nil, nil
			paint(self)
			GameTooltip:Hide()
		end
	end
	b:SetScript("OnEnter", function(self)
		self.over = true
		paint(self)
		tip(self)
	end)
	b:SetScript("OnLeave", away)
	b:SetScript("OnHide", away)
	b:SetScript("OnMouseDown", function(self, button)
		if button ~= "RightButton" or self.right then
			self.down = true
			paint(self)
		end
	end)
	b:SetScript("OnMouseUp", function(self)
		self.down = nil
		paint(self)
	end)
end

----------------------------------------
-- The title bar's buttons (round 76, 24 Dec 2026, docs/decisions/edit-mode.md): Blizzard's red button cut square, as Back and
-- Abandon are: the cog, the lock, the maximise button and the close box, whoever's button each is (UI/Header/TitleBar.lua,
-- UI/Frame/Lock.lua, Mode.lua, MapDockPanel.lua)
----------------------------------------
-- In a look that colours its buttons: our grey art, tinted (ns.WearOwn), and the dark a press lays over it.
local function ownFace(b)
	local w = L.cog.w
	b.ownDark = art(b, "TitleDown", L.redSquare.dark, "BACKGROUND", 2)
	return { face = { art(b, "ButtonFace", w, "BACKGROUND", 1) }, rim = { art(b, "ButtonRim", w, "BACKGROUND", 3) } }
end

-- What lights one in use: a soft glow, a warm light on its red, its rim gold and gold again, added (a rim as bright as its icon).
local function rimLights(b)
	local R = L.redSquare
	local lights = { art(b, "HereGlow", R.glow, "BORDER", 0), art(b, "HereLight", R.warm, "BORDER", 2),
		art(b, "ButtonRim", R.rim, "BORDER", 3), art(b, "ButtonRim", R.rim, "BORDER", 4) }
	lights[4]:SetBlendMode("ADD")
	return lights
end

-- In the look's highlight; `own`: on its own button colour, less warm. A soft gold is added softer and whiter (R.add).
local function paintLights(lights, own)
	local R, c = L.redSquare, C.hereName
	local soft = math.min(1, c[3] * 1.5) * R.add.soft
	for i, a in ipairs({ R.glowA, own and R.warmOwn or R.warmA, 1 }) do
		lights[i]:SetVertexColor(c[1], c[2], c[3], a)
	end
	lights[4]:SetVertexColor(c[1], c[2] * (R.add.g + soft), c[3] * R.add.b, R.add.a - soft)
end

-- Frame b as one, its own art clear, with `glyph` (a Media name, `size` units: b.glyph). Returns set(down, hot). `lights`: one
-- that shows it is in use, its rim gold by b.Light(on) (the cog, the lock).
function A.TitleArt(b, glyph, size, lights)
	local R, w = L.redSquare, L.cog.w
	b:SetSize(U(w), U(w))
	b.up, b.sunk = art(b, "RedUp", R.art, "BACKGROUND", 1), art(b, "RedDown", R.art, "BACKGROUND", 1)
	b.lit = art(b, nil, R.art, "BORDER", 1)
	ns.Atlas(b.lit, "128-RedButton-Exit-Highlight")
	b.lit:SetBlendMode("ADD")
	b.lit:SetAlpha(R.hotA)
	b.lights = lights and rimLights(b) or {}
	b.glyph = art(b, glyph, size, "ARTWORK", 1)
	for _, state in ipairs({ "Normal", "Pushed", "Highlight", "Disabled" }) do
		local get = b["Get" .. state .. "Texture"]
		local t = get and get(b)
		if t then
			t:SetAlpha(0)
		end
	end
	local inUse = false
	local function look(fresh)
		if not moved(b, inUse, fresh) then
			return
		end
		local down = b.down or false
		local hot = b.over and not down or false
		local own = ns.WearOwn(b, ownFace, down and "down" or "up", hot)
		b.up:SetShown(not own and not down)
		b.sunk:SetShown(not own and down)
		b.lit:SetShown(not own and hot)
		if b.ownDark then
			b.ownDark:SetShown(own and down)
		end
		for _, t in ipairs(b.lights) do
			t:SetShown(inUse)
		end
		if inUse then
			paintLights(b.lights, own)
		end
		local by = down and U(R.press) or 0
		ns.TintGold(b.glyph, down and R.dim or 1)
		b.glyph:SetPoint("CENTER", b, "CENTER", by, -by)
	end
	ns.Paint(function()
		look(true)
	end)
	if lights then
		function b.Light(on)
			inUse = on
			look()
		end
	end
	return function(down, hot)
		b.down, b.over = down or nil, hot or nil
		look()
	end
end

-- The same on a button, pressed and lit by the pointer; its own scripts stay (Blizzard's close button's too), so after them.
function A.TitleButton(b, glyph, size, lights)
	local set, over = A.TitleArt(b, glyph, size, lights), false
	for script, down in pairs({ OnMouseDown = true, OnMouseUp = false }) do
		b:HookScript(script, function()
			set(down, over)
		end)
	end
	for script, hot in pairs({ OnEnter = true, OnLeave = false, OnHide = false }) do
		b:HookScript(script, function()
			over = hot
			set(false, over)
		end)
	end
end

----------------------------------------
-- The same at any width, head.ctl high (round 60): All and Ready (UI/Header/Toolbar.lua), the search's field (Search.lua)
----------------------------------------
-- v units as the nearest whole screen pixels (A.pixel: one, from the header's last draw).
function A.Whole(v)
	local px = A.pixel
	return px and math.floor(v / px + 0.5) * px or v
end

-- Frame f unlit: the dark well and its bronze line, following f's size.
function A.Field(f)
	local w, B = A.Well(f), L.here.btn
	local m = B.round / 4
	ns.HangRound(w.fill, m, 6 * m)
	ns.HangRound(w.edge, m, 6 * m)
	w.lip:SetPoint("TOPLEFT", f, "BOTTOMLEFT", U(B.round), 0)
	w.lip:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -U(B.round), 0)
	w.lip:SetHeight(U(L.here.lip))
	ns.Paint(function()
		ns.ShadeRound(w.edge, flat(C.hereEdge, B.edgeA))
	end)
end

-- What lights it: a frame to lay over it, or over a part of it, with the lit square's glow, ground and gold line, and its light
-- `light` strong (nil: none; spread this wide the square's own reads as a gold wash).
function A.Lit(on, light)
	local B, h = L.here.btn, L.head.ctl
	local m = B.round / 4
	local f = CreateFrame("Frame", nil, on)
	local function part(layer, sub, art, cut, out, r, c, a)
		local b = ns.Round(f, layer, sub, art, cut)
		ns.HangRound(b, out, r)
		ns.Paint(function()
			ns.ShadeRound(b, flat(c, a))
		end)
	end
	part("BACKGROUND", 1, "HereGlow", 0.36, (B.glow - h) / 2, 0.36 * B.glow, C.hereName, B.glowA)
	part("BACKGROUND", 2, "BadgePill", 0.25, 0, B.round, C.hereLit, 1)
	if light then
		part("BACKGROUND", 3, "HereLight", 0.46, 0, 0.46 * h, C.hereName, light)
	end
	part("BORDER", 0, "HereEdge", 12 / 32, m, 6 * m, C.hereName, 1)
	return f
end

-- Over a part (button b), under its words: the hover's light, or a press's dark. Made the first time it shows.
function A.PaintVeil(b)
	local B = L.here.btn
	local v = b.down and 0 or 1
	local a = b.down and B.press or b.over and B.over or 0
	if (b.veilA or 0) == a then
		return
	end
	b.veilA = a
	if not b.veil then
		b.veil = ns.Round(b, "BACKGROUND", 0)
		ns.HangRound(b.veil, 0, B.round)
	end
	ns.ShadeRound(b.veil, flat({ v, v, v }, a))
end
