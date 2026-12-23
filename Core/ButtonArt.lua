-- Clean Quest Log: the red buttons: Blizzard's three-slice one (ns.RedButton), the square one with a glyph
-- (ns.RedSquare) and the title bar's own (ns.TitleButton). While the look (Core/Paint.lua) leaves the buttons and the
-- gold alone they are the game's art untouched; in any other colour the same shape is drawn from our grey art, tinted:
-- Media/ButtonFace (the body, at half brightness) and Media/ButtonRim (its metal edge), made as it is first needed.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U

local CAP = 20 / 64 -- ButtonFace's and ButtonRim's ends: their share of the texture's width, and of the button's height
local PRESS = L.btnPress -- a pressed glyph's drop

-- A colour at twice its brightness (the face is stored at half).
local function lit(c)
	return math.min(1, 2 * c[1]), math.min(1, 2 * c[2]), math.min(1, 2 * c[3])
end

----------------------------------------
-- Our own art: a face and a rim over a button
----------------------------------------
-- state: "up", "down" or "off" (a greyed button; b.keepRim: its rim stays lit); hot: under the pointer.
local function tintOwn(own, art, state, hot, keepRim)
	local k = 2 * (state == "down" and 0.75 or 1) * (hot and 1.35 or 1)
	local f = art.face
	local r, g, b = f[1] * k, f[2] * k, f[3] * k
	local m = 1
	if state == "off" then
		r, g, b = 0.36, 0.36, 0.36
		m = keepRim and 1 or 0.55
	end
	for _, t in ipairs(own.face) do
		t:SetVertexColor(math.min(1, r), math.min(1, g), math.min(1, b))
	end
	for _, t in ipairs(own.rim) do
		t:SetVertexColor(art.rim[1] * m, art.rim[2] * m, art.rim[3] * m)
	end
end

local function showOwn(own, on)
	for _, set in ipairs({ own.face, own.rim }) do
		for _, t in ipairs(set) do
			t:SetShown(on)
		end
	end
end

local function layer(b, name, sub)
	local t = b:CreateTexture(nil, "BACKGROUND", nil, sub)
	ns.Media(t, name)
	return t
end

