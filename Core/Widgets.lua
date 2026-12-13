-- Clean Quest Log: shared widgets: fonts and art names with fallbacks, the red 3-slice button, tooltips, frame-level
-- helpers and the panel lines (trim rings, inner line) (PLAN.md 4.1, 4.9, 4.14).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U
local max, min = math.max, math.min

ns.MEDIA = "Interface\\AddOns\\CleanQuestLog\\Media\\"
ns.FRIZ = "Fonts\\FRIZQT__.TTF"
ns.MORPHEUS = "Fonts\\MORPHEUS.TTF"

------------------------------------------------------------------------------------------------------------------------
-- Fonts and art: font strings in the mock's style, atlases with fallbacks, Media textures, solid fills
------------------------------------------------------------------------------------------------------------------------
-- A font string in the mock's style: Friz (or Morpheus) at the mock's size times k, CSS text-shadow 1px 1px 0 #000.
function ns.Text(parent, size, color, family, layer, shadow)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY")
	ns.SetFontSize(fs, size, family)
	if shadow ~= false then
		fs:SetShadowOffset(1, -1)
		fs:SetShadowColor(0, 0, 0, 1)
	else
		fs:SetShadowOffset(0, 0)
	end
	if color then
		fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
	end
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	return fs
end

function ns.SetFontSize(fs, size, family)
	if not fs:SetFont(family or ns.FRIZ, size * L.k, "") then
		fs:SetFont(ns.FRIZ, size * L.k, "")
	end
end

function ns.HasAtlas(name)
	if not (C_Texture and C_Texture.GetAtlasInfo) then
		return false
	end
	local ok, info = pcall(C_Texture.GetAtlasInfo, name)
	return ok and info ~= nil
end

-- Set an atlas, or a fallback file when the client lacks it. Returns true when the atlas was used.
function ns.Atlas(tex, atlas, fallback)
	if atlas and ns.HasAtlas(atlas) and tex:SetAtlas(atlas) ~= false then
		return true
	end
	if fallback then
		tex:SetTexture(fallback)
	end
	return false
end

function ns.Media(tex, name)
	tex:SetTexture(ns.MEDIA .. name)
end

-- An icon by name: "Dungeon" or "Raid" is the game's swirl (the user's yes, 13 Dec 2026: the atlas the world map and
-- the dungeon journal draw replaced Media/DungeonIcon.tga everywhere; Interface\Minimap\<name> where the client lacks
-- the atlas), any other name a texture from Media/. Returns true for a swirl, which ns.PlaceSwirl draws.
function ns.SetIcon(tex, name)
	if name == "Dungeon" or name == "Raid" then
		ns.Atlas(tex, name, "Interface\\Minimap\\" .. name)
		return true
	end
	ns.Media(tex, name)
	return false
end

