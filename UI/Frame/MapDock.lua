-- Clean Quest Log: Map mode's map is Blizzard's own world map, docked into Map mode's map slot (the user's Option B,
-- docs/decisions.md "Map mode: the map is Blizzard's own"). Questie's pins, Blizzard's markers, zoom and drag all come
-- from the game. Nothing of the game's is hooked or replaced; the dock only moves and sizes WorldMapFrame:
--   opening    C_Map.OpenWorldMap (the game's own WORLD_MAP_OPEN runs it, so the map's state is never ours), with
--              the CVars miniWorldMap 1 and questLogOpen 0 held until it shows (the windowed map, no quest panel);
--              then set again only when the game's view doesn't fit the slot already (UI/Frame/MapDockOnce.lua);
--   placing    anchors, scale (the window's), size, strata and hit insets: the canvas fills L.mmBox.map,
--              Blizzard's nav bar and filter button sit in the crumbs' band, the map's own border, title and
--              side-panel toggle hidden (all put back on release);
--   layering   the map and its filter button (HIGH by its template) in this window's strata, raised after the
--              window and before the layer over the map: one stack with the window (ns.Stack, UI/Frame/Window.lua),
--              so another window covers all of it or none (the user, 14 Dec 2026);
--   a pick     the quest's map through C_Map.OpenWorldMap: the whole zone; the user zooms and drags it themselves.
--              Never zoomed from here: a scale written by add-on code taints the canvas for the session (the game's
--              own zoom reset reads it before writing; checked in game 14 Dec), and pins acquired in combat then call
--              SetPassThroughButtons tainted. Nor minimised or maximised, nor its quest panel shut from here (same
--              reason). The game opens it as it was last shown (it reads miniWorldMap and questLogOpen only on its
--              first show after a login), so it docks windowed or maximised (the full-screen blackout hidden). With
--              its quest panel open (a tracker's request, App/Redirect.lua) it docks all the same: the panel is
--              parked out of sight while docked (UI/Frame/MapDockPanel.lua), never shut from here.
-- Kept from the game: Esc shuts the map and this window together, in one press (App/Keys.lua); M maximises it (this window steps aside), or with a windowed map shuts it;
-- a map the game shuts (M, a panel) takes the window with it, as one piece. In combat the window never shows or hides the
-- map itself (HideUIPanel is refused then): closing the window leaves Blizzard's map open in its own place, its quest
-- panel still parked, and shuts it once combat ends.
-- This file: whether the map can dock, the CVars, the game's way to set the map, docking and putting it back (and
-- away and back again for a pick, D.Cycle); the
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
D.HELD = HELD -- read at load by Settings/Settings.lua (a /reload while they were held)

function D.HoldCVars()
	if D.cvars then
		return
	end
	D.cvars = {}
	for k, v in pairs(HELD) do
		D.cvars[k] = GetCVar(k)
		SetCVar(k, v)
	end
	ns.SaveHeldCVars(D.cvars) -- a /reload before the map shows: put back at the next load
end

function D.FreeCVars()
	local saved = D.cvars
	D.cvars = nil
	if saved then
		for k, v in pairs(saved) do
			SetCVar(k, v)
		end
		ns.SaveHeldCVars(nil)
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

-- The player's own map, for the window opened on the list (the user, 17 Dec 2026: where the character is now, not
-- the last quest's or the last browsed map): the best map for the player that has art, walking up its parents as the
-- game's own open does (MapUtil.GetDisplayableMapForPlayer); none (an instance with no map here): ui nil, the game's
-- own pick (C_Map.OpenWorldMap with no map: its OnShow shows the player's map, else its fallback).
function D.PlayerView()
	local ui = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	for _ = 1, 8 do -- a map's parents: a few levels at most
		if not ui or ui == 0 then
			break
		end
		if not C_Map.MapHasArt or C_Map.MapHasArt(ui) then
			return { ui = ui }
		end
		local info = C_Map.GetMapInfo(ui)
		ui = info and info.parentMapID
	end
	return { ui = nil }
end

-- A map other than ui, for setting ui afresh (the game rebuilds its zoom levels and resets the view on a change): its
-- parent, but not a world map's (the cosmic map, 946, which Forever lacks: setting it errors in the game's canvas, in
-- game 16 Dec 2026), else Azeroth, else Eastern Kingdoms.
local WORLD = 1 -- Enum.UIMapType.World

local function another(ui)
	local info = C_Map.GetMapInfo and C_Map.GetMapInfo(ui)
	local p = info and info.mapType ~= WORLD and info.parentMapID
	if p and p ~= 0 and p ~= ui then
		return p
	end
	return ui == 947 and 1415 or 947
end

-- The game's zoom levels and view for ui at the docked size (a resize alone doesn't make them): none set when its view
-- is already that (D.Fits: UI/Frame/MapDockOnce.lua), one when it shows another map (a change of map makes them), two
-- when it shows ui with an older view (another map first).
function D.Refresh(ui)
	local w = D.Map()
	ui = ui or (w and w:GetMapID())
	if not ui then
		return
	end
	local shown = w:GetMapID()
	if shown == ui and D.Fits(w, ui) then
		return
	end
	if shown == ui then
		D.SecureMap(another(ui))
	end
	D.SecureMap(ui)