-- The whole texture over b (a square button's).
local function ownSquare(b)
	local own = { face = { layer(b, "ButtonFace", 2) }, rim = { layer(b, "ButtonRim", 3) } }
	own.face[1]:SetAllPoints(b)
	own.rim[1]:SetAllPoints(b)
	return own
end

-- A left cap, a middle and a right cap over b, h units high; an end it doesn't have (b.noL, b.noR: the page's bar)
-- has no cap, the middle runs to the edge.
local function ownSlices(b, h)
	local own = {}
	for sub, name in ipairs({ "ButtonFace", "ButtonRim" }) do
		local l, m, r = nil, layer(b, name, sub + 1), nil
		m:SetTexCoord(CAP, 1 - CAP, 0, 1)
		if b.noL then
			m:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		else
			l = layer(b, name, sub + 1)
			l:SetTexCoord(0, CAP, 0, 1)
			l:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
			l:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
			l:SetWidth(U(h * CAP))
			m:SetPoint("TOPLEFT", l, "TOPRIGHT", 0, 0)
		end
		if b.noR then
			m:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
		else
			r = layer(b, name, sub + 1)
			r:SetTexCoord(1 - CAP, 1, 0, 1)
			r:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
			r:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
			r:SetWidth(U(h * CAP))
			m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 0, 0)
		end
		local set = { m }
		set[#set + 1] = l
		set[#set + 1] = r
		own[sub == 1 and "face" or "rim"] = set
	end
	return own
end

-- b's own art as the look needs it (made by `make` the first time): true while it is the one shown.
local function wearOwn(b, make, state, hot, h)
	local art = C.art.btn
	if art and not b.own then
		b.own = make(b, h)
	end
	if b.own then
		if b.ownOn ~= (art ~= nil) then
			b.ownOn = art ~= nil
			showOwn(b.own, b.ownOn)
		end
		if art then
			tintOwn(b.own, art, state, hot, b.keepRim)
		end
	end
	return art ~= nil
end

----------------------------------------
-- The title bar's buttons (the close box, UI/Header/TitleBar.lua; the maximise button, UI/Frame/Mode.lua)
----------------------------------------
-- One of a button's textures (setter "SetNormal", "SetPushed", "SetHighlight" or "SetDisabled") from the atlas when the
-- client has it, else from the file.
function ns.ButtonArt(b, setter, atlas, file)
	if ns.HasAtlas(atlas) then
		b[setter .. "Atlas"](b, atlas)
	elseif b[setter .. "Texture"] then
		b[setter .. "Texture"](b, file)
	end
end

-- b in the look's colours: the game's art, or our own with `glyph` (a Media name, `size` units). Returns set(down, hot).
function ns.TitleArt(b, glyph, size)
	local down, hot = false, false
	local function look()
		local own = wearOwn(b, ownSquare, down and "down" or "up", hot)
		for _, state in ipairs({ "Normal", "Pushed", "Highlight", "Disabled" }) do
			local get = b["Get" .. state .. "Texture"]
			local t = get and get(b)
			if t then
				t:SetAlpha(own and 0 or 1)
			end
		end
		if own and not b.glyph then
			b.glyph = b:CreateTexture(nil, "ARTWORK")
			ns.Media(b.glyph, glyph)
			b.glyph:SetSize(U(size), U(size))
		end
		if b.glyph then
			b.glyph:SetShown(own)
			ns.TintGold(b.glyph)
			b.glyph:SetPoint("CENTER", b, "CENTER", 0, down and -U(PRESS) or 0)
		end
	end
	ns.Paint(look)
	return function(d, h)
		if d ~= down or h ~= hot then
			down, hot = d, h
			if C.art.btn then
				look()
			end
		end
	end
end

-- The same on a button of ours, pressed and lit by the pointer; after its own scripts are set.
function ns.TitleButton(b, glyph, size)
	local set = ns.TitleArt(b, glyph, size)
	local over = false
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
-- Blizzard's red button: 128-RedButton 3-slice, -Pressed / -Disabled, highlight on ADD; gold text, white on hover, grey
-- disabled, 1 down pressed; UIPanelButtonTemplate fallback.
----------------------------------------
local RED = { "128-RedButton-Left", "_128-RedButton-Center", "128-RedButton-Right" }
local RED_HI = "128-RedButton-Highlight"

function ns.RedButtonAtlases()
	local out = { RED_HI }
	for _, base in ipairs(RED) do
		out[#out + 1] = base
		out[#out + 1] = base .. "-Pressed"
		out[#out + 1] = base .. "-Disabled"
	end
	return out
end

local function haveRed()
	for _, name in ipairs(ns.RedButtonAtlases()) do
		if not ns.HasAtlas(name) then
			return false
		end
	end
	return true
end

local function capWidth(h)
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(RED[1])
	if info and info.width and info.height and info.height > 0 and info.width > 0 and info.width < info.height then
		return h * info.width / info.height
	end
	return L.redCap * h / 19.4 -- L.redCap: the cap at height 19.4
end

local function redLook(b)
	local state = (not b.active) and "-Disabled" or (b.pressed and "-Pressed" or "")
	local own = b.slices and wearOwn(b, ownSlices, not b.active and "off" or b.pressed and "down" or "up", b.hover, b.h)
	if b.slices then
		for i, base in ipairs(RED) do
			b.slices[i]:SetAtlas(base .. state)
			b.slices[i]:SetAlpha(own and 0 or 1)
		end
	end
	local c = not b.active and C.grey or (b.hover and C.white or C.gold)
	b.label:SetTextColor(c[1], c[2], c[3])
	b.label:ClearAllPoints()
	b.label:SetPoint("CENTER", b, "CENTER", 0, -ns.U((b.drop or 0) + ((b.pressed and b.active) and 1 or 0)))
	if b.hl then
		b.hl:SetShown(b.active and b.hover and not own)
	end
end

-- w, h in mock units; fontSize defaults to 12; noL, noR: no cap that end (the page's bar). Returns the button; use
-- ns.SetActive(b, on) to enable or grey it.
function ns.RedButton(parent, w, h, text, fontSize, noL, noR)
	local k = L.k
	local b
	if haveRed() then
		b = CreateFrame("Button", nil, parent)
		local cw = capWidth(h)
		local l = b:CreateTexture(nil, "BACKGROUND")
		local c = b:CreateTexture(nil, "BACKGROUND")
		local r = b:CreateTexture(nil, "BACKGROUND")
		l:SetPoint("TOPLEFT")
		l:SetPoint("BOTTOMLEFT")
		l:SetWidth(cw * k)
		r:SetPoint("TOPRIGHT")
		r:SetPoint("BOTTOMRIGHT")
		r:SetWidth(cw * k)
		c:SetPoint("TOPLEFT", l, "TOPRIGHT")
		c:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
		b.slices = { l, c, r }
		local hl = b:CreateTexture(nil, "ARTWORK")
		hl:SetAtlas(RED_HI)
		hl:SetBlendMode("ADD")
		hl:SetAllPoints(b)
		hl:Hide()
		b.hl = hl
	else
		b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
		b.fallback = true
		ns.fallbackButtons = true
	end
	b:SetSize(w * k, h * k)
	b.label = ns.Text(b, fontSize or L.buttons.font, C.gold, nil, "OVERLAY")
	b.label:SetPoint("CENTER")
	b.label:SetText(text or "")
	if b.Text then
		b.Text:SetText("")
	end
	b.active, b.h, b.noL, b.noR = true, h, noL, noR
	b:SetScript("OnEnter", function(self)
		self.hover = true
		redLook(self)
		if self.tip then
			self.tip(self)
		end
	end)
	b:SetScript("OnLeave", function(self)
		self.hover, self.pressed = false, false
		redLook(self)
		if self.tip then
			GameTooltip:Hide()
		end
	end)
	b:SetScript("OnMouseDown", function(self, button) -- pressed only by a button it clicks with (b.right: both)
		if button == "RightButton" and not self.right then
			return
		end
		self.pressed = true
		redLook(self)
	end)
	b:SetScript("OnMouseUp", function(self)
		self.pressed = false
		redLook(self)
	end)
	ns.Paint(function()
		redLook(b)
	end)
	return b
end

function ns.SetActive(b, on)
	on = on and true or false
	if b.active == on and b.looked then -- the 0.1 s poll: nothing changed, nothing to draw
		return
	end
	b.active, b.looked = on, true
	b:SetEnabled(on)
	redLook(b)
end

function ns.SetLabel(b, text)
	if b.labelText ~= text then
		b.labelText = text
		b.label:SetText(text)
	end
end

----------------------------------------
-- The square red button: the close box's red face (Media/RedSquare, 36 of its 64 px) for the cog and the fold button, a
-- gold glyph, brighter on hover (the face again on ADD at 20 %), the glyph 1 px down pressed.
----------------------------------------
local SQUARE = 36 / 64 -- the face's share of its texture

-- box: { w, h, glyph } in mock units; glyph: a Media name (GlyphCog, GlyphMinus, GlyphPlus).
function ns.RedSquare(parent, box, glyph)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(U(box.w), U(box.h))
	local face = b:CreateTexture(nil, "BACKGROUND")
	ns.Media(face, "RedSquare")
	face:SetTexCoord(0, SQUARE, 0, SQUARE)
	face:SetAllPoints(b)
	local hi = b:CreateTexture(nil, "HIGHLIGHT")
	hi:SetAllPoints(b)
	hi:SetBlendMode("ADD")
	local g = b:CreateTexture(nil, "ARTWORK")
	g:SetSize(U(box.glyph), U(box.glyph))
	g:SetPoint("CENTER", b, "CENTER", 0, 0)
	ns.Media(g, glyph)
	b.face, b.glyph = face, g
	b:SetScript("OnMouseDown", function(self)
		self.glyph:SetPoint("CENTER", self, "CENTER", 0, -U(PRESS))
	end)
	b:SetScript("OnMouseUp", function(self)
		self.glyph:SetPoint("CENTER", self, "CENTER", 0, 0)
	end)
	ns.Paint(function()
		local own = wearOwn(b, ownSquare, "up")
		face:SetAlpha(own and 0 or 1)
		ns.TintGold(g)
		-- the hover's light: the face again
		local e, c = own and 1 or SQUARE, own and C.art.btn.face or C.white
		ns.Media(hi, own and "ButtonFace" or "RedSquare")
		hi:SetTexCoord(0, e, 0, e)
		hi:SetVertexColor(lit(c))
		hi:SetAlpha(own and 0.35 or 0.2)
	end)
	return b
end
