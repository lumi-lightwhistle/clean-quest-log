-- Clean Quest Log: Map mode's map is Blizzard's own world map, docked into Map mode's map slot (the user's Option B,
-- docs/decisions.md "Map mode: the map is Blizzard's own"). Questie's pins, Blizzard's markers, zoom and drag all come
-- from the game. Nothing of the game's is hooked or replaced; the dock only moves and sizes WorldMapFrame:
--   opening    C_Map.OpenWorldMap (the game's own WORLD_MAP_OPEN runs it, so the map's state is never ours), with
--              the CVars miniWorldMap 1 and questLogOpen 0 held until it shows (the windowed map, no quest panel);
--   placing    anchors, size, strata and hit insets: the canvas fills L.mmBox.map, Blizzard's nav bar sits in the
--              crumbs' band, the map's own border, title and side-panel toggle hidden (all put back on release);
--   a pick     the quest's map through C_Map.OpenWorldMap: the whole zone; the user zooms and drags it themselves.
--              Never zoomed from here: a scale written by add-on code taints the canvas for the session (the game's
--              own zoom reset reads it before writing; checked in game 14 Dec), and pins acquired in combat then call
--              SetPassThroughButtons tainted. Nor minimised or maximised, nor its quest panel shut from here (same
--              reason). The game opens it as it was last shown (it reads miniWorldMap and questLogOpen only on its
--              first show after a login), so it docks windowed or maximised (the full-screen blackout hidden); with
--              its quest panel showing it is left in its own place with a note (D.note "away") until the panel shuts.
-- Kept from the game: Esc shuts the map and this window together; M maximises it (this window steps aside); a map
-- the game shuts while the window shows leaves a note to open it again. In combat the window never shows or hides the
-- map itself (HideUIPanel is refused then): closing the window leaves Blizzard's map open in its own place.
-- This file: whether the map can dock, the CVars, the game's way to set the map, docking and putting it back; the
-- focus, the opening, the watch and the render are UI/Frame/MapDockWatch.lua's.
-- Without WorldMapFrame / C_Map.OpenWorldMap, or when the map won't open, the slot says so (D.Note).
local _, ns = ...
local L = ns.Layout
local F = ns.F

local D = {}
ns.MapDock = D

-- Blizzard_WorldMap: the title band over the canvas (TITLE_CANVAS_SPACER_FRAME_HEIGHT) and the scroll container's
-- insets in the frame (left, right, bottom).
D.SPACER, D.IN_L, D.IN_R, D.IN_B = 67, 2, 3, 2
D.WAIT = 1.5 -- seconds the game may take to open the map before the slot gives up (its note)

function D.Map()
	return rawget(_G, "WorldMapFrame")
end

function D.QuestPanel()
	return rawget(_G, "QuestMapFrame")
end

----------------------------------------
-- Can the map dock: the client's map and the way to open it
----------------------------------------
function D.Can()
	local w = D.Map()
	if D.broken or not (w and w.ScrollContainer and w.GetMapID and C_Map and C_Map.OpenWorldMap) then
		return false
	end
	local rules, E = rawget(_G, "C_GameRules"), rawget(_G, "Enum")
	if rules and rules.IsGameRuleActive and E and E.GameRule and E.GameRule.WorldMapDisabled then
		if rules.IsGameRuleActive(E.GameRule.WorldMapDisabled) then
			return false
		end
	end
	return true
end

-- True while the map is docked, or opening to dock.
function D.Busy()
	return D.saved ~= nil or D.opening ~= nil
end

function D.Docked()
	return D.saved ~= nil
end

----------------------------------------
-- The CVars held while the game opens the map
----------------------------------------
local HELD = { miniWorldMap = "1", questLogOpen = "0" }

function D.HoldCVars()
	if D.cvars then
		return
	end
	D.cvars = {}
	for k, v in pairs(HELD) do
		D.cvars[k] = GetCVar(k)
		SetCVar(k, v)
	end
end

function D.FreeCVars()
	local saved = D.cvars
	D.cvars = nil
	if saved then
		for k, v in pairs(saved) do
			SetCVar(k, v)
		end
	end
end

