-- Clean Quest Log: shared widgets: fonts and art names with fallbacks, the red 3-slice button, tooltips, frame-level
-- helpers and the panel lines (trim rings, inner line).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U

ns.MEDIA = "Interface\\AddOns\\CleanQuestLog\\Media\\"
ns.FRIZ = "Fonts\\FRIZQT__.TTF"
ns.MORPHEUS = "Fonts\\MORPHEUS.TTF"

----------------------------------------
-- Fonts and art: font strings, atlases with fallbacks, Media textures, solid fills
----------------------------------------
-- A font string: Friz (or Morpheus) at the size times k, shadowed 1px 1px 0 black.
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

-- Whether the client has an atlas; asked once per name (lean-down SP5, L13: the client's atlases don't change).
local atlasKnown = {}
function ns.HasAtlas(name)
	if name == nil or not (C_Texture and C_Texture.GetAtlasInfo) then
		return false
	end
	local has = atlasKnown[name]
	if has == nil then
		local ok, info = pcall(C_Texture.GetAtlasInfo, name)
		has = ok and info ~= nil
		atlasKnown[name] = has
	end
	return has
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

-- An icon by name: "Dungeon" or "Raid" is the game's swirl (Interface\Minimap\<name> where the client lacks the atlas),
-- "EliteIcon" the game's group icon (none where the client lacks its atlas: no file of our own), any other name a
-- texture from Media/. Returns true for a swirl, which ns.PlaceSwirl draws.
function ns.SetIcon(tex, name)
	if name == "Dungeon" or name == "Raid" then
		ns.Atlas(tex, name, "Interface\\Minimap\\" .. name)
		return true
	elseif name == "EliteIcon" then
		if not ns.Atlas(tex, "questlog-questtypeicon-group") then
			tex:SetTexture(nil)
		end
		return false
	end
	ns.Media(tex, name)
	return false
end

-- A swirl over the box at (x, y), s square: Layout swirl times s, centred.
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

-- The ready-to-turn-in icon (QUEST_TAG_ATLAS.COMPLETED), set on a texture.
function ns.ReadyIcon(tex)
	local atlas = QUEST_TAG_ATLAS and QUEST_TAG_ATLAS.COMPLETED
	if not ns.Atlas(tex, atlas or "QuestTurnin") then
		tex:SetTexture("Interface\\GossipFrame\\ActiveQuestIcon")
	end
end

-- The one gradient (CO4): vertex colours over tex's own texture from (r1, g1, b1, a1) to (r2, g2, b2, a2), "HORIZONTAL"
-- left to right, "VERTICAL" bottom to top (the client's order). Newer clients take colour objects, older ones
-- SetGradientAlpha. True when either took it: a caller with a flat fallback paints that when not.
function ns.Gradient(tex, orient, r1, g1, b1, a1, r2, g2, b2, a2)
	if CreateColor and pcall(tex.SetGradient, tex, orient, CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2)) then
		return true
	end
	return tex.SetGradientAlpha and pcall(tex.SetGradientAlpha, tex, orient, r1, g1, b1, a1, r2, g2, b2, a2) or false
end

-- A vertical gradient on a texture (the badge's centre, the window's warm / shade); top / bottom: { r, g, b }.
function ns.SetGradient(tex, top, bottom)
	ns.Gradient(tex, "VERTICAL", bottom[1], bottom[2], bottom[3], 1, top[1], top[2], top[3], 1)
end

-- One of a button's textures (setter "SetNormal", "SetPushed", "SetHighlight" or "SetDisabled") from the atlas when the
-- client has it, else from the file: the title bar's close (UI/Header/TitleBar.lua), Map mode's maximise (Mode.lua).
function ns.ButtonArt(b, setter, atlas, file)
	if ns.HasAtlas(atlas) then
		b[setter .. "Atlas"](b, atlas)
	elseif b[setter .. "Texture"] then
		b[setter .. "Texture"](b, file)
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
	redLook(b)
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
	hi:SetAlpha(0.2) -- the hover brightness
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

----------------------------------------
-- GameTooltip helpers (gold keys, white values, grey lines)
----------------------------------------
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

-- Sets a frame's level and gives every descendant its parent's level + 1; a frame with a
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

----------------------------------------
-- Items: the game's modified click (the page's rewards, the chain panel's)
----------------------------------------
local function itemLink(id)
	local get = rawget(_G, "GetItemInfo") or (C_Item and C_Item.GetItemInfo)
	local ok, _, link = pcall(get, id)
	return ok and link or nil
end

-- An item button clicked (self.item): HandleModifiedItemClick, as every item in the game (Shift links it in an open
-- chat box, Ctrl tries it on; a plain click does nothing). An item not loaded yet has no link: with a modifier held it
-- is asked for once and the click finished if it arrives within WAIT seconds.
local asked, WAIT = {}, 2
function ns.ItemClick(self)
	local id, handle = self.item and self.item.itemID, rawget(_G, "HandleModifiedItemClick")
	local link = id and type(handle) == "function" and itemLink(id)
	if link then
		return handle(link)
	end
	local held, now = rawget(_G, "IsModifierKeyDown"), rawget(_G, "GetTime")
	if not (id and type(handle) == "function" and held and held() and now and Item and Item.CreateFromItemID) then
		return
	end
	local first = asked[id] == nil
	asked[id] = now()
	if not first then
		return
	end
	local ok, obj = pcall(Item.CreateFromItemID, Item, id)
	if ok and obj and obj.ContinueOnItemLoad then
		pcall(obj.ContinueOnItemLoad, obj, function()
			local at, l = asked[id], itemLink(id)
			asked[id] = nil
			if l and at and now() - at <= WAIT then
				handle(l)
			end
		end)
	end
end

----------------------------------------
-- Panel lines (the list's and the page's panes)
----------------------------------------
-- A 1-unit line just inside a pane's edges.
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
