-- Clean Quest Log: shared widgets: fonts and art names with fallbacks, tooltips, frame-level helpers and the panel
-- lines (trim rings, inner line). The buttons: Core/ButtonArt.lua.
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
		ns.PaintText(fs, color) -- the look's colours: Core/Paint.lua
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
-- "DungeonMark" and "RaidMark" the quest log's own, twice as big and with no glow, "PvPBadge" your side's PvP badge, as
-- beside your portrait (no side yet: the free-for-all one), "EliteIcon" the game's group icon (none where the client lacks
-- its atlas: no file of our own), any other a texture from Media/. Returns true for a swirl, which ns.PlaceSwirl draws.
local MARKS = { DungeonMark = "Dungeon", RaidMark = "Raid" }
function ns.SetIcon(tex, name)
	if name == "Dungeon" or name == "Raid" then
		ns.Atlas(tex, name, "Interface\\Minimap\\" .. name)
		return true
	elseif MARKS[name] then
		local atlas = "questlog-questtypeicon-" .. MARKS[name]:lower()
		if not ns.Atlas(tex, atlas .. "-2x") then
			ns.Atlas(tex, atlas, "Interface\\Minimap\\" .. MARKS[name])
		end
		return false
	elseif name == "PvPBadge" then
		local side = UnitFactionGroup and UnitFactionGroup("player")
		tex:SetTexture("Interface\\TargetingFrame\\UI-PVP-" .. ((side == "Alliance" or side == "Horde") and side or "FFA"))
		tex:SetTexCoord(0, 0.625, 0.008, 0.633) -- it fills 40 of the file's 64 px
		return false
	elseif name == "EliteIcon" then
		if not ns.Atlas(tex, "questlog-questtypeicon-group") then
			tex:SetTexture(nil)
		end
		return false
	end
	tex:SetTexCoord(0, 1, 0, 1) -- an atlas's cut, when it was one before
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
local first, last -- one pair for every gradient (the game reads them there and then): a new colour is a whole table of functions
function ns.Gradient(tex, orient, r1, g1, b1, a1, r2, g2, b2, a2)
	if CreateColor then
		first, last = first or CreateColor(1, 1, 1, 1), last or CreateColor(1, 1, 1, 1)
		first:SetRGBA(r1, g1, b1, a1)
		last:SetRGBA(r2, g2, b2, a2)
		if pcall(tex.SetGradient, tex, orient, first, last) then
			return true
		end
	end
	return tex.SetGradientAlpha and pcall(tex.SetGradientAlpha, tex, orient, r1, g1, b1, a1, r2, g2, b2, a2) or false
end

-- A vertical gradient on a texture (the badge's centre, the window's warm / shade); top / bottom: { r, g, b }.
function ns.SetGradient(tex, top, bottom)
	ns.Gradient(tex, "VERTICAL", bottom[1], bottom[2], bottom[3], 1, top[1], top[2], top[3], 1)
end

----------------------------------------
-- GameTooltip helpers (gold keys, white values, grey lines, a line's own colour: `color`)
----------------------------------------
-- At the pointer, or `beside` its owner (to the right of it: what the owner says stays readable).
function ns.Tip(owner, title, lines, beside)
	if beside then
		GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	else
		GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_RIGHT", 16, -18)
	end
	GameTooltip:ClearLines()
	GameTooltip:AddLine(title, 1, 1, 1)
	for _, line in ipairs(lines or {}) do
		local dim = line.dim
		local kr, kg, kb = 1, 0.82, 0
		local vr, vg, vb = 1, 1, 1
		if dim then
			kr, kg, kb, vr, vg, vb = 0.616, 0.616, 0.616, 0.616, 0.616, 0.616
		elseif line.color then
			kr, kg, kb = line.color[1], line.color[2], line.color[3]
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