end

----------------------------------------
-- Docking: where the map goes, and putting it back
----------------------------------------
-- A frame's anchors as it has them, each { point, relativeTo, relativePoint, x, y } (also for the parked frames,
-- MapDockPanel.lua).
function D.Points(f)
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

-- The nav bar's dressing: its inset border (WorldMapNavBarTemplate's, 3 out at its sides and foot), its tiled
-- background and its bevelled overlay (NavBarTemplate's): hidden while docked, so only the crumbs themselves sit in
-- the band, on the header's own fill (the user, 15 Dec 2026: "just the inner bit", "without the extra stuff around
-- it"); each shown again on release if it was.
local BEZEL = { "InsetBorderBottomLeft", "InsetBorderBottomRight", "InsetBorderBottom", "InsetBorderLeft",
	"InsetBorderRight", "overlay" }

local function bezel(nav, shown)
	local was = {}
	if not nav then
		return was
	end
	local parts = {}
	for _, key in ipairs(BEZEL) do
		parts[key] = nav[key]
	end
	for _, r in ipairs({ nav:GetRegions() }) do
		if r:GetDrawLayer() == "BACKGROUND" then
			parts.bg = r
		end
	end
	for key, t in pairs(parts) do
		was[key] = t:IsShown()
		t:SetShown(shown and shown[key] or false)
	end
	return was
end

function D.Maxed(w)
	return w.IsMaximized and w:IsMaximized() and true or false
end

-- The map's scale while docked: the window's (its Scale setting), so the slot is the game's own canvas in the map's
-- units at any Scale, and the nav bar and filter button follow the window's size too.
local function scaleFor(w, host)
	local p = w:GetParent()
	return host:GetEffectiveScale() / (p and p:GetEffectiveScale() or 1)
end

-- The map's size and place for the slot: the canvas exactly over F.mmMap (in the map's own units); the right gap is
-- the container's inset, or more while the game has its quest panel open (D.RightGap, MapDockPanel.lua).
local function geometry(w, host, gap)
	local k = host:GetEffectiveScale() / w:GetEffectiveScale()
	return host:GetWidth() * k + D.IN_L + gap, host:GetHeight() * k + D.SPACER + D.IN_B
end

