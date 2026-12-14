-- Clean Quest Log: Map mode (CQL-session-prompts/29-map-mode/BUILD-PLAN.md, MM1): the mode button, the switch between
-- Lumi's mode (the list, the page and the chain pane) and Map mode, and Map mode's own parts, built the first time it
-- shows: the breadcrumb band over the map, the map's host, the grip between the list and the page, and Blizzard's
-- maximise button. The map is UI/Drawer/Map's, moved into the host; the boxes are Core/Layout/MapMode.lua's.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local U = ns.U

local BOOK = "Interface\\QuestFrame\\UI-QuestLog-BookIcon"
local MAP_ICON = "Interface\\AddOns\\Questie\\Icons\\map_scroll.png"

----------------------------------------
-- The mode
----------------------------------------
-- The mode the window is laid out in ("lumi" until Map mode is first applied).
function ns.InMapMode()
	return F.mode == "map"
end

local function title()
	return ns.InMapMode() and (rawget(_G, "MAP_AND_QUEST_LOG") or "Map & Quest Log") or "Quest Log"
end

----------------------------------------
-- The title bar's buttons: the mode button (both modes), Blizzard's maximise (Map mode)
----------------------------------------
local function modeGlyph()
	local g = F.modeBtn.glyph
	if ns.InMapMode() then
		g:SetTexture(BOOK) -- back to the log
	elseif C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Questie") then
		g:SetTexture(MAP_ICON) -- the page header's Map icon
	else
		ns.Media(g, "ChainLink")
	end
end

local function modeTip(self)
	if ns.InMapMode() then
		ns.Tip(self, "Lumi's mode", { { key = "The list, the quest and the chain pane", dim = true } })
	else
		ns.Tip(self, "Map mode", { { key = "The map beside the list and the quest", dim = true } })
	end
end