-- A swirl over the box at (x, y), s square (units in parent): Layout swirl times s, centred on the box (its art fills
-- only the atlas's middle).
function ns.PlaceSwirl(tex, parent, x, y, s)
	local b = s * ns.Layout.swirl
	ns.Place(tex, parent, x - (b - s) / 2, y - (b - s) / 2, b, b)
end

-- A solid colour texture (WHITE8X8 tinted).
function ns.Solid(parent, layer, r, g, b, a, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetColorTexture(r, g, b, a or 1)
	return t
end

-- The ready-to-turn-in icon (QUEST_TAG_ATLAS.COMPLETED, the mock's "?"), set on a texture.
function ns.ReadyIcon(tex)
	local atlas = QUEST_TAG_ATLAS and QUEST_TAG_ATLAS.COMPLETED
	if not ns.Atlas(tex, atlas or "QuestTurnin") then
		tex:SetTexture("Interface\\GossipFrame\\ActiveQuestIcon")
	end
end

-- A vertical gradient on a texture (the badge's centre, the window's warm / shade).
function ns.SetGradient(tex, top, bottom)
	-- top / bottom: { r, g, b } multipliers. Newer clients take colour objects, older ones numbers.
	local ok = false
	if CreateColor then
		ok = pcall(tex.SetGradient, tex, "VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], 1),
			CreateColor(top[1], top[2], top[3], 1))
	end
	if not ok then
		pcall(tex.SetGradient, tex, "VERTICAL", bottom[1], bottom[2], bottom[3], top[1], top[2], top[3])
	end
end

------------------------------------------------------------------------------------------------------------------------
-- Blizzard's red button (PLAN.md 4.9): 128-RedButton 3-slice, -Pressed / -Disabled, highlight on ADD; text 12 gold,
-- white on hover, grey disabled, 1 down when pressed. Fallback UIPanelButtonTemplate when an atlas is missing.
------------------------------------------------------------------------------------------------------------------------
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
	return L.redCap * h / L.buttons.h
end
ns.RedCap = capWidth

local function redLook(b)
	local state = (not b.active) and "-Disabled" or (b.pressed and "-Pressed" or "")
	if b.slices then
		for i, base in ipairs(RED) do
			b.slices[i]:SetAtlas(base .. state)
		end
	end
	local c = not b.active and ns.C.grey or (b.hover and ns.C.white or ns.C.gold)
	b.label:SetTextColor(c[1], c[2], c[3])
	b.label:ClearAllPoints()
	b.label:SetPoint("CENTER", b, "CENTER", 0, (b.pressed and b.active) and -1 * L.k or 0)
	if b.hl then
		b.hl:SetShown(b.active and b.hover)
	end
end

-- w, h in mock units; fontSize defaults to 12. Returns the button; use ns.SetActive(b, on) to enable or grey it.
function ns.RedButton(parent, w, h, text, fontSize)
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
	b.label = ns.Text(b, fontSize or L.buttons.font, ns.C.gold, nil, "OVERLAY")
	b.label:SetPoint("CENTER")
	b.label:SetText(text or "")
	if b.Text then
		b.Text:SetText("")
	end
	b.active = true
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
	b:SetScript("OnMouseDown", function(self)
		self.pressed = true
		redLook(self)
	end)
	b:SetScript("OnMouseUp", function(self)
		self.pressed = false
		redLook(self)
	end)
	redLook(b)
	return b
end

function ns.SetActive(b, on)
	on = on and true or false
	b.active = on
	b:SetEnabled(on)
	redLook(b)
end

function ns.SetLabel(b, text)
	b.label:SetText(text)
end

------------------------------------------------------------------------------------------------------------------------
-- The square red button (header-ux round 2: one button face for the cog and the fold button): the close box's own
-- red face (Media/RedSquare, cut from the game, 36 of its 64 px), a gold glyph in the middle, brighter under the
-- mouse (the mock's brightness 1.2: the face again on ADD at 20 %), the glyph 1 px down while pressed.
------------------------------------------------------------------------------------------------------------------------
local SQUARE = 36 / 64 -- the face's share of its texture

-- box: { w, h, glyph } in mock units; glyph: a Media name (GlyphCog, GlyphMinus, GlyphPlus).
function ns.RedSquare(parent, box, glyph)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(ns.U(box.w), ns.U(box.h))
	local face = b:CreateTexture(nil, "BACKGROUND")
	ns.Media(face, "RedSquare")
	face:SetTexCoord(0, SQUARE, 0, SQUARE)
	face:SetAllPoints(b)
	local hi = b:CreateTexture(nil, "HIGHLIGHT")
	ns.Media(hi, "RedSquare")
	hi:SetTexCoord(0, SQUARE, 0, SQUARE)
	hi:SetAllPoints(b)
	hi:SetBlendMode("ADD")
	hi:SetAlpha(0.2) -- alpha: the mock's brightness(1.2) on hover
	local g = b:CreateTexture(nil, "ARTWORK")
	g:SetSize(ns.U(box.glyph), ns.U(box.glyph))
	g:SetPoint("CENTER", b, "CENTER", 0, 0)
	ns.Media(g, glyph)
	b.face, b.glyph = face, g
	b:SetScript("OnMouseDown", function(self)
		self.glyph:SetPoint("CENTER", self, "CENTER", 0, -ns.U(0.556))
	end)
	b:SetScript("OnMouseUp", function(self)
		self.glyph:SetPoint("CENTER", self, "CENTER", 0, 0)
	end)
	return b
end

------------------------------------------------------------------------------------------------------------------------
-- GameTooltip helpers (the mock's .tip: gold keys, white values, grey .d lines)
------------------------------------------------------------------------------------------------------------------------
function ns.Tip(owner, title, lines)
	GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_RIGHT", 16, -18)
	GameTooltip:ClearLines()
	GameTooltip:AddLine(title, 1, 1, 1)
	for _, line in ipairs(lines or {}) do
		local dim = line.dim
		local kr, kg, kb = 1, 0.82, 0
		local vr, vg, vb = 1, 1, 1
		if dim then
			kr, kg, kb, vr, vg, vb = 0.616, 0.616, 0.616, 0.616, 0.616, 0.616
		end
		if line.value then
			GameTooltip:AddDoubleLine(line.key, line.value, kr, kg, kb, vr, vg, vb)
		else
			GameTooltip:AddLine(line.key, kr, kg, kb)
		end
	end
	GameTooltip:Show()
end

-- Every region and child of a frame, recursively, for level and input passes.
function ns.Descendants(frame, out)
	out = out or {}
	for _, child in ipairs({ frame:GetChildren() }) do
		out[#out + 1] = child
		ns.Descendants(child, out)
	end
	return out
end

-- Sets a frame's level and gives every descendant its parent's level + 1 (PLAN.md 4.3 ApplyLevels); a frame with a
-- `raise` (a scroll thumb's grip, ns.ThumbDrag) gets its parent's level + raise instead.
function ns.SetTreeLevel(frame, level)
	if frame.raise then
		level = level - 1 + frame.raise
	end
	frame:SetFrameLevel(level)
	for _, child in ipairs({ frame:GetChildren() }) do
		ns.SetTreeLevel(child, level + 1)
	end
end

------------------------------------------------------------------------------------------------------------------------
-- The slim pixel scroll (the page's and the drawer's): no scroll frame, the content moved by whole units
------------------------------------------------------------------------------------------------------------------------
-- content sits in area (H tall) moved up by off, clamped to the content's total height; the thumb (and its track,
-- when given) is drawn when the content overflows, with its grip (ns.ThumbDrag, App/Lifecycle.lua) when it has one. Returns the clamped
-- offset for its owner to keep.
function ns.SlimScroll(content, area, thumb, track, off, total, H)
	local maxOff = max(0, total - H)
	off = max(0, min(off or 0, maxOff))
	content:ClearAllPoints()
	content:SetPoint("TOPLEFT", area, "TOPLEFT", 0, U(off))
	if maxOff > 0 then
		local th = max(L.thumb.minH, H * H / total)
		local top = off / maxOff * (H - th)
		thumb:ClearAllPoints()
		thumb:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, -U(top))
		thumb:SetHeight(U(th))
		thumb:Show()
		if track then
			track:Show()
		end
	else
		thumb:Hide()
		if track then
			track:Hide()
		end
	end
	ns.ShowGrip(thumb, maxOff > 0)
	return off
end

------------------------------------------------------------------------------------------------------------------------
-- Panel lines (the list's and the page's panes)
------------------------------------------------------------------------------------------------------------------------
-- Three 1-unit rings outside a pane (the trim idea): black, #9a7a44, black .65 (box-shadow spreads 1, 2, 3). skip:
-- "left" or "right", the side left out: a pane flush with the window's frame would draw them over its border (the
-- list's left side did, 13 Dec 2026: the user's screenshot).
function ns.TrimRings(pane, skip)
	local rings = {}
	local colours = { { 0, 0, 0, 1 }, { C.trim[1], C.trim[2], C.trim[3], 1 }, { 0, 0, 0, 0.65 } }
	for d, c in ipairs(colours) do
		local o, i = U(d), U(d - 1)
		local function band(p1, x1, y1, p2, x2, y2)
			local t = pane:CreateTexture(nil, "BACKGROUND", nil, -8)
			t:SetColorTexture(c[1], c[2], c[3], c[4])
			t:SetPoint("TOPLEFT", pane, p1, x1, y1)
			t:SetPoint("BOTTOMRIGHT", pane, p2, x2, y2)
			rings[#rings + 1] = t
		end
		local l, r = skip == "left" and 0 or o, skip == "right" and 0 or o -- the top and bottom stop at a skipped side
		band("TOPLEFT", -l, o, "TOPRIGHT", r, i) -- top
		band("BOTTOMLEFT", -l, -i, "BOTTOMRIGHT", r, -o) -- bottom
		if skip ~= "left" then
			band("TOPLEFT", -o, i, "BOTTOMLEFT", -i, -i) -- left
		end
		if skip ~= "right" then
			band("TOPRIGHT", i, i, "BOTTOMRIGHT", o, -i) -- right
		end
	end
	return rings
end

-- A 1-unit line just inside a pane's edges (CSS inset 0 0 0 1px).
function ns.InnerLine(pane, r, g, b, a, layer, sub)
	local out = {}
	local w = U(1)
	local function line(p1, p2, horiz)
		local t = pane:CreateTexture(nil, layer or "OVERLAY", nil, sub)
		t:SetColorTexture(r, g, b, a)
		t:SetPoint(p1)
		t:SetPoint(p2)
		if horiz then
			t:SetHeight(w)
		else
			t:SetWidth(w)
		end
		out[#out + 1] = t
	end
	line("TOPLEFT", "TOPRIGHT", true)
	line("BOTTOMLEFT", "BOTTOMRIGHT", true)
	line("TOPLEFT", "BOTTOMLEFT", false)
	line("TOPRIGHT", "BOTTOMRIGHT", false)
	return out
end