function D.Place(w)
	local host = F.mmMap
	local gap = D.RightGap(w)
	w:SetScale(scaleFor(w, host))
	local width, height = geometry(w, host, gap)
	w:SetHitRectInsets(0, gap - D.IN_R, D.SPACER, 0) -- no clicks from the title band, nor from the parked panel's gap
	w:ClearAllPoints()
	w:SetPoint("TOPLEFT", host, "TOPLEFT", -D.IN_L, D.SPACER)
	w:SetSize(width, height)
	D.size, D.stale = { width, height }, nil
	D.canvas = { host:GetWidth(), host:GetHeight() }
	-- its nav bar and filter button at the band's scale (L.mm.crumb.scale; their own sizes otherwise), on our slots
	local s = L.mm.crumb.scale
	local nav, slot = w.NavBar, F.mmCrumbSlot
	if nav and slot then
		nav:SetScale(s)
		nav:ClearAllPoints()
		nav:SetPoint("TOPLEFT", slot, "TOPLEFT", 0, 0)
		nav:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", 0, 0)
	end
	-- its filter button (Forever hangs it off the nav bar's end), whole at the band's end: centre on our slot's centre
	local filter, fslot = w.WorldMapTrackingOptionsButton, F.mmFilterSlot
	if filter and fslot then
		filter:SetScale(s)
		filter:ClearAllPoints()
		filter:SetPoint("CENTER", fslot, "CENTER", 0, 0)
	end
end

-- Takes the shown map into the slot: what it had is kept for D.Release.
function D.Dock(w)
	local b, bg, toggle, black = chrome(w)
	D.saved = {
		points = D.Points(w), w = w:GetWidth(), h = w:GetHeight(), scale = w:GetScale(), strata = w:GetFrameStrata(),
		hit = { w:GetHitRectInsets() }, nav = w.NavBar and D.Points(w.NavBar), max = D.Maxed(w),
		navScale = w.NavBar and w.NavBar:GetScale(),
		filter = w.WorldMapTrackingOptionsButton and D.Points(w.WorldMapTrackingOptionsButton),
		filterScale = w.WorldMapTrackingOptionsButton and w.WorldMapTrackingOptionsButton:GetScale(),
		filterStrata = w.WorldMapTrackingOptionsButton and w.WorldMapTrackingOptionsButton:GetFrameStrata(),
		border = b and b:IsShown(), bg = bg and bg:IsShown(), toggle = toggle and toggle:IsShown(),
		black = black and black:IsShown(),
		bezel = bezel(w.NavBar, nil),
	}
	w:SetFrameStrata(ns.frame:GetFrameStrata()) -- the window's one stack: raised in order by ns.Stack, below
	if w.WorldMapTrackingOptionsButton then
		w.WorldMapTrackingOptionsButton:SetFrameStrata(ns.frame:GetFrameStrata()) -- HIGH by its template
	end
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
	D.saved.solid = D.Solid(w) -- no fade while the player moves (UI/Frame/MapDockSolid.lua)
	D.Park() -- the game's quest panel, if a request left it open: out of sight while docked (MapDockPanel.lua)
	D.Place(w)
	ns.Stack(true)
end

-- The map as it was: its scale, place, size, strata, border, nav bar and filter button (and their scale). The map stays
-- shown or shut as it is. asIs: the game has just placed and sized it for a state of its own (maximised, its quest
-- panel): that place and size stay.
function D.Release(asIs)
	local s, w = D.saved, D.Map()
	D.saved, D.size, D.canvas = nil, nil, nil
	ns.MapMarks.Clear(true) -- our marks on the map go with it (UI/Frame/MapMarks.lua)
	if not (s and w) then
		return
	end
	w:SetScale(s.scale or 1)
	if not asIs then
		setPoints(w, s.points)
		w:SetSize(D.GameSize(w, s))
	end
	w:SetFrameStrata(s.strata)
	w:SetHitRectInsets(unpack(s.hit))
	if s.nav and w.NavBar then
		w.NavBar:SetScale(s.navScale or 1)
		setPoints(w.NavBar, s.nav)
		bezel(w.NavBar, s.bezel)
	end
	if s.filter and w.WorldMapTrackingOptionsButton then
		w.WorldMapTrackingOptionsButton:SetFrameStrata(s.filterStrata or "HIGH")
		w.WorldMapTrackingOptionsButton:SetScale(s.filterScale or 1)
		setPoints(w.WorldMapTrackingOptionsButton, s.filter)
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
	if toggle and (s.toggle or not D.Maxed(w)) then -- the windowed map keeps its side-panel button
		toggle:Show()
	end
	D.Unsolid(w, s.solid) -- the game's fade again
end

-- The size the game gives the map in the state it is in now: windowed, its own minimised size plus the quest panel's
-- width while that is open (the panel may have opened or shut while docked); maximised, what it had when docked.
function D.GameSize(w, s)
	local mw, mh = w.minimizedWidth, w.minimizedHeight
	if D.Maxed(w) or not (mw and mh) then
		return s.w, s.h
	end
	local p = D.QuestPanel()
	return mw + (p and p:IsShown() and (w.questLogWidth or 0) or 0), mh
end

----------------------------------------
-- Put away and back: fn run while the map is shut (a pick's Quest Objectives, App/MapChoice.lua)
----------------------------------------
-- The docked map let go and shut as D.Close does, fn run, then opened again the game's way (D.Open: C_Map.OpenWorldMap,
-- the game's WORLD_MAP_OPEN shows it) at the map it showed, and docked again; the window stays open. Blizzard's quest
-- providers hear CVAR_UPDATE only while the map shows (QuestDataProviderMixin:OnShow / OnHide, forever branch), so a
-- write in fn reaches none of them; the show then rebuilds their pins in the game's own call (MapCanvasMixin:OnShow).
-- Out of combat only, docked and settled (not opening, not waiting on combat); true when fn ran (false: nothing done,
-- or the game kept its map shown and it stays docked).
function D.Cycle(fn)
	local w = D.Map()
	if not (D.saved and w and w:IsShown() and ns.frame and ns.frame:IsShown()) or D.opening or D.lockWait
		or ns.InCombat() then
		return false
	end
	local view = { ui = w:GetMapID() }
	D.keepView = nil -- the retake at view.ui
	D.Release()
	HideUIPanel(w)
	D.Unpark()
	local shut = not w:IsShown()
	if shut then
		fn()
	end
	D.Open(view) -- shut: the game's open, taken when it shows (MapDockWatch.lua); still shown (refused): taken again now
	if D.opening and w:IsShown() then
		D.Tick() -- the game showed it within our call: docked before it draws
	end
	return shut
end