function ns.BuildModeButton()
	local f = ns.frame
	local b = ns.RedSquare(f, L.modeBtn, "GlyphCog")
	F.modeBtn = b
	ns.PlaceBox(b, f, L.modeBtn)
	modeGlyph()
	b:SetScript("OnEnter", modeTip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("OnClick", function(self)
		ns.SetMode(ns.InMapMode() and "lumi" or "map")
		if self:IsMouseOver() then
			modeTip(self)
		end
	end)
end

-- What Blizzard's own maximise button does (Blizzard_WorldMap QuestLogOwnerMixin:HandleUserActionMaximizeSelf): the
-- world map, full screen. This window shuts; the map opens on the zone shown here.
local function bigMap()
	local wm = rawget(_G, "WorldMapFrame")
	local ui = F.mapUi
	ns.Hide()
	if wm and type(wm.HandleUserActionMaximizeSelf) == "function" then
		wm:HandleUserActionMaximizeSelf()
	elseif type(rawget(_G, "ToggleWorldMap")) == "function" then
		ToggleWorldMap()
	end
	if ui and wm and wm.SetMapID and wm:IsShown() then
		pcall(wm.SetMapID, wm, ui)
	end
end

local function buildMax(f)
	local b = CreateFrame("Button", nil, f)
	F.maxBtn = b
	local function art(setter, atlas, file)
		if ns.HasAtlas(atlas) then
			b[setter .. "Atlas"](b, atlas)
		elseif b[setter .. "Texture"] then
			b[setter .. "Texture"](b, file)
		end
	end
	art("SetNormal", "RedButton-Expand", "Interface\\Buttons\\UI-Panel-BiggerButton-Up")
	art("SetPushed", "RedButton-Expand-Pressed", "Interface\\Buttons\\UI-Panel-BiggerButton-Down")
	art("SetHighlight", "RedButton-Highlight", "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
	b:SetScript("OnEnter", function(self)
		ns.Tip(self, "Maximise", { { key = "The world map, full screen", dim = true } })
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("OnClick", bigMap)
end

-- The mode button left of the lock; in Map mode the maximise button left of it (Layout modeBtn, mm.max).
function ns.PlaceTitleButtons(dx)
	local f = ns.frame
	if F.modeBtn then
		ns.Place(F.modeBtn, f, L.modeBtn.x + dx, L.modeBtn.y, L.modeBtn.w, L.modeBtn.h)
	end
	if F.maxBtn then
		local X = L.mm.max
		ns.Place(F.maxBtn, f, L.modeBtn.x + dx - X.gap - X.w, L.close.y, X.w, X.h)
	end
end

----------------------------------------
-- The breadcrumbs: World, the continent, the zone (Blizzard's nav bar when the client has it, else a line of text)
----------------------------------------
local function buildBand(f)
	local band = ns.Header(0, 1, f)
	F.mmBand = band
	local nav
	local init = rawget(_G, "NavBar_Initialize")
	if type(init) == "function" then
		local ok, bar = pcall(CreateFrame, "Frame", nil, band, "NavBarTemplate")
		if ok and bar and bar.home and bar.overflow then
			if pcall(init, bar, "NavButtonTemplate", { name = rawget(_G, "WORLD") or "World" }, bar.home, bar.overflow) then
				nav = bar
			else
				bar:Hide()
			end
		end
	end
	F.mmNav = nav
	band.text = ns.Text(band, L.mm.crumb.font, C.gold)
	band.text:SetShown(nav == nil)
end

local function renderCrumbs(ctx)
	local names = ns.MapCrumbs(ctx)
	local key = table.concat(names, "\n")
	if F.mmCrumbKey == key then
		return
	end
	F.mmCrumbKey = key
	local nav = F.mmNav
	if nav then
		NavBar_Reset(nav)
		for i, n in ipairs(names) do
			NavBar_AddButton(nav, { name = n, id = i })
		end
		for _, b in ipairs(nav.navList or {}) do
			b:EnableMouse(false) -- a label of where the map is, not a way round it (yet)
		end
		return
	end
	local world = rawget(_G, "WORLD") or "World"
	F.mmBand.text:SetText(world .. (names[1] and ("  \194\183  " .. table.concat(names, "  \194\183  ")) or ""))
end

----------------------------------------
-- The grip: a gold seam between the list and the page; drag to share the panel's height, double-click for 0.4
----------------------------------------
local function gripLit(g, on)
	g.glow:SetShown(on and true or false)
	g.pill:SetAlpha(on and 1 or L.resize.pill.rest)
end

local function cursorY()
	local _, y = GetCursorPosition()
	return (y or 0) / ns.frame:GetEffectiveScale() / L.k
end

local function applySplit(split)
	if L.SetSplit(split) then
		ns.Relayout()
	end
end

local function gripStep(g)
	local d = g.drag
	if not d then
		return
	end
	local h = d.h0 - (cursorY() - d.y0) -- the cursor up shortens the list
	local lh = L.SplitHeight(h / d.room, d.room)
	if lh ~= d.cur then
		d.cur, d.split = lh, lh / d.room
		applySplit(d.split)
	end
end

local function buildGrip(f)
	local g = CreateFrame("Button", nil, f)
	F.mmGrip = g
	g:EnableMouse(true)
	g.seam = g:CreateTexture(nil, "ARTWORK")
	ns.Media(g.seam, "GoldSeam")
	g.seam:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1) -- turned, as the footer's seam
	g.glow = g:CreateTexture(nil, "OVERLAY")
	ns.Media(g.glow, "GoldSeam")
	g.glow:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1)
	g.glow:SetBlendMode("ADD")
	g.pill = g:CreateTexture(nil, "OVERLAY", nil, 1)
	ns.Media(g.pill, "GripPill")
	g.pill:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1)
	g.pill:SetVertexColor(C.gold[1], C.gold[2], C.gold[3])
	gripLit(g, false)
	g:SetScript("OnEnter", function(self)
		gripLit(self, true)
		ns.Tip(self, "Drag", { { key = "to trade the list's height for the quest's", dim = true },
			{ key = "Double-click for the default", dim = true } })
	end)
	g:SetScript("OnLeave", function(self)
		if not self.drag then
			gripLit(self, false)
		end
		GameTooltip_Hide()
	end)
	g:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then
			return
		end
		local now = GetTime()
		if self.last and now - self.last <= L.resize.double then
			self.last = nil
			ns.SaveMapSplit(nil)
			applySplit(L.mm.grip.split)
			return
		end
		self.last = now
		local B = L.mmBox
		self.drag = { y0 = cursorY(), h0 = B.list, room = B.room, cur = B.list }
		self:SetScript("OnUpdate", gripStep)
	end)
	g:SetScript("OnMouseUp", function(self)
		local d = self.drag
		if not d then
			return
		end
		self:SetScript("OnUpdate", nil)
		self.drag = nil
		if d.split then
			ns.SaveMapSplit(d.split)
		end
		gripLit(self, self:IsMouseOver())
	end)
end