----------------------------------------
-- Setting the map: always the game's own way in
----------------------------------------
-- The map the game shows for uiMapID (nil: the player's), set by the game's WORLD_MAP_OPEN on its way.
function D.SecureMap(ui)
	if ui then
		C_Map.OpenWorldMap(ui)
	else
		C_Map.OpenWorldMap()
	end
end

-- A map other than ui, for setting ui afresh (the game rebuilds its zoom levels and resets the view on a change).
local function another(ui)
	local info = ui and C_Map.GetMapInfo and C_Map.GetMapInfo(ui)
	local p = info and info.parentMapID
	if p and p ~= 0 and p ~= ui then
		return p
	end
	return ui == 947 and 946 or 947 -- Azeroth, else the cosmic map
end

-- The game sets ui again from another map: its own zoom levels for the docked size (a resize alone doesn't make them).
function D.Refresh(ui)
	local w = D.Map()
	ui = ui or (w and w:GetMapID())
	if not ui then
		return
	end
	D.SecureMap(another(ui))
	D.SecureMap(ui)
end

----------------------------------------
-- Docking: where the map goes, and putting it back
----------------------------------------
local function points(f)
	local t = {}
	for i = 1, f:GetNumPoints() do
		t[i] = { f:GetPoint(i) }
	end
	return t
end

local function setPoints(f, t)
	f:ClearAllPoints()
	for _, p in ipairs(t) do
		f:SetPoint(unpack(p))
	end
end

-- The parts of the map's own window hidden while docked: its border (title, portrait, buttons), its backdrop, the
-- side-panel toggle and the maximised map's full-screen blackout.
local function chrome(w)
	local b = w.BorderFrame
	return b, b and b.Bg, w.SidePanelToggle, w.BlackoutFrame
end

function D.Maxed(w)
	return w.IsMaximized and w:IsMaximized() and true or false
end

-- The map's size and place for the slot: the canvas exactly over F.mmMap (in the map's own units).
local function geometry(w, host)
	local k = host:GetEffectiveScale() / w:GetEffectiveScale()
	return host:GetWidth() * k + D.IN_L + D.IN_R, host:GetHeight() * k + D.SPACER + D.IN_B
end

function D.Place(w)
	local host = F.mmMap
	local width, height = geometry(w, host)
	w:ClearAllPoints()
	w:SetPoint("TOPLEFT", host, "TOPLEFT", -D.IN_L, D.SPACER)
	w:SetSize(width, height)
	D.size = { width, height }
	local nav, slot = w.NavBar, F.mmCrumbSlot
	if nav and slot then
		nav:ClearAllPoints()
		nav:SetPoint("TOPLEFT", slot, "TOPLEFT", 0, 0)
		nav:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", 0, 0)
	end
end

-- Takes the shown map into the slot: what it had is kept for D.Release.
function D.Dock(w)
	local b, bg, toggle, black = chrome(w)
	D.saved = {
		points = points(w), w = w:GetWidth(), h = w:GetHeight(), strata = w:GetFrameStrata(),
		hit = { w:GetHitRectInsets() }, nav = w.NavBar and points(w.NavBar), max = D.Maxed(w),
		border = b and b:IsShown(), bg = bg and bg:IsShown(), toggle = toggle and toggle:IsShown(),
		black = black and black:IsShown(),
	}
	w:SetFrameStrata("HIGH") -- over this window's panes; the panes meant to cover it go higher (ns.OverMap)
	w:SetHitRectInsets(0, 0, D.SPACER, 0) -- the band over the canvas takes no clicks from the title bar
	if b then
		b:Hide()
	end
	if bg then
		bg:Hide()
	end
	if toggle then
		toggle:Hide()
	end
	if black then
		black:Hide()
	end
	D.Place(w)
end

-- The map as it was: its place, size, strata, border and nav bar. The map stays shown or shut as it is. asIs: the game
-- has just placed and sized it for a state of its own (maximised, its quest panel): that place and size stay.
function D.Release(asIs)
	local s, w = D.saved, D.Map()
	D.saved, D.size = nil, nil
	ns.MapMarks.Clear(true) -- our marks on the map go with it (UI/Frame/MapMarks.lua)
	if not (s and w) then
		return
	end
	if not asIs then
		setPoints(w, s.points)
		w:SetSize(s.w, s.h)
	end
	w:SetFrameStrata(s.strata)
	w:SetHitRectInsets(unpack(s.hit))
	if s.nav and w.NavBar then
		setPoints(w.NavBar, s.nav)
	end
	local b, bg, toggle, black = chrome(w)
	if black and s.black and D.Maxed(w) then
		black:Show()
	end
	if b and s.border then
		b:Show()
	end
	if bg and s.bg then
		bg:Show()
	end
	if toggle and s.toggle then
		toggle:Show()
	end
end