----------------------------------------
-- Building (the first time Map mode shows) and placing
----------------------------------------
local function buildMapMode()
	if F.mmMap then
		return
	end
	local f = ns.frame
	local host = CreateFrame("Frame", nil, f)
	F.mmMap = host
	host:EnableMouse(true)
	local bg = host:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(host)
	bg:SetColorTexture(C.mapBg[1], C.mapBg[2], C.mapBg[3], 1)
	host.note = ns.Text(host, L.head.font, C.headLabel)
	host.note:SetPoint("CENTER", host, "CENTER", 0, 0)
	host.note:SetText("The map needs Questie")
	host.note:Hide()
	buildBand(f)
	buildGrip(f)
	buildMax(f)
	ns.ApplyLevels()
end

-- The map frame into Map mode's host, or back into the chain pane's slot.
local function hostMap(mm)
	local map = F.map
	if not map then
		return
	end
	local parent = mm and F.mmMap or F.mapSlot
	if map:GetParent() ~= parent then
		map:SetParent(parent)
	end
	map:ClearAllPoints()
	map:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
	map:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
	ns.SetTreeLevel(map, parent:GetFrameLevel() + 1)
end

-- Map mode's parts on L.mmBox (Core/Layout/MapMode.lua); nothing in Lumi's mode.
function ns.PlaceMapMode()
	if not (ns.InMapMode() and L.mmBox) then
		return
	end
	local f, B, H, R = ns.frame, L.mmBox, L.head, L.mm.crumb
	ns.PlaceBox(F.mmMap, f, B.map)
	local band = F.mmBand
	ns.PlaceBox(band, f, B.band)
	local cap = B.band.h - H.line
	band.fill:SetHeight(U(cap))
	local x = (B.side == "right") and R.ring or R.pad
	local w = math.min(B.band.w - x - R.padR, 600)
	if F.mmNav then
		ns.Place(F.mmNav, band, x, (cap - R.bar) / 2, w, R.bar)
	end
	ns.Anchor(band.text, "LEFT", band, "TOPLEFT", U(x), -U(cap / 2))
	local G, Z = B.grip, L.mm.grip
	local hit = Z.hit
	ns.Place(F.mmGrip, f, G.x, G.y + G.h / 2 - hit / 2, G.w, hit)
	ns.Place(F.mmGrip.seam, F.mmGrip, 0, (hit - G.h) / 2, G.w, G.h)
	ns.Place(F.mmGrip.glow, F.mmGrip, 0, (hit - G.h) / 2 - 1, G.w, G.h + 2)
	ns.Place(F.mmGrip.pill, F.mmGrip, (G.w - Z.pill.w) / 2, (hit - Z.pill.h) / 2, Z.pill.w, Z.pill.h)
end

----------------------------------------
-- Switching: ns.ApplyMode (the settings' setter calls it, and Boot when Map mode was saved)
----------------------------------------
local function showParts(mm)
	F.pageHead:SetShown(not mm)
	F.mmMap:SetShown(mm)
	F.mmBand:SetShown(mm)
	F.mmGrip:SetShown(mm)
	F.maxBtn:SetShown(mm)
	if F.mapFold then
		F.mapFold:SetShown(not mm)
	end
	if F.mapStripLabel and mm then
		F.mapStripLabel:Hide()
	end
	hostMap(mm)
end

-- Lays the window out in the saved mode; a live switch keeps the window's top-left where it is.
function ns.ApplyMode()
	local f = ns.frame
	if not f then
		return
	end
	local mode = ns.Mode()
	local was = F.mode -- nil until the login's call
	if was == nil and mode == "lumi" then
		F.mode = "lumi"
		return
	end
	if was == mode then
		if mode == "map" then
			L.SetMode("map", { side = ns.MapSide(), split = ns.MapSplit() })
			ns.Relayout()
		end
		return
	end
	if mode == "map" then
		buildMapMode()
		if ns.IsWide() then
			ns.SlideDrawer(false)
		end
	end
	local left, top = f:GetLeft(), f:GetTop()
	F.mode = mode
	if mode == "map" then
		L.SetMode("map", { side = ns.MapSide(), split = ns.MapSplit() })
	else
		L.SetMode("lumi", { widths = ns.Widths(), height = ns.Height() })
	end
	if was ~= nil and left and top then
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		ns.SaveWindowPoint()
	end
	if f.SetTitle then
		f:SetTitle(title())
	end
	showParts(mode == "map")
	modeGlyph()
	F.mmCrumbKey = nil
	ns.ApplyFrameIdeas()
	ns.Relayout()
end

----------------------------------------
-- Rendering: the band over the map (from ns.RenderDrawer, which draws Map mode's map)
----------------------------------------
-- ctx: the map's (nil without a quest or without Questie).
function ns.RenderMapBand(ctx)
	if not ns.InMapMode() then
		return
	end
	F.mmMap.note:SetShown(not ns.Questie.QuestieReady())
	renderCrumbs(ctx)
end
